local GC = GuildCraft
GuildCraftAPI = { version = 1 }
local API, listeners = GuildCraftAPI, {}

local function Quote(value)
    local escapes = { ['"'] = '\\"', ['\\'] = '\\\\', ['\b'] = '\\b', ['\f'] = '\\f', ['\n'] = '\\n', ['\r'] = '\\r', ['\t'] = '\\t' }
    return '"' .. tostring(value):gsub('[%z\1-\31\\"]', function(c)
        return escapes[c] or string.format('\\u%04x', c:byte())
    end) .. '"'
end

local function JSON(value)
    local kind = type(value)
    if kind == "string" then return Quote(value) end
    if kind == "number" then return (value == value and value ~= math.huge and value ~= -math.huge) and tostring(value) or "null" end
    if kind == "boolean" then return value and "true" or "false" end
    if kind ~= "table" then return "null" end
    local array, count, items = true, 0, {}
    for key in pairs(value) do
        count = count + 1
        if type(key) ~= "number" or key < 1 or key ~= math.floor(key) then array = false end
    end
    if array and count == #value then
        for i = 1, #value do items[i] = JSON(value[i]) end
        return "[" .. table.concat(items, ",") .. "]"
    end
    for _, key in ipairs(GC:SortedKeys(value)) do items[#items + 1] = Quote(key) .. ":" .. JSON(value[key]) end
    return "{" .. table.concat(items, ",") .. "}"
end

function API.GetSnapshot()
    if not GC.character then return nil, "GuildCraft is not ready" end
    local snapshot = { schemaVersion = 1, addonVersion = GC.version, generatedAt = time(),
        realm = GC.realm, guild = GC.guildName or "", collector = GC.player, members = {} }
    for _, name in ipairs(GC:SortedKeys(GC.members)) do
        if GC:IsMemberVisible(name) then
        local member = { name = name, online = GC:IsOnline(name), professions = {} }
        for _, key in ipairs(GC:SortedKeys(GC.members[name].professions)) do
            if GC:ProfessionOrder(key) then
            local p = GC.members[name].professions[key]
            local prof = { key = key, name = p.name, rank = p.rank, maxRank = p.maxRank, observedAt = p.scanned or 0, recipes = {} }
            prof.displayName = GC:ProfessionLabel(name, key, p)
            prof.specialization = GC:ProfessionSpecialization(name, key)
            for _, recipeKey in ipairs(GC:SortedKeys(p.recipes)) do
                local r = p.recipes[recipeKey]
                local recipe = { key = recipeKey, name = r.name, spellID = r.spellID or 0, itemID = r.itemID or 0,
                    minMade = r.minMade or 1, maxMade = r.maxMade or 1, category = r.category or "", description = r.description or "",
                    observedAt = r.observedAt or p.scanned or 0, source = r.source or p.source or "self",
                    observer = r.observer or p.observer or name, reagents = {} }
                for _, reagent in ipairs(r.reagents or {}) do
                    recipe.reagents[#recipe.reagents + 1] = { itemID = reagent.id, name = reagent.name, count = reagent.count }
                end
                prof.recipes[#prof.recipes + 1] = recipe
            end
            member.professions[#member.professions + 1] = prof
            end
        end
        if #member.professions > 0 then snapshot.members[#snapshot.members + 1] = member end
        end
    end
    return snapshot
end

function API.GetJSON()
    local snapshot, err = API.GetSnapshot()
    if not snapshot then return nil, err end
    return JSON(snapshot)
end

function API.RegisterListener(callback)
    if type(callback) ~= "function" then return false end
    listeners[callback] = true
    return true
end

function API.UnregisterListener(callback) listeners[callback] = nil end

function API.EnableExport(enabled)
    if not GC.db then return false end
    GC.db.exportEnabled = enabled and true or false
    if enabled then GC:UpdateExport(true) else GuildCraftExportJSON = nil end
    return true
end

function GC:UpdateExport(force)
    if not self.db or not self.db.exportEnabled then return end
    if force or self.exportDirty then
        GuildCraftExportJSON = API.GetJSON()
        self.exportDirty = false
    end
end

function GC:ExportTick(now)
    if now < (self.exportAt or 0) then return end
    self.exportAt = now + 2
    self:UpdateExport()
    if self.notifyDirty then
        self.notifyDirty = false
        for callback in pairs(listeners) do pcall(callback, "GUILDCRAFT_UPDATED") end
    end
end
