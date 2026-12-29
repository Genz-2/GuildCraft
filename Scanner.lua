local GC = GuildCraft
local professionSpells = { 2259, 2018, 7411, 4036, 45357, 25229, 2108, 3908, 2550, 3273, 2656, 2575 }

local function Text(value, limit)
    return tostring(value or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("[|%c]", " "):sub(1, limit)
end
local function ID(link, kind)
    return link and tonumber(link:match(kind .. ":(%d+)")) or 0
end

function GC:ProfessionKey(name)
    for _, id in ipairs(professionSpells) do
        local spellName, _, texture = GetSpellInfo(id)
        if spellName == name then return tostring(id), texture or self.unknownIcon end
    end
    return name, self.unknownIcon
end

function GC:PruneProfessions()
    if not GetNumSkillLines or not GetSkillLineInfo then return end
    local skills, count = {}, GetNumSkillLines()
    if not count or count == 0 then return end
    for i = 1, count do
        local name, header, expanded, rank = GetSkillLineInfo(i)
        if header and not expanded then return end -- A collapsed Skills category hides its professions.
        if name and not header and rank and rank > 0 then skills[name] = true end
    end
    if not next(skills) then return end
    local removed
    for key, prof in pairs(self.character.professions) do
        local name = prof.name
        if key == "2656" then name = GetSpellInfo(2575) or name end -- Smelting belongs to Mining.
        if tonumber(key) and not skills[name] then
            self.character.professions[key] = nil
            self:RemoveOwnProfession(key)
            removed = true
        end
    end
    if removed then self.announceAt = GetTime() + 2; self:Changed() end
end

function GC:Scan(manual)
    if not self.character then return end
    if self.importJob and not self.importJob.scanning then return end
    if not self.tradeOpen then
        if manual then self:Print("Open your profession or a guild member's profession link first.") end
        return
    end
    local linked, linkedOwner
    if IsTradeSkillLinked then linked, linkedOwner = IsTradeSkillLinked() end
    local context = linked and self:GetLinkedContext(linkedOwner)
    if linked and not context then return end
    local owner = context and context.owner or self.player
    local name, rank, maxRank = GetTradeSkillLine()
    local count = GetNumTradeSkills()
    if not name or name == "UNKNOWN" or name == "" or not rank or count == 0 then return end
    local key, icon = self:ProfessionKey(name)
    if not linked then self:PruneProfessions(); self:RefreshOwnSpecializations() end
    local prior = linked and self.records[self:RecordID(owner, key, self.player)]
    local old = linked and prior and not prior.deleted and prior.prof or (not linked and self.character.professions[key])
    local prof = old and self:Copy(old) or { name = Text(name, 100), recipes = {} }
    local full = self.importJob and self.importJob.full
    if full then prof.recipes = {} end
    prof.rank, prof.maxRank, prof.icon = rank, maxRank or rank, icon
    local category, added, scanned, incomplete, recipeRows = "", 0, 0, false, 0
    for i = 1, count do
        local recipeName, kind = GetTradeSkillInfo(i)
        if kind == "header" or kind == "subheader" then
            category = recipeName or ""
        elseif recipeName and kind then
            recipeRows = recipeRows + 1
            local recipeLink = GetTradeSkillRecipeLink and GetTradeSkillRecipeLink(i)
            local itemLink = GetTradeSkillItemLink(i)
            local spellID = ID(recipeLink, "enchant")
            if spellID == 0 then spellID = ID(recipeLink, "spell") end
            local itemID = ID(itemLink, "item")
            local recipeKey = spellID > 0 and ("s" .. spellID) or ("n" .. Text(recipeName, 170))
            local low, high = GetTradeSkillNumMade(i)
            local r = { name = Text(recipeName, 200), category = Text(category, 200), spellID = spellID, itemID = itemID,
                icon = GetTradeSkillIcon(i) or self.unknownIcon, minMade = low or 1, maxMade = high or low or 1,
                description = Text(GetTradeSkillDescription and GetTradeSkillDescription(i), 2000), reagents = {} }
            if context then r.observedAt = context.observedAt end
            local complete = true
            for j = 1, GetTradeSkillNumReagents(i) do
                local reagentName, texture, amount = GetTradeSkillReagentInfo(i, j)
                local link = GetTradeSkillReagentItemLink(i, j)
                if not reagentName or not amount or not link then complete = false end
                r.reagents[#r.reagents + 1] = { id = ID(link, "item"), name = Text(reagentName or "Unknown material", 200),
                    count = amount or 0, icon = texture or self.unknownIcon }
            end
            if complete then
                if not prof.recipes[recipeKey] then added = added + 1 end
                prof.recipes[recipeKey] = r
                scanned = scanned + 1
            else
                -- Keep the previous complete recipe while the client loads item data.
                incomplete = true
            end
        end
    end
    if self.importJob and self.importJob.progress then
        local progress = self.importJob.progress
        progress.stage, progress.read, progress.rows = 3, scanned, recipeRows
    end
    if incomplete then
        self.scanRetries = (self.scanRetries or 0) + 1
        if self.scanRetries <= 10 then self.scanAt = GetTime() + 2 end
    else self.scanRetries = 0 end
    if scanned == 0 then return end
    if self.importJob and incomplete then return false end
    if self.importJob and self.importJob.progress then self.importJob.progress.stage = 4 end
    -- Merge visible recipes; a search or collapsed category must never remove ownership.
    -- Stable revisions avoid re-sending a whole profession on every UI update.
    local previousScan = prof.scanned
    prof.scanned = 0
    local contentHash = self:Hash(self:Encode(prof))
    local changed = contentHash ~= prof.contentHash
    prof.scanned = changed and time() or (previousScan or time())
    prof.contentHash = contentHash
    if not linked then self.character.professions[key] = prof end
    local payload = self:Encode(prof)
    prof.revision = self:Hash(payload)
    self:PublishProfession(owner, key, prof, linked and "link" or "self", {
        observedAt = context and context.observedAt, link = context and context.raw,
        complete = full and not incomplete,
    })
    if context and context.raw and not self.importJob and not incomplete then
        local id = self:LinkID(context.raw)
        local entry = self.store.inbox[id]
        if entry then entry.state = "scanned" end
        if self.captureRetryAt then self.captureRetryAt[id] = nil end
    end
    self:Changed()
    if changed then
        self.announceAt = GetTime() + 3
    end
    if manual then
        self:Print(string.format("%s: %d visible recipes scanned, %d saved (%d new). Clear profession filters and expand categories to include everything.",
            name, scanned, self:Count(prof.recipes), added))
    end
    return not incomplete
end
