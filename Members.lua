local GC = GuildCraft

function GC:MemberState(name)
    self.store.membership = self.store.membership or {}
    local state = self.store.membership[name]
    if not state then state = {}; self.store.membership[name] = state end
    return state
end

function GC:IsMemberVisible(name)
    local state = self:MemberState(name)
    if state.hidden then return false end
    if name == self.player then return true end
    return self.verifiedMembers and self.verifiedMembers[name] and true or false
end

function GC:MemberStatus(name)
    local state = self:MemberState(name)
    if state.hidden then return "Hidden by you" end
    if state.inactive then return "Inactive - not in guild" end
    if self:IsMemberVisible(name) then return self:IsOnline(name) and "Guild member - online" or "Guild member - offline" end
    return "Awaiting verification"
end

function GC:SetMemberHidden(name, hidden)
    if not self.members[name] then return end
    self:MemberState(name).hidden = hidden and true or nil
    self:Changed()
    self:RefreshUI()
    self:RefreshCharacters()
end

function GC:ToggleMemberPin(name)
    local state = self:MemberState(name)
    state.pinned = not state.pinned or nil
    self:Changed()
    self:RefreshCharacters()
end

function GC:ApplyMembershipRoster(roster, complete)
    self.verifiedMembers = self.verifiedMembers or {}
    self.missingMembers = self.missingMembers or {}
    for name in pairs(roster) do
        if not self.verifiedMembers[name] then self.missingReportDirty = true end
        local state = self:MemberState(name)
        state.inactive, state.checkedAt = nil, time()
        self.verifiedMembers[name], self.missingMembers[name] = true, nil
    end
    if not complete then
        -- A partial response interrupts absence verification; it is never evidence of leaving.
        self.missingMembers = {}
        return
    end
    if not self.hasVerifiedFullRoster then self.missingReportDirty = true end
    self.hasVerifiedFullRoster = true
    for name in pairs(self.members) do
        if name ~= self.player and not roster[name] then
            if self.verifiedMembers[name] then self.missingReportDirty = true end
            self.verifiedMembers[name] = nil
            local first = self.missingMembers[name]
            if first and GetTime() - first >= 5 then
                local state = self:MemberState(name)
                state.inactive, state.checkedAt = true, time()
            elseif not first then
                self.missingMembers[name] = GetTime()
                self.rosterRetryAt = GetTime() + 6
            end
        end
    end
end

function GC:FinishRosterVerification()
    local request = self.rosterVerification
    self.rosterVerification = nil
    if request and request.restoreOffline ~= nil and SetGuildRosterShowOffline then
        SetGuildRosterShowOffline(request.restoreOffline)
    end
end

function GC:VerifyGuildMembers(quiet)
    if not self.guildName then self:Print("Join a guild to verify membership."); return end
    if self.rosterVerification then self:Print("Guild verification is already running."); return end
    local now = GetTime()
    self.rosterVerifyAt = nil
    self.rosterVerification = { started = now, next = now + 6, deadline = now + 24, quiet = quiet }
    if GetGuildRosterShowOffline and SetGuildRosterShowOffline and not GetGuildRosterShowOffline() then
        self.rosterVerification.restoreOffline = false
        SetGuildRosterShowOffline(true)
    end
    if GuildRoster then GuildRoster() end
    if not quiet then self:Print("Checking the full guild roster, including offline characters. Missing names need two complete checks; saved recipes are kept.") end
end

function GC:MembershipTick(now)
    if self.rosterVerifyAt and now >= self.rosterVerifyAt then self:VerifyGuildMembers(true) end
    local request = self.rosterVerification
    if request then
        if now >= request.deadline then
            self:FinishRosterVerification()
            if not request.quiet then self:Print("Guild check finished. Unverified characters remain pending; nothing was deleted.") end
            self:Changed()
        elseif now >= request.next then
            request.next = now + 6
            if GuildRoster then GuildRoster() end
        end
    elseif self.rosterRetryAt and now >= self.rosterRetryAt then
        self.rosterRetryAt = nil
        if GuildRoster then GuildRoster() end
    end
end

function GC:GetCharacterList(query)
    local list = {}
    query = (query or ""):lower()
    for name, member in pairs(self.members) do
        local professions = {}
        for key, prof in pairs(member.professions) do
            if self:ProfessionOrder(key) then professions[#professions + 1] = { key = key, name = prof.name } end
        end
        table.sort(professions, function(a, b) return self:ProfessionOrder(a.key) < self:ProfessionOrder(b.key) end)
        local names = {}
        for _, prof in ipairs(professions) do names[#names + 1] = prof.name end
        local text = table.concat(names, ", ")
        if #professions > 0 and (name .. " " .. text):lower():find(query, 1, true) then
            list[#list + 1] = { name = name, professions = text, status = self:MemberStatus(name), state = self:MemberState(name) }
        end
    end
    table.sort(list, function(a, b)
        if not not a.state.pinned ~= not not b.state.pinned then return a.state.pinned and true or false end
        return a.name < b.name
    end)
    return list
end
