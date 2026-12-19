local GC = GuildCraft
-- Optional, read-only runtime integration with TMPZ-LootCodex by Thempz.
-- No provider files or full catalogue are bundled or copied into learned observations.
local professions = {
    Alchemy = "2259", Blacksmithing = "2018", Enchanting = "7411", Engineering = "4036",
    Leatherworking = "2108", Tailoring = "3908", Cooking = "2550", ["First Aid"] = "3273",
}

local function Positive(value)
    return type(value) == "number" and value > 0 and value == math.floor(value) and value or nil
end

local function Item(data, id)
    local row = data[id]
    if type(row) ~= "table" or type(row[1]) ~= "string" then return end
    if math.floor((tonumber(row[11]) or 0) / 2) % 2 == 1 then return end
    local icon = type(row[8]) == "string" and row[8] or "INV_Misc_QuestionMark"
    if not icon:find("\\", 1, true) then icon = "Interface\\Icons\\" .. icon end
    return row[1], icon
end

local function Materials(data, text)
    local list = {}
    for id, count in (type(text) == "string" and text or ""):gmatch("(%d+):(%d+)") do
        id, count = tonumber(id), tonumber(count)
        if id > 0 and count > 0 then
            local name, icon = Item(data, id)
            list[#list + 1] = { id = id, count = count, name = name or ("Item " .. id), icon = icon }
        end
    end
    return list
end

function GC:BuildRecipeCatalogue(sources, data, progress)
    local catalogue = { professions = {}, entries = {} }
    local processed, total = 0, self:Count(sources.craft) + #(type(sources.enchant) == "table" and sources.enchant or {})
    local function Step()
        processed = processed + 1
        if progress and processed % 32 == 0 then progress(processed, total) end
    end
    local function Add(profName, identity, recipe)
        local key = professions[profName]
        if not key then return end
        local prof = catalogue.professions[key]
        if not prof then
            local _, _, icon = GetSpellInfo(tonumber(key))
            prof = { key = key, name = profName, icon = icon or GC.unknownIcon }
            catalogue.professions[key] = prof
        end
        local id = key .. ":" .. identity
        local prior = catalogue.entries[id]
        if prior then
            -- The catalogue identifies crafted outputs, not every spell variant making that output.
            if recipe.requiredSkill and (not prior.recipe.requiredSkill or recipe.requiredSkill < prior.recipe.requiredSkill) then
                prior.recipe.requiredSkill = recipe.requiredSkill
            end
            return
        end
        catalogue.entries[id] = { key = "catalogue:" .. id, profKey = key, profName = profName, recipe = recipe, identity = identity }
        prof.count = (prof.count or 0) + 1
    end
    for itemID, ways in pairs(sources.craft) do
        if Positive(itemID) and type(ways) == "table" then
            local name, icon = Item(data, itemID)
            if name then
                for _, way in ipairs(ways) do
                    if type(way) == "table" and professions[way[1]] then
                        local recipeItem = Positive(way[3])
                        local recipeName = recipeItem and Item(data, recipeItem)
                        local category = type(data[itemID][6]) == "number" and LootCodexData.enum and LootCodexData.enum.subclass
                        category = category and category[data[itemID][6]] or "Crafted items"
                        Add(way[1], "i" .. itemID, { name = name, itemID = itemID, spellID = 0, icon = icon,
                            category = category, requiredSkill = Positive(way[2]), recipeItemID = recipeItem,
                            recipeItemName = recipeName, reagents = Materials(data, way[4]), catalogueOnly = true })
                    end
                end
            end
        end
        Step()
    end
    for _, enchant in ipairs(type(sources.enchant) == "table" and sources.enchant or {}) do
        if type(enchant) == "table" and Positive(enchant[1]) and type(enchant[2]) == "string" then
            local recipeItem = Positive(enchant[5])
            Add("Enchanting", "s" .. enchant[1], { name = enchant[2], spellID = enchant[1], itemID = 0,
                icon = "Interface\\Icons\\Trade_Engraving", category = "Enchantments", requiredSkill = Positive(enchant[4]),
                recipeItemID = recipeItem, recipeItemName = recipeItem and Item(data, recipeItem),
                description = type(enchant[3]) == "string" and enchant[3] or "", reagents = Materials(data, enchant[6]), catalogueOnly = true })
        end
        Step()
    end
    if not next(catalogue.entries) then return nil, "No supported crafting entries were found in TMPZ-LootCodex." end
    return catalogue
end

function GC:EnsureRecipeCatalogue(retry)
    if self.recipeCatalogue then return self.recipeCatalogue end
    if retry then self.catalogueError = nil end
    if self.catalogueError then return nil, self.catalogueError end
    if not self.catalogueJob then
        if type(LootCodex) ~= "table" or type(LootCodex.EnsureData) ~= "function" then
            self.catalogueError = "Install TMPZ-LootCodex by Thempz and its Data addon, or receive a guild missing list from another GuildCraft user. Me requires your own catalogue and profession scan."
            return nil, self.catalogueError
        end
        self.catalogueJob = { phase = "load", after = GetTime() + 0.1 }
        self.catalogueStatus = "Loading TMPZ-LootCodex by Thempz..."
        self.dirty = true
    end
    return nil, self.catalogueStatus
end

function GC:CatalogueTick(now)
    local job = self.catalogueJob
    if not job or now < job.after then return end
    local function Fail(reason)
        self.catalogueError, self.catalogueJob = reason, nil
        self.dirty = true
    end
    if job.phase == "load" then
        if InCombatLockdown() then
            if self.catalogueStatus ~= "Waiting for combat to end before loading the catalogue..." then
                self.catalogueStatus = "Waiting for combat to end before loading the catalogue..."
                self.dirty = true
            end
            return
        end
        local ok, ready = pcall(LootCodex.EnsureData)
        local sources, data = LootCodexSources, LootCodexData and LootCodexData.items
        if not ok or not ready or type(data) ~= "table" or type(sources) ~= "table" or type(sources.craft) ~= "table" then
            Fail("The LootCodex catalogue could not be loaded. Enable its Data addon, then click Missing to retry."); return
        end
        job.phase, job.after = "build", now + 0.01
        job.worker = coroutine.create(function()
            return self:BuildRecipeCatalogue(sources, data, function(done, total)
                self.catalogueStatus = "Preparing recipe catalogue... " .. math.floor(done / math.max(1, total) * 100) .. "%"
                self.dirty = true
                coroutine.yield()
            end)
        end)
        self.catalogueStatus, self.dirty = "Preparing recipe catalogue... 0%", true
        return
    end
    local ok, result, reason = coroutine.resume(job.worker)
    if not ok then Fail("The LootCodex catalogue could not be prepared. Click Missing to retry."); return end
    if coroutine.status(job.worker) == "dead" then
        if not result then Fail(reason or "No recipe catalogue entries were found."); return end
        self.recipeCatalogue, self.catalogueJob, self.catalogueError = result, nil, nil
        self.catalogueStatus, self.dirty = "Recipe catalogue ready.", true
        self.missingCheckAt = nil
        self.missingReportDirty = true
    end
end

function GC:SetRecipeView(view)
    if view ~= "known" and view ~= "missingMe" and view ~= "missingGuild" then return end
    if view ~= "known" then self:EnsureRecipeCatalogue(true); self.missingTarget = view end
    self.recipeView = view
    self.selectedProf = self.selectedProf or "all"
    self.selectedRecipe, self.recipeOffset = nil, 0
    self:RefreshUI()
end

function GC:GetBrowseCatalogue(scope, query, onlineOnly, mineOnly, view)
    view = view or self.recipeView or "known"
    if view == "known" then return self:GetCatalogue(scope, query, onlineOnly, mineOnly) end
    local summaries = self:GetCatalogue("all", "", false, false)
    local catalogue, reason = self:EnsureRecipeCatalogue()
    local report
    if not catalogue and view == "missingGuild" and not self.catalogueJob then catalogue, report = self:SharedMissingCatalogue() end
    if not catalogue then return summaries, {}, reason end
    local known, own = {}, {}
    local function Index(index, profKey, recipe, entry)
        for _, identity in ipairs({ (recipe.itemID or 0) > 0 and ("i" .. recipe.itemID) or "",
            (recipe.spellID or 0) > 0 and ("s" .. recipe.spellID) or "" }) do
            if identity ~= "" then
                local key = profKey .. ":" .. identity
                index[key] = index[key] or {}
                index[key][#index[key] + 1] = entry
            end
        end
    end
    -- Local hiding must not make a recipe known by a verified guild member look missing.
    for name, member in pairs(self.members) do
        if name == self.player or (self.verifiedMembers and self.verifiedMembers[name]) then
            for key, prof in pairs(member.professions) do
                for _, recipe in pairs(prof.recipes) do
                    local crafters = {}
                    if self:IsMemberVisible(name) then crafters[1] = { name = name, rank = prof.rank, maxRank = prof.maxRank,
                        scanned = recipe.observedAt or prof.scanned, source = recipe.source or prof.source or "self",
                        observer = recipe.observer or prof.observer or name } end
                    Index(known, key, recipe, { recipe = recipe, crafters = crafters })
                end
            end
        end
    end
    for key, prof in pairs(self.character.professions) do
        for _, recipe in pairs(prof.recipes) do Index(own, key, recipe, true) end
    end
    for key, prof in pairs(catalogue.professions) do
        if not summaries[key] then summaries[key] = { key = key, name = prof.name, icon = prof.icon, members = 0, recipes = {} } end
        summaries[key].catalogueCount = prof.count
    end
    local list, eligible = {}, 0
    for _, candidate in pairs(catalogue.entries) do
        if scope == "all" or scope == candidate.profKey then
            local id = candidate.profKey .. ":" .. candidate.identity
            local mine, matches = own[id], known[id]
            local scanned = self.character.professions[candidate.profKey]
            if scanned then eligible = eligible + 1 end
            if (view == "missingMe" and scanned and not mine) or (view == "missingGuild" and not matches) then
                local entry = { key = candidate.key, recipe = candidate.recipe, profKey = candidate.profKey,
                    profName = candidate.profName, crafters = {}, knownByMe = mine and true or false, catalogue = true }
                local seen = {}
                for _, match in ipairs(matches or {}) do
                    if #match.crafters > 0 then entry.recipe = match.recipe end
                    for _, crafter in ipairs(match.crafters) do
                        if not seen[crafter.name] then entry.crafters[#entry.crafters + 1] = crafter; seen[crafter.name] = true end
                    end
                end
                table.sort(entry.crafters, function(a, b) return a.name < b.name end)
                if self:RecipeMatches(entry, query) then list[#list + 1] = entry end
            end
        end
    end
    table.sort(list, function(a, b) return a.key < b.key end)
    local note = view == "missingMe" and "Not recorded for you; based on your saved profession scans." or "Not recorded for verified guild members; unscanned recipes may be known."
    if view == "missingMe" and eligible == 0 then note = "Open your own profession window first. Missing for me requires a saved scan of that profession." end
    return summaries, list, note, report
end
