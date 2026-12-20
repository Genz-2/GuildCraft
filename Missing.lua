local GC = GuildCraft
local CHUNK, MAX_BYTES, MAX_ENTRIES = 180, 120000, 6000
local names = { ["2259"] = "Alchemy", ["2018"] = "Blacksmithing", ["7411"] = "Enchanting", ["4036"] = "Engineering",
    ["2108"] = "Leatherworking", ["3908"] = "Tailoring", ["2550"] = "Cooking", ["3273"] = "First Aid" }

local function Integer(value, maximum)
    local n = tonumber(value)
    return n and n >= 0 and n <= maximum and n == math.floor(n) and n or nil
end

function GC:MissingReport()
    local report = self.store and self.store.missingReport
    if report and (report.author == self.player or (self.verifiedMembers and self.verifiedMembers[report.author])) then return report end
end

local function Newer(report, old)
    return not old or report.stamp > old.stamp or (report.stamp == old.stamp and
        (report.hash > old.hash or (report.hash == old.hash and report.author > old.author)))
end

function GC:AnnounceMissing()
    local report = self:MissingReport()
    if report then self:Queue(self:Fields("MH", 1, report.hash, report.stamp, report.author, #report.data, report.count), "GUILD") end
end

function GC:DecodeMissingIDs(data, count)
    if type(data) ~= "string" or #data > MAX_BYTES or not Integer(count, MAX_ENTRIES) then return end
    local ids, seen = {}, {}
    if data == "" then return count == 0 and ids or nil end
    for _, value in ipairs(self:Split(data, ",")) do
        local prof, kind, id = value:match("^(%d+):([is])(%d+)$")
        local number = Integer(id, 10000000)
        if not names[prof] or not number or number < 1 or tostring(number) ~= id or seen[value] then return end
        ids[#ids + 1], seen[value] = { prof = prof, kind = kind, id = number, identity = kind .. id }, true
        if #ids > MAX_ENTRIES then return end
    end
    if #ids == count then return ids end
end

-- A report contains only missing profession/item/spell IDs, never a copy of the
-- provider's names, descriptions, materials, catalogue or learned observations.
function GC:BuildMissingReport()
    if not self.guildName or not self.recipeCatalogue or not self.hasVerifiedFullRoster then return end
    local _, entries, _, _, pending = self:GetBrowseCatalogue("all", "", false, false, "missingGuild")
    if pending then return end -- never publish an empty list while still comparing
    local ids = {}
    for _, entry in ipairs(entries) do
        local r = entry.recipe
        ids[#ids + 1] = entry.profKey .. ":" .. ((r.itemID or 0) > 0 and ("i" .. r.itemID) or ("s" .. r.spellID))
    end
    table.sort(ids)
    local data, old = table.concat(ids, ","), self:MissingReport()
    if #data > MAX_BYTES or #ids > MAX_ENTRIES then return end
    self.missingReportDirty = nil
    if old and old.data == data then return end
    self.store.missingReport = { author = self.player, stamp = time(), hash = self:Hash(data), data = data, count = #ids }
    self:AnnounceMissing()
end

function GC:SharedCatalogueTick()
    local job = self.sharedCatalogueJob
    if not job then return end
    if job.context ~= self.contextKey or job.report ~= self:MissingReport() then self.sharedCatalogueJob = nil; self.dirty = true; return end
    local ok, cache = coroutine.resume(job.worker)
    if not ok then
        self.sharedCatalogueJob = nil
        self.missingComparisonError = "The shared list could not be prepared. Click Missing to retry."
        self.dirty = true
    elseif coroutine.status(job.worker) == "dead" then
        self.sharedCatalogueJob, self.sharedMissingCache, self.dirty = nil, cache, true
    end
end

function GC:SharedMissingCatalogue()
    local report = self:MissingReport()
    if not report then return end
    local cache = self.sharedMissingCache
    if cache and cache.report == report then return cache.catalogue, report end
    local job = self.sharedCatalogueJob
    if not job or job.report ~= report then
        if self.missingComparisonError then return nil, report end
        job = { report = report, context = self.contextKey, status = "Preparing shared recipe names... 0%", progress = 0 }
        job.worker = coroutine.create(function()
            local ids = self:DecodeMissingIDs(report.data, report.count)
            if not ids then error("Invalid saved report") end
            local catalogue = { professions = {}, entries = {}, shared = true }
            local unresolved = {}
            for prof, name in pairs(names) do
                local _, _, icon = GetSpellInfo(tonumber(prof))
                catalogue.professions[prof] = { key = prof, name = name, icon = icon, count = 0 }
            end
            for i, value in ipairs(ids) do
                local name, icon, category
                if value.kind == "i" then
                    local itemName, _, _, _, _, _, subclass, _, _, texture = GetItemInfo(value.id)
                    name, icon, category = itemName, texture, subclass
                else
                    local spellName, _, texture = GetSpellInfo(value.id)
                    name, icon, category = spellName, texture, "Enchantments"
                end
                local recipe = { name = name or ((value.kind == "i" and "Item " or "Spell ") .. value.id),
                    itemID = value.kind == "i" and value.id or 0, spellID = value.kind == "s" and value.id or 0,
                    icon = icon or self.unknownIcon, category = category or "Shared entries", catalogueOnly = true,
                    sharedMissing = true, reagents = {} }
                local key = value.prof .. ":" .. value.identity
                local entry = { key = "catalogue:" .. key, profKey = value.prof, profName = names[value.prof], recipe = recipe, identity = value.identity }
                catalogue.entries[key] = entry
                if not name then unresolved[#unresolved + 1] = entry end
                catalogue.professions[value.prof].count = catalogue.professions[value.prof].count + 1
                if i % 128 == 0 then
                    job.progress, job.status = i / #ids, "Preparing shared recipe names... " .. math.floor(i / #ids * 100) .. "%"
                    coroutine.yield()
                end
            end
            return { report = report, catalogue = catalogue, unresolved = unresolved }
        end)
        self.sharedCatalogueJob = job
        self:SharedCatalogueTick()
        cache = self.sharedMissingCache
        if cache and cache.report == report then return cache.catalogue, report end
    end
    return nil, report
end

-- Retry unresolved names in small batches, without throwing away complete lists.
function GC:SharedNameTick(now)
    local cache = self.sharedMissingCache
    if not cache or #cache.unresolved == 0 or (cache.retryAt and now < cache.retryAt)
        or not self.window or not self.window:IsShown() or self.recipeView ~= "missingGuild" then return end
    cache.retryAt = now + 0.3
    local changed, checked = false, 0
    cache.retryIndex = cache.retryIndex or #cache.unresolved
    while checked < 32 and cache.retryIndex > 0 do
        local index = cache.retryIndex
        local entry = cache.unresolved[index]
        local r, name, icon, category = entry.recipe
        if r.itemID > 0 then
            local itemName, _, _, _, _, _, subclass, _, _, texture = GetItemInfo(r.itemID)
            name, icon, category = itemName, texture, subclass
        else local spellName, _, texture = GetSpellInfo(r.spellID); name, icon = spellName, texture end
        if name then
            r.name, r.icon, r.category = name, icon or r.icon, category or r.category
            table.remove(cache.unresolved, index)
            changed = true
        end
        cache.retryIndex, checked = index - 1, checked + 1
    end
    if cache.retryIndex == 0 then cache.retryIndex, cache.retryAt = nil, now + 30 end
    if changed then self.missingComparison, self.missingComparisonJob, self.dirty = nil, nil, true end
end

function GC:ReceiveMissing(command, f, channel, who, sender)
    if not self.verifiedMembers[who] then return end
    local now = GetTime()
    if command == "MH" or command == "MB" then
        if channel ~= "GUILD" or f[2] ~= "1" or #f ~= (command == "MH" and 7 or 9) then return end
        local report = { hash = f[3], stamp = Integer(f[4], time() + 300), author = f[5],
            bytes = Integer(f[6], MAX_BYTES), count = Integer(f[7], MAX_ENTRIES) }
        if not report.hash:match("^%d+$") or #report.hash > 10 or not report.stamp or report.stamp < 1
            or not report.bytes or not report.count or not self.verifiedMembers[report.author] then return end
        local old = self:MissingReport()
        if not Newer(report, old) then return end
        -- 0.8.0 collectors refresh timestamps even when the IDs are unchanged.
        -- Reuse the complete local payload instead of requesting it again.
        if old and report.hash == old.hash and report.bytes == #old.data and report.count == old.count then
            self.store.missingReport = { author = report.author, stamp = report.stamp, hash = report.hash, data = old.data, count = old.count }
            self.sharedMissingCache, self.dirty = nil, true
            return
        end
        if command == "MH" then
            if not self.missingRequested or now - self.missingRequested > 100 then
                self.missingRequested = now
                self:Queue(self:Fields("MW", 1, report.hash), "WHISPER", sender)
            end
        else
            local parts, token = Integer(f[8], math.ceil(MAX_BYTES / CHUNK)), f[9]
            if not parts or parts ~= math.max(1, math.ceil(report.bytes / CHUNK)) or #token > 30 or not token:match("^%d+%-%d+$") then return end
            if self.missingIncoming then return end
            report.parts, report.token, report.sender = parts, token, who
            report.chunks, report.received, report.touched = {}, 0, now
            self.missingIncoming, self.dirty = report, true
        end
    elseif command == "MW" and channel == "WHISPER" and #f == 3 and f[2] == "1" then
        local report = self:MissingReport()
        if not report or report.hash ~= f[3] or self.missingOutgoing or (self.missingSentAt and now - self.missingSentAt < 30) then return end
        self.serial = (self.serial or 0) + 1
        self.missingOutgoing = { report = report, parts = math.max(1, math.ceil(#report.data / CHUNK)), next = 0,
            token = self.serial .. "-" .. math.floor(now) }
        self.missingSentAt = now
    elseif command == "MD" and channel == "GUILD" and #f == 4 then
        local r, index = self.missingIncoming, Integer(f[3], math.ceil(MAX_BYTES / CHUNK))
        if not r or r.sender ~= who or r.token ~= f[2] or not index or index < 1 or index > r.parts or #f[4] > CHUNK or r.chunks[index] then return end
        r.chunks[index], r.received, r.touched = f[4], r.received + #f[4], now
        if r.received > r.bytes then self.missingIncoming = nil; self.dirty = true; return end
        if self:Count(r.chunks) == r.parts then
            self.dirty = true
            self.missingIncoming, self.missingRequested = nil, nil
            local data = table.concat(r.chunks)
            if #data ~= r.bytes or self:Hash(data) ~= r.hash or not self:DecodeMissingIDs(data, r.count) then return end
            if Newer(r, self:MissingReport()) then
                self.store.missingReport = { author = r.author, stamp = r.stamp, hash = r.hash, data = data, count = r.count }
                self.sharedMissingCache, self.missingReportDirty = nil, true
            end
        end
    end
end

function GC:MissingPacket()
    local transfer = self.missingOutgoing
    if not transfer then return end
    local r, message = transfer.report
    if transfer.next == 0 then
        message = self:Fields("MB", 1, r.hash, r.stamp, r.author, #r.data, r.count, transfer.parts, transfer.token)
    else
        local first = (transfer.next - 1) * CHUNK + 1
        message = self:Fields("MD", transfer.token, transfer.next, r.data:sub(first, first + CHUNK - 1))
    end
    transfer.next = transfer.next + 1
    if transfer.next > transfer.parts then self.missingOutgoing = nil end
    return { message, "GUILD" }
end

function GC:MissingTick(now)
    if self.missingIncoming and now - self.missingIncoming.touched > 90 then
        self.missingIncoming, self.missingRequested, self.dirty = nil, nil, true
    end
    if self.missingCheckAt and now < self.missingCheckAt then return end
    self.missingCheckAt = now + 30
    if self.recipeCatalogue and self.missingReportDirty and not self.transfers[1] and not next(self.incoming) then self:BuildMissingReport() end
end
