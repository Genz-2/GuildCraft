local GC = GuildCraft

function GC:RecipeSkill(recipe)
    if recipe.requiredSkill and recipe.requiredSkill > 0 then return recipe.requiredSkill end
    return self.recipeSkills and self.recipeSkills[recipe.spellID]
end

function GC:KnowsEntry(entry)
    if entry.knownByMe ~= nil then return entry.knownByMe end
    local own = self.character.professions[entry.profKey or self.selectedProf]
    return own and own.recipes[entry.recipeKey or entry.key] and true or false
end

function GC:RecipeSortSettings()
    local mode = self.db.recipeSort or "skillDesc"
    local field = (mode == "name" or mode == "nameDesc") and "name" or "skill"
    return field, (mode == "name" or mode == "skillAsc") and "asc" or "desc"
end

function GC:SetRecipeSort(field, direction)
    local currentField, currentDirection = self:RecipeSortSettings()
    field, direction = field or currentField, direction or currentDirection
    if (field ~= "name" and field ~= "skill") or (direction ~= "asc" and direction ~= "desc") then return end
    if field == "name" then self.db.recipeSort = direction == "asc" and "name" or "nameDesc"
    else self.db.recipeSort = direction == "asc" and "skillAsc" or "skillDesc" end
    self.recipeOffset = 0
    self:RefreshUI()
end

function GC:RecipeCategory(entry)
    local name = entry.recipe.category
    name = name and name ~= "" and name or "Other"
    return self.selectedProf == "all" and ((entry.profName or "Profession") .. " / " .. name) or name
end

function GC:RecipeDisplayList(list)
    local mode, grouped = self.db.recipeSort or "skillDesc", self.db.groupRecipes ~= false
    local parts = { self.selectedProf or "", mode, tostring(grouped) }
    for key, collapsed in pairs(self.db.collapsedRecipes or {}) do if collapsed then parts[#parts + 1] = key end end
    local signature = table.concat(parts, "\031")
    local cached = list.displayCache
    if cached and cached.signature == signature then return cached.rows end
    local sorted = {}
    for _, entry in ipairs(list) do sorted[#sorted + 1] = entry end
    table.sort(sorted, function(a, b)
        if grouped then
            if self.selectedProf == "all" and a.profKey ~= b.profKey then
                return (self:ProfessionOrder(a.profKey) or 99) < (self:ProfessionOrder(b.profKey) or 99)
            end
            local left, right = self:RecipeCategory(a), self:RecipeCategory(b)
            if left ~= right then return left < right end
        end
        if mode == "skillAsc" or mode == "skillDesc" then
            local left, right = self:RecipeSkill(a.recipe), self:RecipeSkill(b.recipe)
            if left ~= right then
                if left == nil then return false end
                if right == nil then return true end
                if mode == "skillDesc" then return left > right end
                return left < right
            end
        end
        local left, right = a.recipe.name:lower(), b.recipe.name:lower()
        if left ~= right then
            if mode == "nameDesc" then return left > right end
            return left < right
        end
        return a.key < b.key
    end)
    if not grouped then list.displayCache = { signature = signature, rows = sorted }; return sorted end
    self.db.collapsedRecipes = self.db.collapsedRecipes or {}
    local rows, header = {}, nil
    for _, entry in ipairs(sorted) do
        local category = self:RecipeCategory(entry)
        if not header or header.category ~= category then
            local key = (self.selectedProf or "") .. "\031" .. category
            header = { isHeader = true, category = category, key = key, count = 0,
                collapsed = self.db.collapsedRecipes[key] and true or false }
            rows[#rows + 1] = header
        end
        header.count = header.count + 1
        if not header.collapsed then rows[#rows + 1] = entry end
    end
    list.displayCache = { signature = signature, rows = rows }
    return rows
end

function GC:MaxRecipeOffset(list)
    local height, first = 0, #list + 1
    for i = #list, 1, -1 do
        height = height + (list[i].isHeader and 26 or 60)
        if height > 420 then break end
        first = i
    end
    return math.max(0, first - 1)
end
