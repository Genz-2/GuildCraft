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

local function ItemRow(data, id)
    local learned = type(LootCodexLog) == "table" and type(LootCodexLog.items) == "table" and LootCodexLog.items[id]
    -- Read valid learned overrides directly, without invoking provider index
    -- builders or modifying its saved log, data tables or enum lists.
    if type(learned) == "table" and type(learned[1]) == "string" then return learned end
    return data[id]
end

local function Item(data, id)
    local row = ItemRow(data, id)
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
                        local subclass = ItemRow(data, itemID)[6]
                        local category = type(subclass) == "string" and subclass or nil
                        if type(subclass) == "number" and LootCodexData.enum and LootCodexData.enum.subclass then
                            category = LootCodexData.enum.subclass[subclass]
                        end
                        category = category or "Crafted items"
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
        if type(LootCodex) ~= "table" then
            self.catalogueError = "Install TMPZ-LootCodex by Thempz and its Data addon, or receive a guild missing list from another GuildCraft user. Me requires your own catalogue and profession scan."
            return nil, self.catalogueError
        end
        self.catalogueJob = { phase = "load", after = GetTime() + 0.15 }
        self.catalogueStatus = "Loading TMPZ-LootCodex by Thempz data..."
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
        -- Only the provider's raw data is needed. EnsureData also builds its
        -- complete item-search indexes, which can stall the first Missing click.
        local ok = true
        if not (LootCodexData and type(LootCodexData.items) == "table") then
            ok = type(LoadAddOn) == "function" and pcall(LoadAddOn, "TMPZ-LootCodex_Data")
        end
        local sources, data = LootCodexSources, LootCodexData and LootCodexData.items
        if not ok or type(data) ~= "table" or type(sources) ~= "table" or type(sources.craft) ~= "table" then
            Fail("The LootCodex catalogue could not be loaded. Enable its Data addon, then click Missing to retry."); return
        end
        job.phase, job.after = "build", now + 0.01
        job.worker = coroutine.create(function()
            return self:BuildRecipeCatalogue(sources, data, function(done, total)
                self.catalogueStatus = "Preparing recipe catalogue... " .. math.floor(done / math.max(1, total) * 100) .. "%"
                job.progress = done / math.max(1, total)
                coroutine.yield()
            end)
        end)
        self.catalogueStatus, job.progress = "Preparing recipe catalogue... 0%", 0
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
    if view ~= "known" then
        self.missingComparisonError = nil
        self:EnsureRecipeCatalogue(true); self.missingTarget = view
    end
    self.recipeView = view
    self.selectedProf = self.selectedProf or "all"
    self.selectedRecipe, self.recipeOffset = nil, 0
    self:RefreshUI()
end

