local GC = GuildCraft
-- Learned specialization spells, not the spells that teach or unlearn them.
-- IDs: AzerothCore 3.3.5a npc_professions.cpp (see docs/SPECIALIZATIONS.md).
local specs = {
    {10656, "2108", "Dragonscale"}, {10658, "2108", "Elemental"}, {10660, "2108", "Tribal"},
    {9788, "2018", "Armorsmith"}, {9787, "2018", "Weaponsmith"},
    {17041, "2018", "Master Axesmith"}, {17040, "2018", "Master Hammersmith"}, {17039, "2018", "Master Swordsmith"},
    {20219, "4036", "Gnomish"}, {20222, "4036", "Goblin"},
    {28672, "2259", "Transmutation"}, {28675, "2259", "Potion"}, {28677, "2259", "Elixir"},
    {26797, "3908", "Spellfire"}, {26798, "3908", "Mooncloth"}, {26801, "3908", "Shadoweave"},
}
local byID = {}
for _, spec in ipairs(specs) do byID[spec[1]] = spec end

local function Newer(stamp, hash, old)
    return not old or stamp > old.stamp or (stamp == old.stamp and hash > old.hash)
end

function GC:DecodeSpecializations(data)
    if type(data) ~= "string" or #data > 120 then return end
    local known, canonical = {}, {}
    if data ~= "" then
        for _, value in ipairs(self:Split(data, ",")) do
            local id = tonumber(value)
            if not byID[id] or known[id] or tostring(id) ~= value then return end
            known[id] = true
        end
    end
    for _, spec in ipairs(specs) do if known[spec[1]] then canonical[#canonical + 1] = tostring(spec[1]) end end
    if table.concat(canonical, ",") ~= data then return end
    return known
end

function GC:SpecializationReport(owner)
    if owner ~= self.player and not (self.verifiedMembers and self.verifiedMembers[owner]) then return end
    return self.store and self.store.specializations and self.store.specializations[owner]
end

function GC:ProfessionSpecialization(owner, key)
    local report = self.store and self.store.specializations and self.store.specializations[owner]
    if not report then return end
    local known, labels = self:DecodeSpecializations(report.data), {}
    if not known then return end
    local weaponBranch = known[17039] or known[17040] or known[17041]
    for _, spec in ipairs(specs) do
        if spec[2] == key and known[spec[1]] and not (spec[1] == 9787 and weaponBranch) then labels[#labels + 1] = spec[3] end
    end
    return #labels > 0 and table.concat(labels, " / ") or nil
end

function GC:ProfessionLabel(owner, key, prof)
    local name = prof and prof.name or (GetSpellInfo(tonumber(key) or 0)) or "Profession"
    local specialization = self:ProfessionSpecialization(owner, key)
    return specialization and (name .. " (" .. specialization .. ")") or name
end

function GC:StoreSpecializations(owner, stamp, data, hash)
    if not self:DecodeSpecializations(data) or self:Hash(data) ~= hash then return end
    self.store.specializations = self.store.specializations or {}
    local old = self.store.specializations[owner]
    if not Newer(stamp, hash, old) then return end
    if not old and self:Count(self.store.specializations) >= 1000 then return end
    self.store.specializations[owner] = { stamp = stamp, hash = hash, data = data }
    self.specializationRevision = (self.specializationRevision or 0) + 1
    self:Changed()
    self.announceAt = self.announceAt or (GetTime() + 3)
    return true
end

function GC:RefreshOwnSpecializations()
    if not self.character or not self.store then return end
    local known, names = {}, nil
    if type(IsSpellKnown) ~= "function" then
        if not GetNumSpellTabs or not GetSpellTabInfo or not GetSpellName then return end
        local count = GetNumSpellTabs()
        if not count or count == 0 then return end
        names = {}
        for tab = 1, count do
            local _, _, offset, total = GetSpellTabInfo(tab)
            if not offset or not total then return end
            for index = offset + 1, offset + total do
                local name = GetSpellName(index, BOOKTYPE_SPELL or "spell")
                if name then names[name] = true end
            end
        end
    end
    for _, spec in ipairs(specs) do
        local learned
        if names then learned = names[GetSpellInfo(spec[1]) or ""]
        else
            local ok, value = pcall(IsSpellKnown, spec[1])
            if not ok then return end
            learned = value == true or value == 1
        end
        if learned then known[#known + 1] = tostring(spec[1]) end
    end
    local data = table.concat(known, ",")
    local old = self:SpecializationReport(self.player)
    if (not old and data == "") or (old and old.data == data) then return end
    local stamp = math.max(time(), old and old.stamp + 1 or 0)
    if self:StoreSpecializations(self.player, stamp, data, self:Hash(data)) then
        self:Queue(self:Fields("SP", 1, self.player, stamp, data, self:Hash(data)), "GUILD")
    end
end

function GC:SpecializationTick(now)
    if self.specializationScanAt and now >= self.specializationScanAt then
        self.specializationScanAt = nil
        self:RefreshOwnSpecializations()
    end
end

function GC:AnnounceSpecializations()
    self.specializationIDs, self.specializationIndex = self:SortedKeys(self.store.specializations or {}), 1
end

function GC:SpecializationManifestPacket()
    if not self.specializationIDs then return end
    local message, count = self:Fields("SH", 1), 0
    while self.specializationIndex <= #self.specializationIDs do
        local owner = self.specializationIDs[self.specializationIndex]
        local r = self:SpecializationReport(owner)
        local addition = r and ("~" .. self:Fields(owner, r.stamp, r.hash))
        if addition and #message + #addition > 254 - #self.prefix then break end
        self.specializationIndex = self.specializationIndex + 1
        if addition then message, count = message .. addition, count + 1 end
    end
    if self.specializationIndex > #self.specializationIDs then self.specializationIDs = nil end
    if count > 0 then return { message, "GUILD" } end
end

function GC:ReceiveSpecializations(command, f, channel, who, sender)
    if not self.verifiedMembers[who] or f[2] ~= "1" then return end
    local now = GetTime()
    self.specializationRequests = self.specializationRequests or {}
    self.specializationReplies = self.specializationReplies or {}
    if command == "SH" and channel == "GUILD" and (#f - 2) % 3 == 0 then
        for i = 3, #f, 3 do
            local owner, stamp, hash = f[i], tonumber(f[i + 1]), f[i + 2]
            if owner ~= self.player and self.verifiedMembers[owner] and stamp and stamp > 0 and stamp == math.floor(stamp)
                and stamp <= time() + 300 and #hash <= 10 and hash:match("^%d+$") then
                local old, asked = self:SpecializationReport(owner), self.specializationRequests[owner]
                if Newer(stamp, hash, old) and (not asked or now - asked >= 30) then
                    self.specializationRequests[owner] = now
                    self:Queue(self:Fields("SW", 1, owner, hash), "WHISPER", sender)
                end
            end
        end
    elseif command == "SW" and channel == "WHISPER" and #f == 4 then
        local r = self:SpecializationReport(f[3])
        if not r or r.hash ~= f[4] then return end
        local key = who .. "\031" .. f[3]
        if self.specializationReplies[key] and now - self.specializationReplies[key] < 30 then return end
        self.specializationReplies[key] = now
        self:Queue(self:Fields("SP", 1, f[3], r.stamp, r.data, r.hash), "WHISPER", sender)
    elseif command == "SP" and #f == 6 then
        local owner, stamp, data, hash = f[3], tonumber(f[4]), f[5], f[6]
        if owner == self.player or not self.verifiedMembers[owner] or not stamp or stamp < 1 or stamp ~= math.floor(stamp)
            or stamp > time() + 300 or #hash > 10 or not hash:match("^%d+$") then return end
        if channel == "GUILD" and owner ~= who then return end
        self:StoreSpecializations(owner, stamp, data, hash)
        self.specializationRequests[owner] = nil
    end
end
