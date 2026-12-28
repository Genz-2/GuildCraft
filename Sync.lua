local GC = GuildCraft
local CHUNK, MAX = 200, 254 - #GC.prefix
local function ID(value) return type(value) == "string" and #value <= 24 and value:match("^%d+%-%d+$") end

function GC:ResetSync()
    self.controls, self.transfers, self.incoming, self.requested = {}, {}, {}, {}
    self.lastBroadcast, self.retryBroadcast, self.requestTimes = {}, {}, {}
    self.lastSync, self.announceAt, self.manifestIDs, self.manifestRefresh, self.autoSyncAt = nil, nil, nil, nil, nil
    self.sendElapsed, self.lastWasManifest = 0, false
    self.versionReplyAt = nil
    self.missingIncoming, self.missingOutgoing, self.missingRequested, self.missingSentAt = nil, nil, nil, nil
    self.sharedMissingCache, self.missingCheckAt = nil, nil
    self.sharedCatalogueJob = nil
    self.specializationIDs, self.specializationRequests, self.specializationReplies = nil, nil, nil
    self.missingComparison, self.missingComparisonJob, self.missingComparisonError = nil, nil, nil
    self.missingReportDirty = true
end

function GC:Queue(message, channel, target)
    if not self.guildName or #message > MAX or #self.controls >= 200 then return end
    self.controls[#self.controls + 1] = { message, channel, target }
end

function GC:Announce()
    if not self.guildName then return end
    if self.manifestIDs then self.manifestRefresh = true; return end
    self.manifestIDs, self.manifestIndex = self:SortedKeys(self.records), 1
    self:AnnounceSpecializations()
end

function GC:ManifestPacket()
    if not self.manifestIDs then return end
    local message, count = "H", 0
    while self.manifestIndex <= #self.manifestIDs do
        local id = self.manifestIDs[self.manifestIndex]
        local record = self.records[id]
        local addition = record and ("~" .. self:Fields(id, record.stamp, record.hash))
        if addition and #message + #addition > MAX then break end
        self.manifestIndex = self.manifestIndex + 1
        if addition then message = message .. addition; count = count + 1 end
    end
    if self.manifestIndex > #self.manifestIDs then
        self.manifestIDs = nil
        if self.manifestRefresh then self.manifestRefresh = nil; self:Announce() end
    end
    if count > 0 then return { message, "GUILD" } end
end

function GC:RequestSync(quiet)
    if not self.guildName then if not quiet then self:Print("Join a guild to exchange recipes.") end; return end
    local now = GetTime()
    if self.lastSync and now - self.lastSync < 30 then
        if not quiet then self:Print("A guild refresh was requested recently. Please allow it to finish.") end
        return
    end
    self.lastSync, self.requested = now, {}
    self.autoSyncAt = now + 300 + math.random(0, 60)
    self:Queue("Q", "GUILD")
    self:Announce()
    self:AnnounceVersion()
    self:AnnounceClientVersion()
    self:AnnounceMissing()
    if GuildRoster then GuildRoster() end
    if not quiet then self:Print("Requested saved guild observations, including data collected by other players. Large collections take a few minutes.") end
end

function GC:QueueSnapshot(id)
    if not self.records[id] then id = self:RecordID(self.player, id, self.player) end
    local record = self.records[id]
    if not record or not self.guildName then return end
    for _, transfer in ipairs(self.transfers) do
        if transfer.id == id then
            if transfer.hash ~= record.hash then self.retryBroadcast[id] = GetTime() + 2 end
            return
        end
    end
    local now, last = GetTime(), self.lastBroadcast[id]
    if last and now - last < 30 then self.retryBroadcast[id] = last + 30; return end
    if #self.transfers >= 40 then self.retryBroadcast[id] = now + 5; return end
    local data = self:RecordWire(id)
    if not data or #data > 900000 then return end
    self.serial = (self.serial or 0) + 1
    self.transfers[#self.transfers + 1] = { id = id, data = data, hash = record.hash,
        stamp = record.stamp, token = tostring(self.serial) .. "-" .. tostring(math.floor(now)),
        parts = math.ceil(#data / CHUNK), next = 0 }
    self.lastBroadcast[id], self.retryBroadcast[id] = now, nil
end

function GC:Receive(prefix, message, channel, sender)
    if prefix ~= self.prefix or not self.guildName or type(message) ~= "string" or #message > MAX then return end
    if channel ~= "GUILD" and channel ~= "WHISPER" then return end
    local who, now = self:ShortName(sender), GetTime()
    if who == "" or who == self.player then return end
    if channel == "GUILD" then self.peers[who] = now end
    if not self.peers[who] and not self.roster[who] then return end
    local command = message:match("^([^~]+)")
    if command == "D" then
        if channel ~= "GUILD" then return end
        local token, index, fragment = message:match("^D~([%d%-]+)~(%d+)~(.*)$")
        if not token then return end
        local transferKey = who .. "\031" .. token
        local transfer = self.incoming[transferKey]
        index = tonumber(index)
        if not transfer or index < 1 or index > transfer.parts or #fragment > CHUNK or transfer.chunks[index] then return end
        transfer.chunks[index], transfer.count = fragment, transfer.count + 1
        transfer.received, transfer.touched = transfer.received + #fragment, now
        if transfer.received > transfer.bytes then self.incoming[transferKey] = nil; return end
        if transfer.count == transfer.parts then
            self.incoming[transferKey] = nil
            local data = table.concat(transfer.chunks)
            if #data ~= transfer.bytes or self:Hash(data) ~= transfer.hash then return end
            local record = self:DecodeRecord(data)
            if not record or record.id ~= transfer.id or record.stamp ~= transfer.stamp then return end
            self:AcceptRecord(record, true)
            self.requested[record.id] = nil
        end
        return
    end
    local f = self:ReadFields(message)
    if command == "SH" or command == "SW" or command == "SP" then
        self:ReceiveSpecializations(command, f, channel, who, sender)
    elseif command == "MH" or command == "MW" or command == "MB" or command == "MD" then
        self:ReceiveMissing(command, f, channel, who, sender)
    elseif command == "V" then
        self:ReceiveVersion(f, channel)
    elseif command == "I" then
        self:ReceiveClientVersion(f, channel, who)
    elseif command == "Q" and channel == "GUILD" and #f == 1 then
        self.announceAt = self.announceAt or (now + 1 + math.random() * 4)
        if not self.versionReplyAt or now - self.versionReplyAt > 30 then
            self.versionReplyAt = now
            self:AnnounceVersion()
            self:AnnounceClientVersion()
            self:AnnounceMissing()
        end
    elseif command == "H" and channel == "GUILD" and (#f - 1) % 3 == 0 then
        for i = 2, #f, 3 do
            local id, stamp, hash = f[i], tonumber(f[i + 1]), f[i + 2]
            if ID(id) and stamp and stamp > 0 and stamp < 10000000000 and hash:match("^%d+$") then
                local old, request = self.records[id], self.requested[id]
                local newer = not old or stamp > old.stamp or (stamp == old.stamp and hash > old.hash)
                if newer and (not request or now - request > 120) then
                    self.requested[id] = now
                    self:Queue(self:Fields("W", id), "WHISPER", sender)
                end
            end
        end
    elseif command == "W" and channel == "WHISPER" and #f == 2 and ID(f[2]) then
        local requestKey = who .. "\031" .. f[2]
        if not self.requestTimes[requestKey] or now - self.requestTimes[requestKey] >= 30 then
            self.requestTimes[requestKey] = now
            self:QueueSnapshot(f[2])
        end
    elseif command == "B" and channel == "GUILD" and #f == 8 and ID(f[3]) then
        local token, id, parts, bytes, hash, stamp = f[2], f[3], tonumber(f[4]), tonumber(f[5]), f[6], tonumber(f[7])
        if f[8] ~= "2" or not token:match("^[%d%-]+$") or #token > 30 or not hash:match("^%d+$")
            or not stamp or stamp < 1 or stamp ~= math.floor(stamp) or stamp > 9999999999
            or not parts or parts ~= math.floor(parts) or parts < 1 or parts > 4500
            or not bytes or bytes < 1 or bytes > 900000 or bytes ~= math.floor(bytes)
            or math.ceil(bytes / CHUNK) ~= parts then return end
        local old = self.records[id]
        if old and not self:NewerRecord({ stamp = stamp, hash = hash }, old) then return end
        if self:Count(self.incoming) >= 40 then return end
        self.incoming[who .. "\031" .. token] = { who = who, id = id, parts = parts, bytes = bytes,
            hash = hash, stamp = stamp, chunks = {}, count = 0, received = 0, touched = now }
    end
end

function GC:SyncTick(now, elapsed)
    if not self.guildName then return end
    self:MissingTick(now)
    if self.helloAt and now >= self.helloAt then self.helloAt = nil; self:RequestSync(true) end
    if self.autoSyncAt and now >= self.autoSyncAt then
        if not self.transfers[1] and not next(self.incoming) and not self.missingOutgoing and not self.missingIncoming and not self.manifestIDs and #self.controls == 0 then
            self:RequestSync(true)
        else self.autoSyncAt = now + 30 end
    end
    if self.announceAt and now >= self.announceAt then self.announceAt = nil; self:Announce() end
    for id, at in pairs(self.retryBroadcast) do
        if now >= at then self.retryBroadcast[id] = nil; self:QueueSnapshot(id) end
    end
    for id, transfer in pairs(self.incoming) do
        if now - transfer.touched > 90 then self.incoming[id] = nil; self.requested[transfer.id] = nil end
    end
    self.sendElapsed = self.sendElapsed + elapsed
    if self.sendElapsed < 0.4 then return end
    self.sendElapsed = 0
    local packet = table.remove(self.controls, 1)
    if not packet then packet = self:SpecializationManifestPacket() end
    if not packet and self.manifestIDs and (not self.lastWasManifest or not self.transfers[1]) then
        packet = self:ManifestPacket()
        self.lastWasManifest = packet and true or false
    end
    if not packet and self.transfers[1] then
        local transfer, message = self.transfers[1]
        if transfer.next == 0 then
            message = self:Fields("B", transfer.token, transfer.id, transfer.parts, #transfer.data, transfer.hash, transfer.stamp, 2)
        else
            local start = (transfer.next - 1) * CHUNK + 1
            message = "D~" .. transfer.token .. "~" .. transfer.next .. "~" .. transfer.data:sub(start, start + CHUNK - 1)
        end
        transfer.next = transfer.next + 1
        if transfer.next > transfer.parts then
            table.remove(self.transfers, 1)
            local current = self.records[transfer.id]
            if current and current.hash ~= transfer.hash then self.retryBroadcast[transfer.id] = now + 1 end
        end
        packet, self.lastWasManifest = { message, "GUILD" }, false
    end
    if not packet then packet = self:MissingPacket() end
    -- Keeping the queue here lets a guild change cancel every unsent packet.
    if packet and GetGuildInfo("player") == self.guildName and #packet[1] <= MAX then
        SendAddonMessage(self.prefix, packet[1], packet[2], packet[3])
    end
end
