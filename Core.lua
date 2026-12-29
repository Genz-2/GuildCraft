GuildCraft = { version = "0.12.0", prefix = "GuildCraft2", roster = {}, peers = {} }
local GC = GuildCraft
local UNKNOWN_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"
GC.unknownIcon = UNKNOWN_ICON

function GC:Print(message)
    DEFAULT_CHAT_FRAME:AddMessage("|cff52c7beGuildCraft:|r " .. message)
end

function GC:Count(t)
    local n = 0
    for _ in pairs(t or {}) do n = n + 1 end
    return n
end

function GC:ShortName(name)
    return name and name:match("^[^-]+") or ""
end

function GC:SortedKeys(t)
    local keys = {}
    for key in pairs(t) do keys[#keys + 1] = key end
    table.sort(keys)
    return keys
end

-- A deliberately small data format. No loadstring or executable serialized data.
local function Escape(value)
    return tostring(value or ""):gsub("[%%~%^%c]", function(c) return string.format("%%%02X", c:byte()) end)
end
local function Unescape(value)
    return value:gsub("%%(%x%x)", function(hex) return string.char(tonumber(hex, 16)) end)
end
function GC:Fields(...)
    local values = {}
    for i = 1, select("#", ...) do values[i] = Escape(select(i, ...)) end
    return table.concat(values, "~")
end
function GC:Split(text, delimiter)
    local values, start = {}, 1
    while true do
        local at = text:find(delimiter, start, true)
        values[#values + 1] = text:sub(start, at and at - 1 or #text)
        if not at then return values end
        start = at + #delimiter
    end
end
function GC:Hash(text)
    local hash = 5381
    for i = 1, #text do hash = (hash * 33 + text:byte(i)) % 2147483647 end
    return tostring(hash)
end

function GC:Encode(prof)
    local records = { self:Fields("P", prof.name, prof.rank, prof.maxRank, prof.scanned, prof.icon) }
    for _, key in ipairs(self:SortedKeys(prof.recipes)) do
        local r = prof.recipes[key]
        records[#records + 1] = self:Fields("R", key, r.name, r.icon, r.category, r.spellID, r.itemID,
            r.minMade, r.maxMade, r.description, r.observedAt or 0)
        for _, g in ipairs(r.reagents or {}) do
            records[#records + 1] = self:Fields("G", g.id, g.name, g.count, g.icon)
        end
    end
    return table.concat(records, "^")
end

local function Number(value, max)
    local n = tonumber(value)
    if not n or n ~= math.floor(n) or n < 0 or n > max then return nil end
    return n
end
local function SafeText(value, max)
    return type(value) == "string" and #value <= max and not value:find("[%c|]")
end
function GC:Decode(data)
    if type(data) ~= "string" or #data > 900000 then return nil end
    local prof, recipe, count = nil, nil, 0
    for _, record in ipairs(self:Split(data, "^")) do
        local f = self:Split(record, "~")
        for i = 1, #f do f[i] = Unescape(f[i]) end
        if f[1] == "P" and not prof and #f == 6 then
            local rank, maxRank, scanned = Number(f[3], 10000), Number(f[4], 10000), Number(f[5], 9999999999)
            if not SafeText(f[2], 100) or f[2] == "" or not rank or not maxRank or not scanned
                or not SafeText(f[6], 200) then return nil end
            prof = { name = f[2], rank = rank, maxRank = maxRank, scanned = scanned, icon = f[6], recipes = {} }
        elseif f[1] == "R" and prof and (#f == 10 or #f == 11) then
            count = count + 1
            if count > 3000 or not SafeText(f[2], 180) or f[2] == "" or prof.recipes[f[2]]
                or not SafeText(f[3], 200) or not SafeText(f[4], 200) or not SafeText(f[5], 200)
                or not SafeText(f[10], 2000) then return nil end
            local spell, item, low, high = Number(f[6], 10000000), Number(f[7], 10000000), Number(f[8], 10000), Number(f[9], 10000)
            local observed = Number(f[11] or "0", 9999999999)
            if not spell or not item or not low or not high or not observed then return nil end
            recipe = { name = f[3], icon = f[4], category = f[5], spellID = spell, itemID = item,
                minMade = low, maxMade = high, description = f[10], observedAt = observed > 0 and observed or nil, reagents = {} }
            prof.recipes[f[2]] = recipe
        elseif f[1] == "G" and recipe and #f == 5 then
            local id, amount = Number(f[2], 10000000), Number(f[4], 10000)
            if not id or not amount or #recipe.reagents >= 20 or not SafeText(f[3], 200)
                or not SafeText(f[5], 200) then return nil end
            recipe.reagents[#recipe.reagents + 1] = { id = id, name = f[3], count = amount, icon = f[5] }
        else
            return nil
        end
    end
    return prof
end

function GC:Changed()
    self.dirty = true
    self.exportDirty = true
    self.notifyDirty = true
end

function GC:UpdateContext()
    local guild = GetGuildInfo("player")
    local key = self.realm .. "\031" .. (guild or "")
    if self.contextKey == key then return end
    if self.CancelCapture then self:CancelCapture() end
    self.openedTradeLink = nil
    if self.FinishRosterVerification then self:FinishRosterVerification() end
    self.verifiedMembers, self.missingMembers, self.rosterRetryAt, self.manualCapture = {}, {}, nil, nil
    self.contextKey, self.guildName = key, guild
    self.rosterVerifyAt = guild and (GetTime() + 2) or nil
    self.roster, self.peers, self.rosterComplete = {}, {}, false
    self.hasVerifiedFullRoster = nil
    self.sessionClientVersions = {}
    self.captureAttempts, self.captureRetryAt = {}, {}
    self.captureQuietUntil = nil
    self.captureProgress = nil
    if self.ResetSync then self:ResetSync() end
    if guild then
        self.db.guilds[key] = self.db.guilds[key] or {}
        self:OpenStore(self.db.guilds[key])
    else
        self:OpenStore({})
    end
    self:RememberClientVersion(self.player, self.version)
    self.specializationScanAt = GetTime() + 1
    self:Changed()
    if guild and GuildRoster then GuildRoster() end
    self.helloAt = GetTime() + 4
end

function GC:UpdateRoster()
    self:UpdateContext()
    if not self.guildName then return end
    local roster, valid = {}, true
    local count = GetNumGuildMembers(true)
    for i = 1, count do
        local name, _, _, _, _, _, _, _, online, _, class = GetGuildRosterInfo(i)
        if name then roster[self:ShortName(name)] = { online = online and true or false, class = class } else valid = false end
    end
    -- Roster data can briefly be empty during login or a guild change.
    if not roster[self.player] then self.missingMembers = {}; return end
    self.roster = roster
    self.rosterComplete = valid and self:Count(roster) == count and GetGuildRosterShowOffline and GetGuildRosterShowOffline() and true or false
    self:ApplyMembershipRoster(roster, self.rosterComplete)
    self:Changed()
end

function GC:IsOnline(name)
    if name == self.player then return true end
    return self.roster[name] and self.roster[name].online or false
end

local professionOrder = {
    ["2259"] = 1, Alchemy = 1, ["2018"] = 2, Blacksmithing = 2,
    ["7411"] = 3, Enchanting = 3, ["4036"] = 4, Engineering = 4,
    ["2108"] = 5, Leatherworking = 5, ["3908"] = 6, Tailoring = 6,
    ["2550"] = 7, Cooking = 7, ["3273"] = 8, ["First Aid"] = 8,
}
function GC:ProfessionOrder(key)
    return professionOrder[tostring(key)]
end

function GC:RecipeMatches(entry, query)
    if not query or query == "" then return true end
    if entry.searchText then
        for word in query:lower():gmatch("%S+") do
            if not entry.searchText:find(word, 1, true) then return false end
        end
        return true
    end
    local parts = { entry.recipe.name or "", entry.recipe.category or "", entry.profName or "", entry.recipe.recipeItemName or "" }
    for _, crafter in ipairs(entry.crafters or {}) do
        parts[#parts + 1] = crafter.name
        parts[#parts + 1] = crafter.professionLabel or ""
    end
    local haystack = table.concat(parts, " "):lower()
    for word in (query or ""):lower():gmatch("%S+") do
        if not haystack:find(word, 1, true) then return false end
    end
    return true
end

function GC:GetCatalogue(profName, query, onlineOnly, mineOnly)
    local professions, recipes = {}, {}
    query = (query or ""):lower()
    for name, member in pairs(self.members or {}) do
        for key, prof in pairs(member.professions) do
            if self:IsMemberVisible(name) and self:ProfessionOrder(key) then
            local summary = professions[key]
            if not summary then
                summary = { key = key, name = prof.name, icon = prof.icon, members = 0, recipes = {} }
                professions[key] = summary
            end
            summary.members = summary.members + 1
            local professionLabel = self:ProfessionLabel(name, key, prof)
            for recipeKey, r in pairs(prof.recipes) do
                summary.recipes[recipeKey] = true
                if (key == profName or profName == "all") and (not onlineOnly or self:IsOnline(name)) and (not mineOnly or name == self.player) then
                    local identity = profName == "all" and (key .. ":" .. recipeKey) or recipeKey
                    local entry = recipes[identity]
                    if not entry then entry = { key = identity, recipeKey = recipeKey, profKey = key, profName = prof.name, recipe = r, crafters = {}, scanned = 0 }; recipes[identity] = entry end
                    if (prof.scanned or 0) >= entry.scanned then entry.recipe, entry.scanned = r, prof.scanned or 0 end
                    entry.crafters[#entry.crafters + 1] = { name = name, rank = prof.rank, maxRank = prof.maxRank,
                        professionLabel = professionLabel,
                        scanned = r.observedAt or prof.scanned, source = r.source or prof.source or "self",
                        observer = r.observer or prof.observer or name }
                end
            end
            end
        end
    end
    local list = {}
    for _, entry in pairs(recipes) do
        if self:RecipeMatches(entry, query) then
            table.sort(entry.crafters, function(a, b)
                if self:IsOnline(a.name) ~= self:IsOnline(b.name) then return self:IsOnline(a.name) end
                return a.name < b.name
            end)
            list[#list + 1] = entry
        end
    end
    table.sort(list, function(a, b)
        if a.recipe.name == b.recipe.name then return a.key < b.key end
        return a.recipe.name < b.recipe.name
    end)
    return professions, list
end

function GC:Initialize()
    GuildCraftDB = GuildCraftDB or { version = 1, characters = {}, guilds = {} }
    self.db = GuildCraftDB
    -- Share saved observations without opening links, including on upgrade.
    -- A later explicit opt-in remains available and persists across logins.
    if (tonumber(self.db.automationVersion) or 0) < 2 then
        self.db.autoLinks, self.db.automationVersion = false, 2
    elseif self.db.autoLinks ~= true then
        self.db.autoLinks = false
    end
    -- Apply the new browsing defaults once, then retain the user's later choices.
    if (tonumber(self.db.browseDefaultsVersion) or 0) < 2 then
        self.db.groupRecipes, self.db.recipeSort = true, "skillDesc"
        self.db.browseDefaultsVersion = 2
    end
    self.db.characters, self.db.guilds = self.db.characters or {}, self.db.guilds or {}
    self.player, self.realm = UnitName("player"), GetRealmName()
    local key = self.realm .. "\031" .. self.player
    self.db.characters[key] = self.db.characters[key] or { professions = {} }
    self.character = self.db.characters[key]
    self:UpdateContext()
    self:PruneProfessions()
    if RegisterAddonMessagePrefix then RegisterAddonMessagePrefix(self.prefix) end
    self:CreateMinimapButton()
    self:InstallLinkHook()
    self:InitializeVersions()
    self:Print("Ready. Click the minimap book or type /gc. The ? button opens the guide.")
end

GC.events = CreateFrame("Frame")
GC.events:RegisterEvent("PLAYER_LOGIN")
GC.events:RegisterEvent("PLAYER_GUILD_UPDATE")
GC.events:RegisterEvent("GUILD_ROSTER_UPDATE")
GC.events:RegisterEvent("TRADE_SKILL_SHOW")
GC.events:RegisterEvent("TRADE_SKILL_UPDATE")
GC.events:RegisterEvent("TRADE_SKILL_CLOSE")
GC.events:RegisterEvent("CHAT_MSG_ADDON")
GC.events:RegisterEvent("SKILL_LINES_CHANGED")
GC.events:RegisterEvent("SPELLS_CHANGED")
GC.events:RegisterEvent("BAG_UPDATE")
GC.events:RegisterEvent("CHAT_MSG_GUILD")
GC.events:RegisterEvent("PLAYER_LOGOUT")
GC.events:SetScript("OnEvent", function(_, event, ...)
    if event == "PLAYER_LOGIN" then GC:Initialize(); return end
    if not GC.character then return end
    if event == "PLAYER_GUILD_UPDATE" then GC:UpdateContext()
    elseif event == "GUILD_ROSTER_UPDATE" then GC:UpdateRoster()
    elseif event == "TRADE_SKILL_SHOW" then GC.tradeOpen = true; GC.scanRetries = 0; GC.scanAt = GetTime() + 0.5
    elseif event == "TRADE_SKILL_UPDATE" and GC.tradeOpen then GC.scanAt = GetTime() + 0.5
    elseif event == "TRADE_SKILL_CLOSE" then GC.tradeOpen = false; GC.scanAt = nil; GC.openedTradeLink = nil
    elseif event == "CHAT_MSG_ADDON" then GC:Receive(...)
    elseif event == "CHAT_MSG_GUILD" then GC:CaptureChat(...)
    elseif event == "PLAYER_LOGOUT" then GC:FinishRosterVerification(); GC:UpdateExport(true)
    elseif event == "SKILL_LINES_CHANGED" then GC:PruneProfessions(); GC.specializationScanAt = GetTime() + 1
    elseif event == "SPELLS_CHANGED" then GC.specializationScanAt = GetTime() + 1
    elseif event == "BAG_UPDATE" then GC:Changed() end
end)
GC.events:SetScript("OnUpdate", function(_, elapsed)
    if not GC.character then return end
    local now = GetTime()
    GC:MembershipTick(now)
    GC:SpecializationTick(now)
    GC:CaptureTick(now)
    if GC.scanAt and now >= GC.scanAt then GC.scanAt = nil; GC:Scan() end
    GC:SyncTick(now, elapsed)
    GC:ExportTick(now)
    GC:VersionTick(now)
    GC:CatalogueTick(now)
    GC:SharedCatalogueTick()
    GC:SharedNameTick(now)
    GC:MissingComparisonTick()
    GC:RecipeSourcesTick(now)
    GC.uiElapsed = (GC.uiElapsed or 0) + elapsed
    if GC.uiElapsed >= 0.3 then
        GC.uiElapsed = 0
        if GC.charactersWindow and GC.charactersWindow:IsShown() then GC:RefreshCharacters() end
        if GC.window and GC.window:IsShown() then
            if GC.dirty then GC.dirty = false; GC:RefreshUI() end
            GC:RefreshStatus()
            GC:RefreshRecipeHover()
        end
    end
end)

SLASH_GUILDCRAFT1, SLASH_GUILDCRAFT2 = "/gc", "/guildcraft"
SlashCmdList.GUILDCRAFT = function(message)
    message = (message or ""):lower():match("^%s*(.-)%s*$")
    if message == "sync" then GC:RequestSync()
    elseif message == "characters" then GC:ToggleCharacters()
    elseif message == "verify" then GC:VerifyGuildMembers()
    elseif message == "status" then GC:PrintCaptureStatus()
    elseif message == "update" or message == "version" then GC:ShowUpdateLink()
    elseif message == "help" or message == "?" then GC:ShowHelp()
    elseif message == "scan" then GC:Scan(true)
    elseif message == "import" then GC:ImportNextLink(true)
    elseif message == "autolinks on" then GC.db.autoLinks = true; GC:Changed(); GC:Print("Automatic link opening enabled. Profession windows may open while you are idle.")
    elseif message == "autolinks off" then GC.db.autoLinks = false; GC.manualCapture = nil; GC:CancelCapture(); GC:Changed(); GC:Print("Automatic link opening disabled. Saved recipes still sync. Click a profession link to read it.")
    elseif message == "export" then GC.db.exportEnabled = true; GC:UpdateExport(true); GC:Print("Export prepared. /reload or logout writes GuildCraftExportJSON to GuildCraft.lua in SavedVariables.")
    elseif message == "exportoff" then GC.db.exportEnabled = false; GuildCraftExportJSON = nil; GC:Print("Automatic local export disabled.")
    elseif message == "resetmine" then
        GC:ResetMine()
        GC:Print("Your saved recipes have been cleared. Reopen each profession to record it again.")
    else GC:Toggle() end
end
