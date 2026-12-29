local GC = GuildCraft

local function GUID(value)
    if type(value) ~= "string" then return end
    value = value:gsub("^0[xX]", ""):upper()
    if #value > 16 or not value:match("^%x+$") then return end
    value = value:gsub("^0+", "")
    return value ~= "" and value or nil
end

function GC:ParseTradeLink(link)
    if type(link) ~= "string" or #link > 2048 then return end
    local raw = link:match("|H(trade:[^|]+)|h") or link
    local spell, rank, maxRank, guid, bits = raw:match("^trade:(%d+):(%d+):(%d+):([%xxX]+):([%w%+/=]+)$")
    spell, rank, maxRank = tonumber(spell), tonumber(rank), tonumber(maxRank)
    if not spell or spell <= 0 or spell > 10000000 or not rank or rank > 10000
        or not maxRank or maxRank > 10000 or rank > maxRank or not GUID(guid) then return end
    return { raw = raw, spell = spell, rank = rank, maxRank = maxRank, guid = GUID(guid), bits = bits }
end

function GC:LinkID(raw)
    local parsed = self:ParseTradeLink(raw)
    local identity = parsed and self:Fields(parsed.spell, parsed.rank, parsed.maxRank, parsed.guid, parsed.bits) or raw
    return self:Hash(identity) .. "-" .. self:Hash(identity:reverse())
end

function GC:LinkedProfession(parsed)
    if not parsed then return end
    -- Links use the learned rank's spell ID (e.g. Artisan Enchanting), while
    -- our directory uses the base profession ID. Resolve through the localized name.
    local name, _, icon = GetSpellInfo(parsed.spell)
    local key = name and self:ProfessionKey(name)
    if key and self:ProfessionOrder(key) then return key, name, icon or self.unknownIcon end
    if self:ProfessionOrder(parsed.spell) then
        return tostring(parsed.spell), name or ("Profession " .. parsed.spell), icon or self.unknownIcon
    end
end

function GC:TrackOpenedLink(link)
    if type(link) ~= "string" or not link:match("^trade:") then return end
    local parsed = self:ParseTradeLink(link)
    -- GetTradeSkillListLink can generate the local player's link even when
    -- another character's recipes are displayed (including invalid ranks when
    -- the local player has no profession). Keep the actual clicked link instead.
    self.openedTradeLink = { raw = parsed and parsed.raw, key = self:LinkedProfession(parsed),
        context = self.contextKey, observedAt = time() }
    self.scanRetries, self.scanAt = 0, GetTime() + 0.5
    return self.openedTradeLink
end

function GC:InstallLinkHook()
    if self.linkHookInstalled or not hooksecurefunc then return end
    hooksecurefunc("SetItemRef", function(link) GC:TrackOpenedLink(link) end)
    self.linkHookInstalled = true
end

function GC:WatchCaptureTooltip(job)
    local tooltip = ItemRefTooltip
    if not tooltip or not tooltip.SetHyperlink or not hooksecurefunc then return end
    job.tooltip, job.tooltipWasShown = tooltip, tooltip:IsShown()
    if self.captureTooltipFrame == tooltip then return end
    hooksecurefunc(tooltip, "SetHyperlink", function(frame, link)
        local active = GC.importJob
        if active and active.tooltip == frame then active.tooltipLink = link end
    end)
    self.captureTooltipFrame = tooltip
end

function GC:ClearCaptureTooltip(job)
    -- SetItemRef shows ItemRefTooltip before handing a trade link to the client.
    -- Only remove that exact automatic link, never an existing or later user tooltip.
    if not job or not job.tooltip or job.tooltipWasShown or job.tooltipLink ~= job.entry.raw
        or not job.view or self.openedTradeLink ~= job.view then return end
    if job.tooltip:IsShown() then
        if HideUIPanel then HideUIPanel(job.tooltip) else job.tooltip:Hide() end
    end
end

function GC:CaptureOwnsView(job)
    if not job.view or self.openedTradeLink ~= job.view or job.view.context ~= self.contextKey
        or not self.tradeOpen then return false end
    local linked, owner = IsTradeSkillLinked()
    owner = self:ShortName(owner)
    if not linked or owner == "" then return false end
    local name = GetTradeSkillLine()
    local key = name and self:ProfessionKey(name)
    if key ~= job.view.key then return false end
    local expected = job.entry.owner or job.view.owner
    return not expected or owner == expected
end

