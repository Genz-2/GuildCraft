local GC = GuildCraft
local professions = { ["2259"] = "Alchemy", ["2018"] = "Blacksmithing", ["7411"] = "Enchanting", ["4036"] = "Engineering",
    ["2108"] = "Leatherworking", ["3908"] = "Tailoring", ["2550"] = "Cooking", ["3273"] = "First Aid" }

local function Positive(value)
    return type(value) == "number" and value > 0 and value == math.floor(value) and value or nil
end

local function ItemName(id)
    local name = GetItemInfo(id)
    if name then return name end
    local learned = type(LootCodexLog) == "table" and type(LootCodexLog.items) == "table" and LootCodexLog.items[id]
    local item = type(learned) == "table" and learned or (LootCodexData and LootCodexData.items and LootCodexData.items[id])
    return type(item) == "table" and type(item[1]) == "string" and item[1] or ("Recipe item " .. id)
end

-- Resolve the teaching item, never the crafted output's drop locations. Several
-- teaching items can lead to one grouped output; retain all matching variants.
function GC:RecipeSourceItems(entry)
    local r, ids, seen, mapped = entry.recipe, {}, {}, false
    local profession = professions[entry.profKey or self.selectedProf]
    local function Add(id)
        if Positive(id) and not seen[id] then ids[#ids + 1], seen[id] = id, true end
    end
    Add(r.recipeItemID)
    local sources = type(LootCodexSources) == "table" and LootCodexSources or {}
    local ways = type(sources.craft) == "table" and sources.craft[r.itemID]
    for _, way in ipairs(type(ways) == "table" and ways or {}) do
        if type(way) == "table" and profession and way[1] == profession then mapped = true; Add(way[3]) end
    end
    if profession == "Enchanting" and Positive(r.spellID) then
        for _, enchant in ipairs(type(sources.enchant) == "table" and sources.enchant or {}) do
            if type(enchant) == "table" and enchant[1] == r.spellID then mapped = true; Add(enchant[5]) end
        end
    end
    return ids, profession, mapped
end

local function Describe(source)
    if type(source) ~= "table" then return end
    local text
    if type(LootCodex.DescribeSource) == "function" then
        local ok, value = pcall(LootCodex.DescribeSource, source)
        if ok and type(value) == "string" and value ~= "" then text = value end
    end
    if not text then
        text = type(source.name) == "string" and source.name or "Unknown source"
        if type(source.zone) == "string" and source.zone ~= "" then text = text .. " / " .. source.zone end
        if type(source.chance) == "number" and source.chance > 0 and source.chance <= 100 then
            text = text .. string.format(" / %.2f%%", source.chance)
        end
        if source.kind == "V" then text = "Vendor: " .. text
        elseif source.kind == "Q" then text = "Quest: " .. text .. (source.stock and "*" or "") end
    end
    if source.kind == "U" or source.kind == "B" or source.kind == "L" then text = "Drop: " .. text end
    return text
end

function GC:BuildRecipeSources(entry, step)
    local ids, profession, mapped = self:RecipeSourceItems(entry)
    local lines, stock, trainer = {}, false, nil
    if profession and Positive(entry.recipe.itemID) and type(LootCodex.TrainerReq) == "function" then
        local ok, rank = pcall(LootCodex.TrainerReq, profession, entry.recipe.itemID)
        if ok and type(rank) == "number" and rank >= 0 then trainer = rank end
    end
    if trainer then lines[#lines + 1] = "Trainer: " .. profession .. " (skill " .. trainer .. "; recorded by LootCodex)." end
    if #ids > 1 then lines[#lines + 1] = "Alternative recipe items for this grouped crafted item:" end
    for _, id in ipairs(ids) do
        if #lines > 0 then lines[#lines + 1] = "" end
        lines[#lines + 1] = ItemName(id)
        local ok, sources = pcall(LootCodex.GetSources, id)
        if not ok or type(sources) ~= "table" then
            lines[#lines + 1] = "  Source lookup is currently unavailable."
        elseif #sources == 0 then
            lines[#lines + 1] = "  No source recorded for this recipe item."
        else
            local seen = {}
            for i, source in ipairs(sources) do
                local text = Describe(source)
                if text and not seen[text] then lines[#lines + 1], seen[text] = "  " .. text, true end
                if type(source) == "table" and source.stock then stock = true end
                if i % 32 == 0 then step() end
            end
        end
        step()
    end
    if #lines == 0 then
        lines[1] = mapped and "No recipe item listed. Trainer or learning source not recorded." or "Recipe source not recorded in the installed catalogue."
    end
    if stock then lines[#lines + 1] = "\n* Quest data from standard WoW; Epoch may differ." end
    return { text = table.concat(lines, "\n"), recipeItemID = ids[1], recipeItemName = ids[1] and ItemName(ids[1]),
        credit = "Sources: TMPZ-LootCodex by Thempz" }
end

function GC:GetRecipeSources(entry)
    self.recipeSourceEntry = entry
    if not entry then self.recipeSourceJob = nil; return end
    if type(LootCodex) ~= "table" or type(LootCodex.GetSources) ~= "function" then
        self.recipeSourceJob = nil
        return { text = "Install TMPZ-LootCodex by Thempz to see where recipes are obtained.", credit = "" }
    end
    local r = entry.recipe
    local key = self:Fields(entry.profKey or self.selectedProf, r.itemID or 0, r.spellID or 0, r.recipeItemID or 0,
        tostring(LootCodexSources), tostring(LootCodex.GetSources))
    self.recipeSourceCache = self.recipeSourceCache or {}
    local cached, job = self.recipeSourceCache[key], self.recipeSourceJob
    if cached and GetTime() < cached.expires then
        self.recipeSourceJob = nil
        return cached
    end
    if not job or job.key ~= key then
        job = { key = key, after = GetTime() + 0.05 }
        job.worker = coroutine.create(function() return self:BuildRecipeSources(entry, coroutine.yield) end)
        self.recipeSourceJob = job
    end
    if cached then return cached end
    return { text = "Loading recipe sources...", credit = "TMPZ-LootCodex by Thempz" }
end

function GC:RecipeSourcesTick(now)
    local w = self.window
    if not w or not w:IsShown() or self.showSummary or not w.detailPanel:IsShown() or w.cataloguePanel:IsShown() then return end
    local job = self.recipeSourceJob
    if not job then
        if self.recipeSourceRefreshAt and now < self.recipeSourceRefreshAt then return end
        self.recipeSourceRefreshAt = now + 1
        if self.recipeSourceEntry then self:GetRecipeSources(self.recipeSourceEntry) end
        return
    end
    if now < job.after then return end
    local ok, result = coroutine.resume(job.worker)
    if not ok then
        result = { text = "Recipe sources are currently unavailable.", credit = "TMPZ-LootCodex by Thempz" }
    elseif coroutine.status(job.worker) ~= "dead" then return end
    result.expires = now + (ok and 30 or 10)
    if self:Count(self.recipeSourceCache) >= 64 then self.recipeSourceCache = {} end
    self.recipeSourceCache[job.key] = result
    self.recipeSourceJob, self.dirty = nil, true
end
