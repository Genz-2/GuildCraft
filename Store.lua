local GC = GuildCraft

function GC:ReadFields(value)
    local fields = self:Split(value, "~")
    for i = 1, #fields do
        fields[i] = fields[i]:gsub("%%(%x%x)", function(hex) return string.char(tonumber(hex, 16)) end)
    end
    return fields
end

function GC:Copy(value)
    if type(value) ~= "table" then return value end
    local copy = {}
    for key, child in pairs(value) do copy[key] = self:Copy(child) end
    return copy
end

function GC:RecordID(owner, key, observer)
    local identity = self:Fields(owner, key, observer)
    return self:Hash(identity) .. "-" .. self:Hash(identity:reverse())
end

function GC:NextStamp(previous)
    local stamp = math.max(time(), (self.db.lastStamp or 0) + 1, (previous or 0) + 1)
    self.db.lastStamp = stamp
    return stamp
end

function GC:EncodeRecord(record)
    local header = self:Fields("O", 2, record.owner, record.key, record.observer, record.stamp,
        record.observedAt, record.kind, record.barrier or 0, record.deleted and 1 or 0,
        record.complete and 1 or 0, record.link or "", record.completeAt or 0)
    return record.deleted and header or (header .. "^" .. self:Encode(record.prof))
end

local function Text(value, limit)
    return type(value) == "string" and #value > 0 and #value <= limit and not value:find("[%c|]")
end
local function Integer(value, maximum)
    local n = tonumber(value)
    return n and n >= 0 and n <= maximum and n == math.floor(n) and n or nil
end