function GC:RememberLink(parsed, sender, senderGUID, observedAt, knownOwner)
    if not self.guildName or not self.store then return end
    local key, name, icon = self:LinkedProfession(parsed)
    if not key then return end
    local id = self:LinkID(parsed.raw)
    local previous = self.store.inbox[id]
    if previous and (previous.state ~= "scanned" or time() - previous.observedAt < 3600) then return previous end
    local owner = knownOwner
    if not owner and GUID(senderGUID) == parsed.guid then owner = self:ShortName(sender) end
    if not owner and GetPlayerInfoByGUID then
        local fullGUID = "0x" .. string.rep("0", 16 - #parsed.guid) .. parsed.guid
        local ok, _, _, _, _, _, name = pcall(GetPlayerInfoByGUID, fullGUID)
        if ok and name and self.roster[self:ShortName(name)] then owner = self:ShortName(name) end
    end
    if owner == self.player then return end
    if self.rosterComplete and owner and not self.roster[owner] then return end
    if self:Count(self.store.inbox) >= 500 and not previous then
        local oldestID, oldest
        for key, entry in pairs(self.store.inbox) do
            if entry.state == "scanned" and (not oldest or entry.observedAt < oldest) then oldestID, oldest = key, entry.observedAt end
        end
        if not oldestID then return end
        self.store.inbox[oldestID] = nil
    end
    local entry = { raw = parsed.raw, owner = owner, postedBy = self:ShortName(sender),
        observedAt = observedAt or time(), state = "pending" }
    self.store.inbox[id] = entry
    if self.captureProgress and self.captureProgress.running then self.captureProgress.queueDirty = true end
    if owner and not knownOwner then
        if not self.records[self:RecordID(owner, key, self.player)] then
            self:PublishProfession(owner, key, { name = name, rank = parsed.rank, maxRank = parsed.maxRank,
                icon = icon or self.unknownIcon, recipes = {} }, "link", { link = parsed.raw, observedAt = entry.observedAt })
        end
    end
    self:Changed()
    return entry
end

function GC:CaptureChat(message, sender, language, channel, target, flags, zone, channelID, base, unused, lineID, senderGUID)
    if not self.guildName or type(message) ~= "string" or #message > 8192 then return end
    local count = 0
    for raw in message:gmatch("|H(trade:[^|]+)|h") do
        local parsed = self:ParseTradeLink(raw)
        if parsed then self:RememberLink(parsed, sender, senderGUID) end
        count = count + 1
        if count == 4 then break end
    end
end

function GC:ConsiderRelayedLink(record)
    if next(record.prof.recipes) then return end
    local parsed = self:ParseTradeLink(record.link)
    if parsed then self:RememberLink(parsed, record.observer, nil, record.observedAt, record.owner) end
end

function GC:GetLinkedContext(owner)
    owner = self:ShortName(owner)
    if owner == "" or owner == self.player or not self.guildName then return end
    if self.rosterComplete and not self.roster[owner] then return end
    local view = self.openedTradeLink
    local name = GetTradeSkillLine()
    local key = name and self:ProfessionKey(name)
    local raw = view and view.context == self.contextKey and view.key == key
        and (not view.owner or view.owner == owner) and view.raw or nil
    local entry = raw and self.store.inbox[self:LinkID(raw)]
    if entry and entry.owner and entry.owner ~= owner then raw, entry = nil, nil end
    if not self.roster[owner] and not (entry and entry.owner == owner) then return end
    -- The API supplies the owner, so a forwarded link is never assigned to its poster.
    if entry then entry.owner = owner end
    if raw then view.owner = owner end
    -- A view opened without SetItemRef can still be scanned from its verified
    -- API owner and actual recipe rows; do not fabricate a replayable hyperlink.
    return { owner = owner, raw = raw, observedAt = entry and entry.observedAt
        or (raw and view.observedAt) or time() }
end

local interactionPanels = {
    "LootFrame", "MerchantFrame", "BankFrame", "GuildBankFrame", "MailFrame", "TradeFrame", "AuctionFrame",
    "GossipFrame", "QuestFrame", "QuestLogFrame", "QuestLogDetailFrame", "WorldMapFrame", "GameMenuFrame",
    "OptionsFrame", "InterfaceOptionsFrame", "VideoOptionsFrame", "AudioOptionsFrame", "TaxiFrame",
    "ClassTrainerFrame", "TrainerFrame", "CraftFrame", "CharacterFrame", "FriendsFrame", "SpellBookFrame",
    "PlayerTalentFrame", "TalentFrame", "AchievementFrame", "InspectFrame", "ItemSocketingFrame", "DressUpFrame", "ItemRefTooltip",
}

local function Shown(frame)
    return frame and frame.IsShown and frame:IsShown()
end

function GC:CaptureActivityReason()
    local reason
    if (GetUnitSpeed and (tonumber(GetUnitSpeed("player")) or 0) > 0) or (IsFalling and IsFalling())
        or (UnitOnTaxi and UnitOnTaxi("player")) then
        reason = "Waiting until you stop moving."
    elseif GetCurrentKeyBoardFocus and Shown(GetCurrentKeyBoardFocus()) then
        reason = "Waiting until you finish typing."
    elseif IsMouseButtonDown and (IsMouseButtonDown("LeftButton") or IsMouseButtonDown("RightButton")) then
        reason = "Waiting until you finish using the mouse."
    else
        for _, name in ipairs(interactionPanels) do
            if Shown(_G[name]) then reason = "Waiting for other game windows to close."; break end
        end
        if not reason then
            for name in pairs(UIPanelWindows or {}) do
                if type(name) == "string" and name ~= "TradeSkillFrame" and not name:match("^GuildCraft") and Shown(_G[name]) then
                    reason = "Waiting for other game windows to close."; break
                end
            end
        end
        if not reason then
            for i = 1, 13 do
                if Shown(_G["ContainerFrame" .. i]) or (i <= 4 and Shown(_G["StaticPopup" .. i])) then
                    reason = "Waiting for bags or dialogs to close."; break
                end
            end
        end
    end
    if reason then self.captureQuietUntil = GetTime() + 3; return reason end
    if self.captureQuietUntil and GetTime() < self.captureQuietUntil then return "Waiting a moment before reading links." end
end

local function Busy()
    if (InCombatLockdown and InCombatLockdown()) or (UnitAffectingCombat and UnitAffectingCombat("player")) then
        return "Waiting for combat to end."
    end
    if (UnitCastingInfo and UnitCastingInfo("player")) or (UnitChannelInfo and UnitChannelInfo("player")) then
        return "Waiting for your current cast or craft to finish."
    end
    -- In the legacy client the repeat count can be 1 while idle. It is not a busy flag.
    -- The casting APIs above cover a single craft; >1 protects the gaps in a repeat queue.
    if not (IsTradeSkillLinked and IsTradeSkillLinked()) and GetTradeskillRepeatCount
        and (tonumber(GetTradeskillRepeatCount()) or 1) > 1 then
        return "Waiting for the crafting queue to finish."
    end
    if (IsShiftKeyDown and IsShiftKeyDown()) or (IsControlKeyDown and IsControlKeyDown())
        or (IsAltKeyDown and IsAltKeyDown()) then
        return "Release Shift, Ctrl and Alt to let automatic reading continue."
    end
    if not GC.importJob then return GC:CaptureActivityReason() end
end

local function ReadFilters()
    local saved = {}
    if GetTradeSkillItemNameFilter then saved.name = GetTradeSkillItemNameFilter() end
    if TradeSkillFrameEditBox then saved.text = TradeSkillFrameEditBox:GetText() end
    if GetTradeSkillItemLevelFilter then saved.minLevel, saved.maxLevel = GetTradeSkillItemLevelFilter() end
    if TradeSkillFrameAvailableFilterCheckButton then saved.makeable = TradeSkillFrameAvailableFilterCheckButton:GetChecked() end
    if TradeSkillFrameOnlyShowSkillUpsCheckButton then saved.skillUps = TradeSkillFrameOnlyShowSkillUpsCheckButton:GetChecked() end
    for _, filter in ipairs({ { "slots", GetTradeSkillInvSlots, GetTradeSkillInvSlotFilter },
        { "classes", GetTradeSkillSubClasses, GetTradeSkillSubClassFilter } }) do
        if filter[2] and filter[3] then
            saved[filter[1]] = {}
            for i = 0, select("#", filter[2]()) do if filter[3](i) then table.insert(saved[filter[1]], i) end end
        end
    end
    return saved
end

local function ClearFilters()
    local full = true
    local calls = {
        { SetTradeSkillItemNameFilter, nil }, { SetTradeSkillItemLevelFilter, 0, 0 },
        { SetTradeSkillInvSlotFilter, 0, 1, 1 }, { SetTradeSkillSubClassFilter, 0, 1, 1 },
        { TradeSkillOnlyShowMakeable, nil }, { ExpandTradeSkillSubClass, 0 },
    }
    for _, call in ipairs(calls) do
        if not call[1] or not pcall(call[1], call[2], call[3], call[4]) then full = false end
    end
    if TradeSkillOnlyShowSkillUps then pcall(TradeSkillOnlyShowSkillUps, nil) end
    return full
end

local function RestoreFilters(saved)
    if not saved then return end
    if TradeSkillOnlyShowMakeable then pcall(TradeSkillOnlyShowMakeable, saved.makeable) end
    if TradeSkillOnlyShowSkillUps then pcall(TradeSkillOnlyShowSkillUps, saved.skillUps) end
    for _, filter in ipairs({ { saved.slots, SetTradeSkillInvSlotFilter }, { saved.classes, SetTradeSkillSubClassFilter } }) do
        if filter[1] and filter[2] then
            for i, index in ipairs(filter[1]) do pcall(filter[2], index, 1, i == 1 and 1 or nil) end
        end
    end
    if TradeSkillFrameEditBox and saved.text then TradeSkillFrameEditBox:SetText(saved.text) end
    if SetTradeSkillItemNameFilter then pcall(SetTradeSkillItemNameFilter, saved.name) end
    if SetTradeSkillItemLevelFilter and saved.minLevel then pcall(SetTradeSkillItemLevelFilter, saved.minLevel, saved.maxLevel) end
end

function GC:CancelCapture()
    local job = self.importJob
    if not job then return end
    local ownsView = self:CaptureOwnsView(job)
    self:ClearCaptureTooltip(job)
    self.importJob = nil
    local progress = self.captureProgress
    local item = progress and progress.items[job.id]
    if item then
        item.state = job.entry.state == "scanned" and "done" or "failed"
        item.reason = job.failure or (item.state == "failed" and "Reading interrupted. This link is still unread." or nil)
        item.owner = job.entry.owner or item.owner
        if item.state == "done" then item.stage = 5 end
    end
    self.captureRetryAt = self.captureRetryAt or {}
    if job.entry.state == "scanned" then self.captureRetryAt[job.id] = nil
    else
        local delays = { 30, 120, 600, 1800 }
        local attempts = self.captureAttempts and self.captureAttempts[job.id] or 1
        self.captureRetryAt[job.id] = GetTime() + delays[math.min(4, math.max(1, attempts))]
    end
    if ownsView or not self.tradeOpen then self.scanAt = nil
    else self.scanAt = self.scanAt or (GetTime() + 0.5) end
    if ownsView then
        RestoreFilters(job.filters)
        if CloseTradeSkill then pcall(CloseTradeSkill) end
        -- CloseTradeSkill can leave the frame visible with some 3.3.5 UI replacements.
        -- Only dismiss our imported view, never a profession the player switched to.
        if (not self.openedTradeLink or self.openedTradeLink == job.view) and TradeSkillFrame and TradeSkillFrame:IsShown() then
            if HideUIPanel then HideUIPanel(TradeSkillFrame) else TradeSkillFrame:Hide() end
        end
        self.tradeOpen, self.openedTradeLink = false, nil
    end
    self.captureAt = GetTime() + 2
end

function GC:ProfessionWindowOpen()
    if TradeSkillFrame then
        if TradeSkillFrame:IsShown() then return true end
        -- Linked API data may remain cached after the real window was closed.
        -- A stale event or cached link must not keep the queue blocked.
        self.tradeOpen = false
    end
    return self.tradeOpen and true or false
end

function GC:CaptureWaitReason()
    local reason = Busy()
    if reason or self.importJob then return reason end
    return (self:ProfessionWindowOpen() and "Waiting for WoW's crafting window to close. GuildCraft can stay open.") or nil
end

function GC:CaptureQueueCounts()
    local pending, retry, nextRetry = 0, 0, nil
    for id, entry in pairs(self.store and self.store.inbox or {}) do
        local parsed = self:ParseTradeLink(entry.raw)
        if entry.state ~= "scanned" and entry.state ~= "invalid" and self:LinkedProfession(parsed)
            and (not self.rosterComplete or not entry.owner or self.roster[entry.owner]) then
            pending = pending + 1
            local at = self.captureRetryAt and self.captureRetryAt[id]
            if at and at > GetTime() then
                retry = retry + 1
                nextRetry = math.min(nextRetry or at, at)
            end
        end
    end
    return pending, retry, nextRetry
end

local function Queued(entry)
    if not entry or entry.state == "scanned" or entry.state == "invalid"
        or (GC.rosterComplete and entry.owner and not GC.roster[entry.owner]) then return end
    return GC:LinkedProfession(GC:ParseTradeLink(entry.raw))
end

-- Session-only progress: never changes saved observations or the sync protocol.
function GC:UpdateCaptureProgressQueue()
    local p = self.captureProgress
    if not p or not p.running or p.context ~= self.contextKey then return end
    p.queueDirty = nil
    local added
    for id, entry in pairs(self.store and self.store.inbox or {}) do
        local key, name = Queued(entry)
        if key and not p.items[id] then
            p.items[id] = { id = id, owner = entry.owner, postedBy = entry.postedBy,
                name = name, observedAt = entry.observedAt, state = "queued", stage = 1 }
            p.order[#p.order + 1] = p.items[id]
            added = true
        end
    end
    if added then
        table.sort(p.order, function(a, b)
            if a.observedAt ~= b.observedAt then return a.observedAt < b.observedAt end
            return a.id < b.id
        end)
    end
    for _, item in ipairs(p.order) do
        local entry = self.store.inbox[item.id]
        if entry then item.owner = entry.owner or item.owner end
        if item.state == "queued" and not Queued(entry) then
            item.state = entry and entry.state == "scanned" and "done" or "skipped"
            if item.state == "done" then item.stage = 5
            else item.reason = "No longer an eligible guild profession link." end
        end
    end
end

function GC:StartCaptureProgress()
    if not self.captureProgress or not self.captureProgress.running
        or (not self.manualCapture and not self.importJob and self.db.autoLinks ~= true) then
        self.captureProgress = { context = self.contextKey, running = true,
            startedAt = GetTime(), items = {}, order = {} }
        if self.window and self.window.importPanel then self.window.importPanel.offset = 0 end
    end
    self:UpdateCaptureProgressQueue()
end

function GC:CaptureProgressCounts()
    local total, done, failed, skipped = 0, 0, 0, 0
    for _, item in ipairs(self.captureProgress and self.captureProgress.order or {}) do
        total = total + 1
        if item.state == "done" then done = done + 1
        elseif item.state == "failed" then failed = failed + 1
        elseif item.state == "skipped" then skipped = skipped + 1 end
    end
    return total, done + failed + skipped, done, failed, skipped
end

function GC:PrintCaptureStatus()
    local pending, retry = self:CaptureQueueCounts()
    local reason = not self.manualCapture and self.db.autoLinks ~= true and "Automatic opening is off. Saved recipes still sync; use /gc import to read saved links."
        or self:CaptureWaitReason() or (self.importJob and "Reading a profession link.") or "Ready to read links."
    local own = 0
    for key, prof in pairs(self.character.professions) do
        if self:ProfessionOrder(key) then own = own + self:Count(prof.recipes) end
    end
    self:Print(self.player .. " / " .. (self.guildName or "No guild") .. ": " .. own .. " own recipes, " .. self:Count(self.records) .. " saved observations in this guild.")
    self:Print(self.version .. ": " .. pending .. " unread links (" .. retry .. " waiting for automatic retry). " .. reason)
end

function GC:ImportNextLink(manual)
    if not self.guildName or not self.store then return end
    if manual then
        self:StartCaptureProgress()
        self.manualCapture = self.manualCapture or {}
        if self.importJob then self:Print("Already reading a link. The remaining saved links are queued."); return end
    end
    if self.importJob then return end
    if not self.manualCapture and self.db.autoLinks ~= true then return end
    self:UpdateCaptureProgressQueue()
    self.captureAttempts = self.captureAttempts or {}
    local chosen, chosenID
    for id, entry in pairs(self.store.inbox) do
        local parsed = self:ParseTradeLink(entry.raw)
        local allowed = self:LinkedProfession(parsed)
        local attempts = self.captureAttempts[id] or 0
        local retryAt = self.captureRetryAt and self.captureRetryAt[id] or 0
        local eligible = self.manualCapture and not self.manualCapture[id] or (not self.manualCapture and GetTime() >= retryAt)
        if allowed and entry.state ~= "scanned" and entry.state ~= "invalid" and eligible
            and (not self.rosterComplete or not entry.owner or self.roster[entry.owner])
            and (not chosen or attempts < (self.captureAttempts[chosenID] or 0)
                or (attempts == (self.captureAttempts[chosenID] or 0) and entry.observedAt < chosen.observedAt)) then
            chosen, chosenID = entry, id
        end
    end
    if not chosen then
        self.manualCapture = nil
        local p = self.captureProgress
        if p then p.next = nil end
        local total, processed = self:CaptureProgressCounts()
        if p and p.running and processed == total then
            p.running, p.finishedAt = false, GetTime()
        end
        if manual then self:Print("No eligible unscanned guild profession links.") end
        return
    end
    if self.captureProgress then self.captureProgress.next = chosenID end
    local reason = self:CaptureWaitReason()
    if reason then
        if manual then self:Print("Links queued. " .. reason) end
        return
    end
    if self.manualCapture then self.manualCapture[chosenID] = true end
    self:StartCaptureProgress()
    local progress = self.captureProgress
    local item = progress.items[chosenID]
    progress.current = chosenID
    progress.next = nil
    item.state, item.stage, item.reason, item.read, item.rows = "reading", 1, nil, nil, nil
    self.captureAttempts[chosenID] = (self.captureAttempts[chosenID] or 0) + 1
    local ok, filters = pcall(ReadFilters)
    self.importJob = { entry = chosen, id = chosenID, context = self.contextKey, deadline = GetTime() + 15,
        next = GetTime() + 0.6, filters = ok and filters or {}, progress = item }
    local parsed = self:ParseTradeLink(chosen.raw)
    if not parsed then chosen.state = "invalid"; self:CancelCapture(); return end
    local name = GetSpellInfo(parsed.spell) or "Profession"
    local link = "|cffffd000|H" .. chosen.raw .. "|h[" .. name .. "]|h|r"
    self:TrackOpenedLink(chosen.raw)
    self:WatchCaptureTooltip(self.importJob)
    local opened = SetItemRef and pcall(SetItemRef, chosen.raw, link, "LeftButton")
    self.importJob.view = self.openedTradeLink
    self:ClearCaptureTooltip(self.importJob)
    if not opened then
        chosen.state = "failed"; self.importJob.failure = "WoW could not open this profession link."
        self:CancelCapture()
    end
    self:Changed()
end

function GC:CaptureTick(now)
    if not self.guildName then return end
    if self.captureProgress and self.captureProgress.queueDirty then self:UpdateCaptureProgressQueue() end
    local job = self.importJob
    if not job then
        if (self.db.autoLinks == true or self.manualCapture) and now >= (self.captureAt or 0) then
            self.captureAt = now + 2
            self:ImportNextLink()
        end
        return
    end
    if job.context ~= self.contextKey then self:CancelCapture(); return end
    self:ClearCaptureTooltip(job)
    if Busy() then job.pausedAt = job.pausedAt or now; return end
    local activity = self:CaptureActivityReason()
    if activity then job.failure = activity .. " This link remains unread."; self:CancelCapture(); return end
    if job.pausedAt then job.deadline = job.deadline + now - job.pausedAt; job.pausedAt = nil end
    if now < job.next then return end
    job.next = now + 0.6
    if now > job.deadline then
        job.entry.state = "failed"; job.failure = "WoW did not provide complete profession data in time."
        self:CancelCapture(); return
    end
    local linked, owner = IsTradeSkillLinked()
    if self.openedTradeLink ~= job.view then self:CancelCapture(); return end
    if self.tradeOpen and not linked then
        self:CancelCapture()
        self.scanAt = now + 0.5
        return
    end
    if not self:CaptureOwnsView(job) then
        local expected = job.entry.owner or job.view.owner
        if linked and owner and owner ~= "" and expected and self:ShortName(owner) ~= expected then self:CancelCapture() end
        return
    end
    local context = self:GetLinkedContext(owner)
    if not context then return end -- Owner/roster data can arrive after the trade-skill rows.
    job.progress.owner = context.owner
    if not job.prepared then
        job.progress.stage = 2
        job.full, job.prepared = ClearFilters(), true
        job.progress.stage = 3
        self.tradeOpen = true
        return
    end
    -- Header expansion is asynchronous on some clients.
    for i = 1, GetNumTradeSkills() do
        local _, kind, _, expanded = GetTradeSkillInfo(i)
        if (kind == "header" or kind == "subheader") and not expanded then job.full = false end
    end
    job.progress.partial = not job.full
    job.scanning = true
    local ok, complete = pcall(self.Scan, self)
    job.scanning = false
    if ok and complete then
        job.entry.state = "scanned"
        self:CancelCapture()
        self:Changed()
    elseif not ok then
        job.entry.state = "failed"
        job.failure = "The profession could not be read. This link remains unread."
        self:CancelCapture()
    end
end