-- Cache only derived, session-local comparisons. Recipe records and the wire
-- format are unchanged. A cheap input snapshot detects guild/scan/visibility changes.
function GC:MissingInputs(catalogue)
    local parts = { self.contextKey or "", tostring(catalogue), tostring(self.members), tostring(self.specializationRevision or 0) }
    local profiles, own = {}, {}
    for key, prof in pairs(self.character.professions) do
        own[key] = prof
        parts[#parts + 1] = "own:" .. key .. ":" .. tostring(prof) .. ":" .. tostring(prof.recipes)
    end
    for name, member in pairs(self.members) do
        local visible = self:IsMemberVisible(name)
        local verified = name == self.player or (self.verifiedMembers and self.verifiedMembers[name])
        parts[#parts + 1] = name .. (visible and ":v" or ":h") .. (verified and ":y" or ":n")
        for key, prof in pairs(member.professions) do
            if self:ProfessionOrder(key) then
                parts[#parts + 1] = key .. ":" .. tostring(prof) .. ":" .. tostring(prof.recipes)
                profiles[#profiles + 1] = { name = name, key = key, prof = prof, visible = visible, verified = verified }
            end
        end
    end
    return table.concat(parts, "\031"), profiles, own
end

function GC:BuildMissingComparison(catalogue, profiles, ownProfiles, step)
    local result = { summaries = {}, guild = {}, mine = {}, own = ownProfiles, filters = {} }
    local known, own = {}, {}
    local function Identities(key, recipe, callback)
        if (recipe.itemID or 0) > 0 then callback(key .. ":i" .. recipe.itemID) end
        if (recipe.spellID or 0) > 0 then callback(key .. ":s" .. recipe.spellID) end
    end
    for key, prof in pairs(ownProfiles) do
        for _, recipe in pairs(prof.recipes) do
            Identities(key, recipe, function(id) own[id] = true end)
            step("Checking your saved recipes")
        end
    end
    for _, value in ipairs(profiles) do
        local name, key, prof = value.name, value.key, value.prof
        local professionLabel = self:ProfessionLabel(name, key, prof)
        local summary = result.summaries[key]
        if value.visible then
            if not summary then
                summary = { key = key, name = prof.name, icon = prof.icon, members = 0, recipes = {} }
                result.summaries[key] = summary
            end
            summary.members = summary.members + 1
        end
        if value.visible or value.verified then
            for recipeKey, recipe in pairs(prof.recipes) do
                if value.visible then summary.recipes[recipeKey] = true end
                if value.verified then
                    Identities(key, recipe, function(id)
                        if not catalogue.entries[id] then return end
                        local match = known[id]
                        if not match then match = { crafters = {}, seen = {} }; known[id] = match end
                        -- Personal missing entries need crafter details. Guild entries
                        -- only need the known flag, including locally hidden members.
                        if value.visible and not own[id] and ownProfiles[key] then
                            match.recipe = recipe
                            if not match.seen[name] then
                                match.seen[name] = true
                                match.crafters[#match.crafters + 1] = { name = name, rank = prof.rank, maxRank = prof.maxRank,
                                    professionLabel = professionLabel,
                                    scanned = recipe.observedAt or prof.scanned, source = recipe.source or prof.source or "self",
                                    observer = recipe.observer or prof.observer or name }
                            end
                        end
                    end)
                end
                step("Checking saved guild recipes")
            end
        end
    end
    for key, prof in pairs(catalogue.professions) do
        local summary = result.summaries[key] or { key = key, name = prof.name, icon = prof.icon, members = 0, recipes = {} }
        result.summaries[key], summary.catalogueCount = summary, prof.count
    end
    local done, total = 0, self:Count(catalogue.entries)
    for id, candidate in pairs(catalogue.entries) do
        local match, mine = known[id], own[id]
        local personal = ownProfiles[candidate.profKey] and not mine
        if not match or personal then
            local entry = { key = candidate.key, recipe = match and match.recipe or candidate.recipe,
                profKey = candidate.profKey, profName = candidate.profName, crafters = match and match.crafters or {},
                knownByMe = mine and true or false, catalogue = true }
            table.sort(entry.crafters, function(a, b) return a.name < b.name end)
            local terms = { entry.recipe.name or "", entry.recipe.category or "", entry.profName or "", entry.recipe.recipeItemName or "" }
            for _, crafter in ipairs(entry.crafters) do
                terms[#terms + 1] = crafter.name
                terms[#terms + 1] = crafter.professionLabel or ""
            end
            entry.searchText = table.concat(terms, " "):lower()
            if not match then result.guild[#result.guild + 1] = entry end
            if personal then result.mine[#result.mine + 1] = entry end
        end
        done = done + 1
        step("Comparing catalogue recipes", done / math.max(1, total))
    end
    table.sort(result.guild, function(a, b) return a.key < b.key end)
    table.sort(result.mine, function(a, b) return a.key < b.key end)
    return result
end

function GC:MissingComparisonTick()
    local job = self.missingComparisonJob
    if not job then return end
    if job.context ~= self.contextKey then self.missingComparisonJob = nil; return end
    job.started = debugprofilestop and debugprofilestop() or nil
    local ok, result = coroutine.resume(job.worker)
    if not ok then
        self.missingComparisonJob = nil
        self.missingComparisonError = "The comparison could not be prepared. Click Missing to retry."
        self.dirty = true
    elseif coroutine.status(job.worker) == "dead" then
        self.missingComparisonJob = nil
        if job.signature == self:MissingInputs(job.catalogue) then
            result.signature, result.catalogue = job.signature, job.catalogue
            self.missingComparison = result
            self.missingCheckAt = nil
        end
        self.dirty = true
    end
end

function GC:GetMissingComparison(catalogue)
    local signature, profiles, own = self:MissingInputs(catalogue)
    local cache = self.missingComparison
    if cache and cache.signature == signature then return cache end
    local job = self.missingComparisonJob
    if not job or job.signature ~= signature then
        if self.missingComparisonError then return nil, self.missingComparisonError end
        job = { signature = signature, context = self.contextKey, catalogue = catalogue,
            status = "Checking saved recipes...", checked = 0 }
        job.worker = coroutine.create(function()
            return self:BuildMissingComparison(catalogue, profiles, own, function(phase, progress)
                job.checked = job.checked + 1
                if job.phase ~= phase or job.checked % 32 == 0 then
                    job.phase, job.progress = phase, progress
                    job.status = phase .. "... " .. (progress and (math.floor(progress * 100) .. "%") or (job.checked .. " checked"))
                end
                -- Bounded work per frame, with an additional 1 ms budget where
                -- the client exposes its profiler clock. No UI refresh per row.
                if job.checked % 32 == 0 and (job.checked % 256 == 0 or
                    (job.started and debugprofilestop() - job.started >= 1)) then coroutine.yield() end
            end)
        end)
        self.missingComparisonJob = job
        self:MissingComparisonTick()
        cache = self.missingComparison
        if cache and cache.signature == signature then return cache end
    end
    return nil, job.status
end

function GC:GetBrowseCatalogue(scope, query, onlineOnly, mineOnly, view)
    view = view or self.recipeView or "known"
    if view == "known" then return self:GetCatalogue(scope, query, onlineOnly, mineOnly) end
    local catalogue, reason = self:EnsureRecipeCatalogue()
    local report
    if not catalogue and view == "missingGuild" and not self.catalogueJob then catalogue, report = self:SharedMissingCatalogue() end
    if not catalogue then return {}, {}, reason, nil, true end
    local comparison, status = self:GetMissingComparison(catalogue)
    if not comparison then return {}, {}, status, report, true end
    query = (query or ""):lower()
    local list = view == "missingMe" and comparison.mine or comparison.guild
    local key = view .. "\031" .. (scope or "") .. "\031" .. query
    local filtered = comparison.filters[key]
    if not filtered then
        filtered = {}
        for _, entry in ipairs(list) do
            if (scope == "all" or scope == entry.profKey) and self:RecipeMatches(entry, query) then filtered[#filtered + 1] = entry end
        end
        -- Bound query caches while typing. The complete comparison remains reused.
        if self:Count(comparison.filters) >= 16 then comparison.filters = {} end
        comparison.filters[key] = filtered
    end
    local note = view == "missingMe" and "Not recorded for you; based on your saved profession scans." or "Not recorded for verified guild members; unscanned recipes may be known."
    if view == "missingMe" and not (scope == "all" and next(comparison.own) or comparison.own[scope]) then
        note = "Open your own profession window first. Missing for me requires a saved scan of that profession."
    end
    return comparison.summaries, filtered, note, report, false
end