function GC:DecodeRecord(data)
    if type(data) ~= "string" or #data > 900000 then return end
    local at = data:find("^", 1, true)
    local f = self:ReadFields(data:sub(1, at and at - 1 or #data))
    if (#f ~= 12 and #f ~= 13) or f[1] ~= "O" or f[2] ~= "2" or not Text(f[3], 48)
        or not Text(f[4], 100) or not Text(f[5], 48) then return end
    local stamp, observed, barrier = Integer(f[6], 9999999999), Integer(f[7], 9999999999), Integer(f[9], 9999999999)
    if not stamp or stamp == 0 or not observed or not barrier or barrier > stamp
        or (f[10] ~= "0" and f[10] ~= "1") or (f[11] ~= "0" and f[11] ~= "1") then return end
    if f[8] ~= "self" and f[8] ~= "link" and f[8] ~= "legacy" then return end
    if f[8] == "self" and f[3] ~= f[5] then return end
    if f[10] == "1" and (f[8] ~= "self" or at) then return end
    if #f[12] > 2048 or (f[12] ~= "" and (not self.ParseTradeLink or not self:ParseTradeLink(f[12]))) then return end
    local record = { owner = f[3], key = f[4], observer = f[5], stamp = stamp, observedAt = observed,
        kind = f[8], barrier = barrier, deleted = f[10] == "1", complete = f[11] == "1", link = f[12] }
    record.completeAt = Integer(f[13] or (record.complete and f[7] or "0"), 9999999999)
    if not record.completeAt or record.completeAt > observed then return end
    if not record.deleted then
        record.prof = at and self:Decode(data:sub(at + 1))
        if not record.prof then return end
    end
    record.id = self:RecordID(record.owner, record.key, record.observer)
    record.hash = self:Hash(data)
    return record
end

function GC:NewerRecord(a, b)
    if not b then return true end
    if a.stamp ~= b.stamp then return a.stamp > b.stamp end
    return (a.hash or "") > (b.hash or "")
end

function GC:RebuildMember(owner)
    if owner == self.player then
        self.members[owner] = { professions = self.character.professions }
        return
    end
    local grouped, member = {}, { professions = {} }
    for _, record in pairs(self.records) do
        if record.owner == owner then
            grouped[record.key] = grouped[record.key] or {}
            table.insert(grouped[record.key], record)
        end
    end
    for key, records in pairs(grouped) do
        table.sort(records, function(a, b)
            if a.observedAt ~= b.observedAt then return a.observedAt < b.observedAt end
            if (a.kind == "self") ~= (b.kind == "self") then return b.kind == "self" end
            if a.observer ~= b.observer then return a.observer < b.observer end
            if a.stamp ~= b.stamp then return a.stamp < b.stamp end
            return a.hash < b.hash
        end)
        local own, barrier = self.records[self:RecordID(owner, key, owner)], 0
        if own then barrier = own.barrier or 0 end
        if not (own and own.deleted) then
            local profile, baseline, baseAt = nil, nil, barrier
            -- A complete later view can remove recipes; partial views only add observations.
            for _, record in ipairs(records) do
                local completeAt = record.completeAt or (record.complete and record.observedAt) or 0
                if not record.deleted and completeAt > 0 and completeAt >= baseAt and (completeAt > barrier or record == own) then
                    baseline, baseAt = record, completeAt
                end
            end
            for _, record in ipairs(records) do
                if not record.deleted and (record.observedAt > barrier or record == own) then
                    local p = record.prof
                    if not profile then profile = { recipes = {} } end
                    profile.name, profile.rank, profile.maxRank, profile.icon = p.name, p.rank, p.maxRank, p.icon
                    profile.scanned = record.observedAt
                    profile.source, profile.observer = record.kind, record.observer
                    for recipeKey, recipe in pairs(p.recipes) do
                        local seen = recipe.observedAt or record.observedAt
                        local previous = profile.recipes[recipeKey]
                        if (record == baseline or seen > baseAt or (record == own and not baseline))
                            and (not previous or seen >= previous.observedAt) then
                            local r = self:Copy(recipe)
                            r.source, r.observer, r.observedAt = record.kind, record.observer, seen
                            profile.recipes[recipeKey] = r
                        end
                    end
                end
            end
            if profile then member.professions[key] = profile end
        end
    end
    if next(member.professions) then self.members[owner] = member else self.members[owner] = nil end
end

function GC:AcceptRecord(record, relayed)
    if self.rosterComplete and not self.roster[record.owner] and record.owner ~= self.player then return false end
    local old = self.records[record.id]
    if old and (old.owner ~= record.owner or old.key ~= record.key or old.observer ~= record.observer) then return false end
    if old and not self:NewerRecord(record, old) then return false end
    if not old and self:Count(self.records) >= 10000 then return false end
    self.records[record.id] = record
    self.wireCache[record.id] = nil
    self:RebuildMember(record.owner)
    self.missingReportDirty = true
    self:Changed()
    self.announceAt = self.announceAt or (GetTime() + 3 + math.random() * 2)
    if relayed and record.link ~= "" and not record.deleted and self.ConsiderRelayedLink then
        self:ConsiderRelayedLink(record)
    end
    return true
end

function GC:PublishProfession(owner, key, prof, kind, options)
    options = options or {}
    local id = self:RecordID(owner, key, self.player)
    local old = self.records[id]
    local profile = self:Copy(prof)
    local observedAt = options.observedAt or time()
    for _, recipe in pairs(profile.recipes) do
        if kind ~= "self" and not recipe.observedAt then recipe.observedAt = observedAt end
    end
    if kind ~= "self" and old and not old.deleted then
        local oldComplete = old.completeAt or 0
        if options.complete and observedAt >= oldComplete then
            -- An old queued link must not erase a newer recipe observed before it was opened.
            for recipeKey, recipe in pairs(old.prof.recipes) do
                if (recipe.observedAt or old.observedAt) > observedAt then profile.recipes[recipeKey] = self:Copy(recipe) end
            end
        else
            local recipes = self:Copy(old.prof.recipes)
            for recipeKey, recipe in pairs(profile.recipes) do
                local previous, seen = recipes[recipeKey], recipe.observedAt or observedAt
                if (previous or seen > oldComplete) and (not previous or seen >= (previous.observedAt or old.observedAt)) then
                    recipes[recipeKey] = recipe
                end
            end
            profile.recipes = recipes
        end
        if observedAt < old.observedAt then
            profile.name, profile.rank, profile.maxRank, profile.icon = old.prof.name, old.prof.rank, old.prof.maxRank, old.prof.icon
        end
    end
    local record = { id = id, owner = owner, key = key, observer = self.player, kind = kind,
        observedAt = math.max(observedAt, old and not old.deleted and old.observedAt or 0), barrier = old and old.barrier or 0,
        complete = options.complete and true or false, link = options.link or "", prof = profile }
    record.completeAt = math.max(options.complete and observedAt or 0, old and old.completeAt or 0)
    record.prof.scanned = record.observedAt
    -- Unchanged own scans do not create new versions, while a newly posted link is a new observation.
    if old and not old.deleted and (kind == "self" or record.observedAt <= old.observedAt) then
        record.prof.scanned = old.prof.scanned
        if self:Encode(record.prof) == self:Encode(old.prof) and record.complete == old.complete
            and record.link == old.link and record.kind == old.kind then return old, false end
        record.prof.scanned = record.observedAt
    end
    record.stamp = self:NextStamp(old and old.stamp)
    record.hash = self:Hash(self:EncodeRecord(record))
    self:AcceptRecord(record)
    return record, true
end

function GC:RemoveOwnProfession(key)
    local id = self:RecordID(self.player, key, self.player)
    local old = self.records[id]
    if old and old.deleted then return end
    local stamp = self:NextStamp(old and old.stamp)
    local record = { id = id, owner = self.player, key = key, observer = self.player, kind = "self",
        stamp = stamp, observedAt = time(), barrier = time(), deleted = true, complete = true, link = "" }
    record.hash = self:Hash(self:EncodeRecord(record))
    self:AcceptRecord(record)
end

function GC:ResetMine()
    local keys = {}
    for key in pairs(self.character.professions) do keys[key] = true end
    for _, record in pairs(self.records) do if record.owner == self.player then keys[record.key] = true end end
    self.character.professions = {}
    self:ResetSync()
    for key in pairs(keys) do self:RemoveOwnProfession(key) end
    self:RebuildMember(self.player)
    self:Changed()
    self.announceAt = GetTime() + 1
end

function GC:OpenStore(store)
    self.store = store
    store.records, store.inbox = store.records or {}, store.inbox or {}
    self.records, self.wireCache, self.members = store.records, {}, {}
    if not store.modelVersion then
        -- Migrate the previous addon without treating old received data as a fresh self scan.
        for owner, member in pairs(store.members or {}) do
            if owner ~= self.player then
                for key, prof in pairs(member.professions or {}) do
                    local id = self:RecordID(owner, key, self.player)
                    local record = { id = id, owner = owner, key = key, observer = self.player, kind = "legacy",
                        stamp = math.max(1, prof.scanned or 1), observedAt = prof.scanned or 0,
                        barrier = 0, complete = false, link = "", prof = self:Copy(prof) }
                    record.hash = self:Hash(self:EncodeRecord(record))
                    self.records[id] = record
                end
            end
        end
        store.members, store.modelVersion = nil, 2
    end
    local owners = {}
    for _, record in pairs(self.records) do owners[record.owner] = true end
    for owner in pairs(owners) do self:RebuildMember(owner) end
    self:RebuildMember(self.player)
    for key, prof in pairs(self.character.professions) do
        self:PublishProfession(self.player, key, prof, "self", { observedAt = prof.scanned or time() })
    end
end

function GC:RecordWire(id)
    local record = self.records[id]
    if not record then return end
    local cached = self.wireCache[id]
    if not cached or cached.hash ~= record.hash then
        cached = { data = self:EncodeRecord(record), hash = record.hash }
        self.wireCache[id] = cached
    end
    return cached.data
end
