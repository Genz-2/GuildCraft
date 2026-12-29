local GC = GuildCraft
local PROF_ROWS, RECIPE_ROWS = 8, 7
local ACHIEVEMENT = "Interface\\AchievementFrame\\"
local C = { bg = {1, 1, 1, 1}, panel = {0.08, 0.07, 0.06, 0.96},
    edge = {0.65, 0.59, 0.48, 1}, accent = {1, 0.82, 0}, muted = {0.68, 0.65, 0.58} }
local backdrop = { bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true, tileSize = 16, edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } }

local function Box(frame, color)
    frame:SetBackdrop(backdrop)
    frame:SetBackdropColor(unpack(color or C.panel))
    frame:SetBackdropBorderColor(unpack(C.edge))
end
local function Label(parent, text, size, x, y, width, color)
    local label = parent:CreateFontString(nil, "OVERLAY")
    label:SetFont("Fonts\\FRIZQT__.TTF", size)
    label:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    label:SetJustifyH("LEFT")
    if width then label:SetWidth(width) end
    label:SetTextColor(unpack(color or {0.9, 0.93, 0.96}))
    label:SetText(text)
    return label
end
local function SingleLine(label, height)
    label:SetHeight(height)
    label:SetWordWrap(false)
    label:SetNonSpaceWrap(false)
    return label
end
local function Button(parent, text, width, height, click)
    local template
    if text ~= "" then template = "UIPanelButtonTemplate" end
    local b = CreateFrame("Button", nil, parent, template)
    b:SetSize(width, height)
    Box(b)
    b.text = SingleLine(Label(b, text, 11, 6, -8, width - 12, C.accent), height - 6)
    b.text:ClearAllPoints()
    b.text:SetPoint("CENTER", 0, 0)
    b.text:SetJustifyH("CENTER")
    b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
    b:GetHighlightTexture():SetAlpha(0.22)
    b:SetScript("OnClick", click)
    return b
end
local function Hint(frame, title, text)
    frame:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:ClearLines()
        GameTooltip:AddLine(title, 1, 0.82, 0)
        GameTooltip:AddLine(type(text) == "function" and text() or text, 0.9, 0.9, 0.9, true)
        GameTooltip:Show()
    end)
    frame:SetScript("OnLeave", function() GameTooltip:Hide() end)
end
local function Panel(parent, x, y, width, height)
    local panel = CreateFrame("Frame", nil, parent)
    panel:SetPoint("TOPLEFT", x, y)
    panel:SetSize(width, height)
    Box(panel)
    return panel
end
local function Progress(parent, x, y, width, height)
    local bar = CreateFrame("Frame", nil, parent)
    bar:SetPoint("TOPLEFT", x, y); bar:SetSize(width, height)
    bar.background = bar:CreateTexture(nil, "BACKGROUND")
    bar.background:SetTexture(0.18, 0.16, 0.1, 1)
    bar.background:SetPoint("TOPLEFT", 0, 0); bar.background:SetSize(width, height)
    bar.fill = bar:CreateTexture(nil, "ARTWORK")
    bar.fill:SetTexture(1, 0.82, 0, 1); bar.fill:SetHeight(height)
    return bar
end
local function UpdateProgress(bar, value)
    local width = bar:GetWidth()
    bar.fill:ClearAllPoints()
    if value then
        bar.fill:SetPoint("TOPLEFT", 0, 0)
        bar.fill:SetWidth(math.max(1, width * math.max(0, math.min(1, value))))
    else
        bar.fill:SetPoint("TOPLEFT", (width * 0.8) * (GetTime() % 1), 0)
        bar.fill:SetWidth(width * 0.2)
    end
end
local function Icon(parent, size, x, y)
    local icon = parent:CreateTexture(nil, "ARTWORK")
    icon:SetSize(size, size)
    icon:SetPoint("TOPLEFT", x, y)
    icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    return icon
end

local function FramedIcon(parent, size, x, y)
    local icon = Icon(parent, size, x, y)
    local border = parent:CreateTexture(nil, "ARTWORK")
    border:SetTexture(ACHIEVEMENT .. "UI-Achievement-IconFrame")
    border:SetTexCoord(0, 0.5625, 0, 0.5625)
    border:SetSize(size * 1.4, size * 1.4)
    border:SetPoint("TOPLEFT", x - size * 0.2, y + size * 0.2)
    return icon, border
end

local function Selection(frame, texture, cropped)
    local glow = frame:CreateTexture(nil, "ARTWORK")
    glow:SetTexture(texture)
    glow:SetPoint("TOPLEFT", 3, -3)
    glow:SetPoint("BOTTOMRIGHT", -3, 3)
    if cropped then glow:SetTexCoord(0, 0.6640625, 0, 1) end
    glow:SetAlpha(0.45)
    glow:Hide()
    frame.selection = glow
end

local function CategorySurface(frame)
    Box(frame, {0.07, 0.065, 0.055, 1})
    Selection(frame, "Interface\\QuestFrame\\UI-QuestTitleHighlight")
    frame.selection:SetAlpha(0.22)
end

local function AchievementSurface(frame)
    Box(frame, {0.075, 0.07, 0.06, 1})
    Selection(frame, "Interface\\QuestFrame\\UI-QuestTitleHighlight")
    frame.selection:SetAlpha(0.20)
    frame:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
    frame:GetHighlightTexture():SetAlpha(0.12)
end

local function SelectRow(frame, selected)
    frame:SetBackdropBorderColor(unpack(selected and C.accent or C.edge))
    if selected then frame.selection:Show() else frame.selection:Hide() end
end

function GC:SelectProfession(key)
    self.showSummary, self.selectedProf, self.selectedRecipe, self.recipeOffset = false, key, nil, 0
    if self.window.recipeOptions then self.window.recipeOptions:Hide() end
    self.window.detailScroll:SetVerticalScroll(0)
    self:RefreshUI()
end

local HELP_PAGES = {
    { title = "Getting started", sections = {
        {"Your guild's crafting directory", "Browse professions, recipes, items, materials and the guild members who know each recipe. The collection grows from your scans, guild profession links and other GuildCraft users."},
        {"1. Open GuildCraft", "Left-click the book beside the minimap, or type /gc. If you use a minimap button drawer, look for the book there. Right-click the book or click ? to open this guide. Drag the book around the minimap to reposition it."},
        {"2. Record your professions", "Open each profession in the normal game window. Clear its filters and expand categories to include all recipes. GuildCraft records visible recipes automatically. Reopen your profession after learning a recipe. No scan button is needed."},
        {"3. Browse the guild", "Choose a profession on Summary or in the left menu, then select a recipe. The right panel shows its item, materials and recorded crafters. Collections are exchanged automatically with online GuildCraft users, at login, after new data and during periodic checks."},
    }},
    { title = "Browsing", sections = {
        {"Find a recipe or crafter", "Choose All recipes to search across professions, or select a profession to narrow the search. Search by recipe, category, profession or crafter. Hide offline and Show my recipes filter recorded guild recipes. The sliders icon offers categories and sorting; Categories + Skill + Desc is the default. Unknown skill requirements appear last."},
        {"Known / Missing", "Use the tabs above Summary. Known shows recorded guild recipes. Missing compares saved scans with TMPZ-LootCodex by Thempz and its Data addon. Choose Guild or Me above the content. Me requires your own catalogue and profession scan. Offline guild knowledge counts, including locally hidden members. A yellow progress bar shows loading, comparison and guild sync. Ready comparisons are reused for faster browsing; new saved data refreshes them."},
        {"Recipe sources", "Select a recipe in Known or Missing. RECIPE SOURCES shows where its teaching item is obtained, using TMPZ-LootCodex by Thempz. Drops, vendors, quests, zones and chances appear when recorded. Alternative recipe items are listed separately. Only the selected recipe is queried and cached; this adds no guild-sync packets. Unknown sources are labelled as unrecorded. Materials and guild crafters remain below the sources."},
        {"Shared missing lists", "Open Missing with TMPZ-LootCodex by Thempz installed to generate and automatically share the guild missing list. Other GuildCraft 0.8.0+ users can receive and relay it without LootCodex. Shared lists show their original collector and date; hover the source for details. Recipients remove recipes already recorded in their own guild collection. Shared lists contain IDs, not materials or a full catalogue. Missing means not recorded, so unscanned recipes may already be known."},
        {"Items and materials", "Hover an item or reagent for its tooltip; click to inspect it. Shift-click inserts a link into an open chat edit box. View recipe opens the recipe link. Material counts compare requirements with YOUR bags."},
        {"Who can make it?", "The crafter list shows recorded recipe knowledge. Click a crafter to prepare a whisper, which you send yourself. Hover for the source and observation date. Online status comes from the guild roster; Cached means current status is unavailable."},
        {"Read the dates", "Self scan means the crafter scanned their own profession; Link means it was read from a profession link; Cache means older imported data. Recipe knowledge does not verify materials, cooldowns or availability. Known marks recipes recorded for your character."},
        {"Versions and updates", "Your version is at the bottom right. Hover for release information; click to select the download link and press Ctrl+C. A newer live release learned from another guild collector adds Update available in yellow and one chat reminder per version per login. GuildCraft does not check GitHub directly from inside WoW. /gc update opens the download link."},
    }},
    { title = "Sharing & links", sections = {
        {"Guildies do not all need the addon", "A guildie can link their profession in guild chat. GuildCraft saves links it sees while you are online. Ordinary item links do not prove that the sender knows a recipe. Messages missed by every collector cannot be recovered."},
        {"Sharing without opening windows", "Saved recipes and guild missing lists synchronize automatically. GuildCraft does not open profession links by default, including after this update. Open your own profession or click a guild profession link to record visible recipes. Guild-chat links are still saved, but saving a link alone does not read all its recipes. Other collectors can share recipes they have already recorded."},
        {"Import queue and progress", "Import (N) at the top reads saved profession links once. Hover for instructions. The progress overview lists every character and profession, with scrolling, processed/remaining counts and results. Its four steps are Open link, Prepare, Read recipes and Save. Recipe percentages count visible rows whose materials are ready; waiting for the server has an animated indicator rather than an invented percentage. Unsuccessful links remain unread. Close the overview to keep reading in the background; click Import to reopen it. The button does not enable permanent automatic opening."},
        {"Optional link opening", "/gc autolinks on explicitly enables background opening of saved links. It waits during movement and other game interactions, then opens and closes its own imported profession window. Failed links retry after 30 seconds, 2 minutes, 10 minutes, then every 30 minutes. /gc autolinks off disables opening while keeping synchronization enabled. /gc import requests one pass through unread links and will open profession windows. These options are not required for sharing."},
        {"Collectors can meet later", "Players can collect different links while the other is offline. When both collectors are online together, GuildCraft automatically exchanges saved observations, including data received from others. A periodic check every 5-6 minutes recovers missed updates; active transfers finish first. The original crafters can be offline. The footer shows transfer progress."},
    }},
    { title = "Commands & export", sections = {
        {"Window and guide", "/gc or /guildcraft - open or close the directory.\n/gc help or /gc ? - open this guide.\nYou can also use the minimap book and ? button. Drag either window to move it; Escape closes it."},
        {"Scanning and sharing", "/gc scan - record visible recipes in the open profession.\n/gc sync - exchange saved observations without opening windows.\n/gc import - explicitly open and read unread saved links once.\n/gc status - show sharing and unread-link status.\n/gc autolinks on - opt into automatic profession windows.\n/gc autolinks off - disable automatic opening (default); keep syncing."},
        {"Profession specializations", "Characters and crafter details show labels such as Leatherworking (Tribal). Own spellbook specializations are detected automatically; learning or unlearning refreshes them. Search supports these labels. GuildCraft 0.11.0+ reports and relays this small metadata separately. Old versions still share recipes, but cannot report specializations. Profession links alone are not used to guess a specialization."},
        {"Characters and verification", "/gc characters - open the saved character table. Click Character, Status, Professions, Version or Roster check to sort; click again to reverse. Scroll with the mouse wheel, scrollbar or arrow buttons. Pins first groups bookmarks at the top; sorting and this choice are saved. Hover any row for full professions, verification and version-report dates. Pin, confirmed Hide locally, Restore and Verify guild remain available. Missing characters require two full checks before becoming inactive; recipes remain saved."},
        {"Local export for a future bridge", "/gc export - enable/update the local JSON export.\n/gc exportoff - disable it.\nAfter enabling, /reload or normal logout writes GuildCraftExportJSON into your account's SavedVariables/GuildCraft.lua file. A separate local bridge can read it. GuildCraft does not send anything to Discord; WoW addons cannot make arbitrary HTTP requests."},
        {"Clear your own recorded recipes", "/gc resetmine - clear this character's saved recipes and share removal records with other collectors. Reopen each current profession afterwards to record it again. Use this deliberately; it changes the shared directory."},
    }},
}

function GC:SelectHelpPage(index)
    local w, page = self.helpWindow, HELP_PAGES[index]
    if not w or not page then return end
    w.page = index
    for i, tab in ipairs(w.tabs) do
        tab.text:SetTextColor(unpack(i == index and C.accent or C.muted))
        tab:SetBackdropBorderColor(unpack(i == index and C.accent or C.edge))
    end
    for _, section in ipairs(w.sections) do section.heading:Hide(); section.body:Hide() end
    local y = 8
    for i, content in ipairs(page.sections) do
        local section = w.sections[i]
        if not section then
            section = { heading = Label(w.child, "", 14, 8, 0, 620, C.accent),
                body = Label(w.child, "", 12, 8, 0, 620) }
            w.sections[i] = section
        end
        section.heading:SetText(content[1])
        section.heading:SetPoint("TOPLEFT", 8, -y)
        y = y + section.heading:GetStringHeight() + 9
        section.body:SetText(content[2])
        section.body:SetPoint("TOPLEFT", 8, -y)
        y = y + section.body:GetStringHeight() + 24
        section.heading:Show(); section.body:Show()
    end
    w.child:SetHeight(math.max(342, y))
    w.scroll:SetVerticalScroll(0)
end

function GC:BuildHelp()
    local w = CreateFrame("Frame", "GuildCraftHelpWindow", UIParent)
    self.helpWindow = w
    w:SetSize(720, 520)
    w:SetScale(math.min(1, (UIParent:GetWidth() - 30) / 720, (UIParent:GetHeight() - 30) / 520))
    w:SetPoint("CENTER")
    w:SetFrameStrata("FULLSCREEN_DIALOG")
    w:SetClampedToScreen(true)
    w:EnableMouse(true)
    w:SetMovable(true)
    w:RegisterForDrag("LeftButton")
    w:SetScript("OnDragStart", function(self) self:StartMoving() end)
    w:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    w:SetScript("OnHide", function() GameTooltip:Hide() end)
    w:SetBackdrop({ bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border", tile = true, tileSize = 32, edgeSize = 32,
        insets = { left = 11, right = 12, top = 12, bottom = 11 } })
    UISpecialFrames[#UISpecialFrames + 1] = "GuildCraftHelpWindow"
    Label(w, "GuildCraft Guide", 20, 25, -25, 640, C.accent)
    Label(w, "Professions, shared recipes and guild crafters", 11, 25, -53, 640, C.muted)
    local close = CreateFrame("Button", nil, w, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -7, -7)
    close:SetScript("OnClick", function() w:Hide() end)
    w.tabs, w.sections = {}, {}
    for i, page in ipairs(HELP_PAGES) do
        local index = i
        local tab = Button(w, page.title, 162, 28, function() GC:SelectHelpPage(index) end)
        tab:SetPoint("TOPLEFT", 25 + (i - 1) * 169, -80)
        w.tabs[i] = tab
    end
    local panel = Panel(w, 22, -117, 676, 347)
    w.scroll = CreateFrame("ScrollFrame", "GuildCraftHelpScroll", panel, "UIPanelScrollFrameTemplate")
    w.scroll:SetPoint("TOPLEFT", 5, -4)
    w.scroll:SetPoint("BOTTOMRIGHT", -27, 4)
    w.child = CreateFrame("Frame", nil, w.scroll)
    w.child:SetSize(640, 342)
    w.scroll:SetScrollChild(w.child)
    Label(w, "Scroll for more. All /gc commands also accept /guildcraft.", 10, 25, -483, 530, C.muted)
    local done = Button(w, "Close", 90, 26, function() w:Hide() end)
    done:SetPoint("BOTTOMRIGHT", -25, 23)
    self:SelectHelpPage(1)
end

function GC:ShowHelp()
    if not self.helpWindow then self:BuildHelp() end
    self.helpWindow:Show()
end

function GC:ToggleHelp()
    if self.helpWindow and self.helpWindow:IsShown() then self.helpWindow:Hide() else self:ShowHelp() end
end

function GC:ItemLink(id, name)
    if not id or id <= 0 then return nil end
    local _, link = GetItemInfo(id)
    return link or ("|cffffffff|Hitem:" .. id .. ":0:0:0:0:0:0:0|h[" .. (name or "Item") .. "]|h|r")
end
function GC:RecipeLink(r)
    if not r.spellID or r.spellID <= 0 then return nil end
    return "|cffffd000|Henchant:" .. r.spellID .. "|h[" .. r.name .. "]|h|r"
end
local function ShowLink(frame, link, name)
    GameTooltip:SetOwner(frame, "ANCHOR_RIGHT")
    if link then
        local ok = pcall(GameTooltip.SetHyperlink, GameTooltip, link)
        if not ok then GameTooltip:ClearLines(); GameTooltip:AddLine(name or "Recipe") end
    else GameTooltip:AddLine(name or "Recipe") end
    GameTooltip:Show()
end
local function ClickLink(link)
    if not link then return end
    if IsShiftKeyDown() then
        if ChatEdit_InsertLink then ChatEdit_InsertLink(link) end
    elseif IsControlKeyDown() and DressUpItemLink then DressUpItemLink(link)
    elseif SetItemRef then SetItemRef(link:match("|H(.-)|h") or link, link, "LeftButton") end
end

function GC:BuildRecipeOptions()
    local w = self.window
    local popup = CreateFrame("Frame", "GuildCraftRecipeOptions", w.recipePanel)
    w.recipeOptions = popup
    popup:SetSize(190, 110)
    popup:SetPoint("TOPRIGHT", w.optionsButton, "BOTTOMRIGHT", 0, -4)
    popup:SetFrameLevel(w.recipePanel:GetFrameLevel() + 20)
    popup:SetClampedToScreen(true); popup:EnableMouse(true)
    Box(popup, {0.06, 0.055, 0.045, 1})
    local function Choice(text, x, y, width, click)
        local row = CreateFrame("Button", nil, popup)
        row:SetSize(width, 24); row:SetPoint("TOPLEFT", x, y)
        row.check = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
        row.check:SetSize(22, 22); row.check:SetPoint("LEFT", 0, 0); row.check:EnableMouse(false)
        row.label = SingleLine(Label(row, text, 11, 26, -6, width - 26, C.accent), 14)
        row:SetScript("OnClick", click)
        return row
    end
    popup.categories = Choice("Categories", 12, -10, 145, function()
        GC.db.groupRecipes = GC.db.groupRecipes == false
        GC.recipeOffset = 0; GC:RefreshUI()
    end)
    popup.name = Choice("A-Z", 12, -42, 78, function() GC:SetRecipeSort("name") end)
    popup.skill = Choice("Skill", 100, -42, 78, function() GC:SetRecipeSort("skill") end)
    popup.asc = Choice("Asc", 12, -72, 78, function() GC:SetRecipeSort(nil, "asc") end)
    popup.desc = Choice("Desc", 100, -72, 78, function() GC:SetRecipeSort(nil, "desc") end)
    local divider = popup:CreateTexture(nil, "ARTWORK")
    divider:SetTexture(0.65, 0.59, 0.48, 0.4); divider:SetSize(166, 1); divider:SetPoint("TOPLEFT", 12, -38)
    local close = CreateFrame("Button", nil, popup, "UIPanelCloseButton")
    close:SetSize(20, 20); close:SetPoint("TOPRIGHT", -3, -3)
    close:SetScript("OnClick", function() popup:Hide() end)
    popup:SetScript("OnUpdate", function(self)
        if (IsMouseButtonDown("LeftButton") or IsMouseButtonDown("RightButton"))
            and not MouseIsOver(self) and not MouseIsOver(w.optionsButton) then self:Hide() end
    end)
    w.recipePanel:SetScript("OnHide", function() popup:Hide() end)
    UISpecialFrames[#UISpecialFrames + 1] = "GuildCraftRecipeOptions"
    popup:Hide()
    self:RefreshRecipeOptions()
end

function GC:RefreshRecipeOptions()
    local popup = self.window and self.window.recipeOptions
    if not popup then return end
    local field, direction = self:RecipeSortSettings()
    popup.categories.check:SetChecked(self.db.groupRecipes ~= false)
    popup.name.check:SetChecked(field == "name"); popup.skill.check:SetChecked(field == "skill")
    popup.asc.check:SetChecked(direction == "asc"); popup.desc.check:SetChecked(direction == "desc")
end

function GC:BuildUI()
    local window = CreateFrame("Frame", "GuildCraftWindow", UIParent)
    self.window = window
    if self.showSummary == nil then self.showSummary = true end
    window:SetSize(1080, 680)
    window:SetScale(math.min(1, (UIParent:GetWidth() - 30) / 1080, (UIParent:GetHeight() - 30) / 680))
    window:SetPoint("CENTER")
    window:SetFrameStrata("DIALOG")
    window:SetClampedToScreen(true)
    window:EnableMouse(true)
    window:SetMovable(true)
    window:RegisterForDrag("LeftButton")
    window:SetScript("OnDragStart", function(self) self:StartMoving() end)
    window:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    window:SetScript("OnShow", function() GC:RefreshUI(); if GuildRoster then GuildRoster() end end)
    window:SetScript("OnHide", function()
        GC.hoverRecipeRow = nil; GameTooltip:Hide()
        if window.recipeOptions then window.recipeOptions:Hide() end
    end)
    window:SetBackdrop({ bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border", tile = true, tileSize = 32, edgeSize = 32,
        insets = { left = 11, right = 12, top = 12, bottom = 11 } })
    local title = window:CreateTexture(nil, "ARTWORK")
    title:SetTexture("Interface\\DialogFrame\\UI-DialogBox-Header")
    title:SetSize(256, 64)
    title:SetPoint("TOP", 0, 12)
    local titleText = Label(window, "GuildCraft", 14, 0, 0, 200, C.accent)
    titleText:ClearAllPoints()
    titleText:SetPoint("TOP", 0, -4)
    titleText:SetJustifyH("CENTER")
    UISpecialFrames[#UISpecialFrames + 1] = "GuildCraftWindow"
    Label(window, "Guild Professions", 20, 23, -25, 320, C.accent)
    window.subtitle = SingleLine(Label(window, "Your guild's crafting directory", 11, 23, -49, 320, C.muted), 14)
    local close = CreateFrame("Button", nil, window, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -7, -7)
    close:SetScript("OnClick", function() window:Hide() end)
    local toolbarX = 620
    window.toolbar = {}
    local function ToolbarButton(text, width, click)
        local button = Button(window, text, width, 26, click)
        button:SetPoint("TOPLEFT", toolbarX, -28)
        toolbarX = toolbarX + width + 6
        window.toolbar[#window.toolbar + 1] = button
        return button
    end
    Label(window, "CATEGORIES", 10, 21, -76, 178, C.muted)
    window.search = CreateFrame("EditBox", nil, window)
    window.search:SetPoint("TOPLEFT", 210, -65)
    window.search:SetSize(346, 25)
    window.search:SetFontObject(GameFontHighlightSmall)
    window.search:SetTextInsets(9, 9, 2, 2)
    window.search:SetAutoFocus(false)
    window.search:SetMaxLetters(100)
    Box(window.search)
    window.searchHint = Label(window.search, "Search recipes, categories or crafters...", 10, 9, -7, 328, C.muted)
    window.search:SetScript("OnTextChanged", function(self)
        GC.query, GC.recipeOffset = self:GetText(), 0
        if self:GetText() == "" then window.searchHint:Show() else window.searchHint:Hide() end
        GC:RefreshUI()
    end)
    window.search:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    window.search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    window.importButton = ToolbarButton("Import (0)", 114, function() GC:OpenImportProgress() end)
    Hint(window.importButton, "Import saved professions", function()
        local pending = GC:CaptureQueueCounts()
        return pending .. " unread profession links. Click to read the queue once, or view the current import. "
            .. "Shows each character, profession, step and result. Opens profession windows one at a time; waits during combat, movement and other activities. "
            .. "Close your own profession window first. Permanent automatic opening stays unchanged. Saved recipes still sync."
    end)
    local online = ToolbarButton("Hide offline", 130, function()
        if GC.recipeView and GC.recipeView ~= "known" then return end
        GC.onlineOnly = not GC.onlineOnly; GC.recipeOffset = 0; GC:RefreshUI()
    end)
    window.online = online
    Hint(online, "Filter by online crafters", "Show recorded recipes with an online guild crafter. This filter does not change Summary totals and is unavailable in missing-recipe views.")
    local mine = ToolbarButton("Show my recipes", 130, function()
        if GC.recipeView and GC.recipeView ~= "known" then return end
        GC.mineOnly = not GC.mineOnly; GC.recipeOffset = 0; GC:RefreshUI()
    end)
    window.mine = mine
    Hint(mine, "Filter by your recipes", "Show recipes recorded for this character in the selected profession. This filter does not change the Summary totals.")
    window.helpButton = ToolbarButton("?", 26, function() GC:ToggleHelp() end)
    window.helpButton.text:SetFont("Fonts\\FRIZQT__.TTF", 16)
    Hint(window.helpButton, "GuildCraft guide", "Getting started, browsing, sharing, settings and all slash commands.")
    window.profPanel = Panel(window, 18, -98, 180, 533)
    window.recipePanel = Panel(window, 210, -98, 346, 533)
    window.detailPanel = Panel(window, 568, -98, 494, 533)
    window.profRows, window.recipeRows = {}, {}
    window.knownTab = Button(window.profPanel, "", 81, 25, function() GC:SetRecipeView("known") end)
    window.knownTab:SetPoint("TOPLEFT", 6, -8); window.knownTab.text:SetText("Known")
    CategorySurface(window.knownTab)
    window.missingTab = Button(window.profPanel, "", 81, 25, function() GC:SetRecipeView(GC.missingTarget or "missingGuild") end)
    window.missingTab:SetPoint("TOPLEFT", 93, -8); window.missingTab.text:SetText("Missing")
    CategorySurface(window.missingTab)
    Hint(window.knownTab, "Known recipes", "Browse recipes recorded for verified guild members.")
    Hint(window.missingTab, "Missing recipes", "Compare saved scans with TMPZ-LootCodex by Thempz. Choose Guild or Me above the list. Unscanned recipes may already be known.")
    window.missingGuild = Button(window, "", 76, 25, function() GC:SetRecipeView("missingGuild") end)
    window.missingGuild:SetPoint("TOPLEFT", 568, -65); window.missingGuild.text:SetText("Guild")
    CategorySurface(window.missingGuild)
    window.missingMe = Button(window, "", 76, 25, function() GC:SetRecipeView("missingMe") end)
    window.missingMe:SetPoint("TOPLEFT", 650, -65); window.missingMe.text:SetText("Me")
    CategorySurface(window.missingMe)
    Hint(window.missingGuild, "Missing for guild", "Not recorded for verified guild members. Offline members and locally hidden members still count as knowing a recipe.")
    Hint(window.missingMe, "Missing for me", "Not recorded for this character. Open your own profession first so GuildCraft can save a scan.")
    window.catalogueSource = SingleLine(Label(window, "", 9, 738, -73, 320, C.muted), 13)
    window.catalogueSourceHint = CreateFrame("Frame", nil, window)
    window.catalogueSourceHint:SetSize(320, 22); window.catalogueSourceHint:SetPoint("TOPLEFT", 738, -65)
    window.catalogueSourceHint:EnableMouse(true)
    Hint(window.catalogueSourceHint, "Missing-list source", function() return window.catalogueSourceText or "" end)
    window.summaryButton = Button(window.profPanel, "", 168, 35, function()
        GC.showSummary = true; GC:RefreshUI()
    end)
    window.summaryButton:SetPoint("TOPLEFT", 6, -40)
    window.summaryButton.text:Hide()
    CategorySurface(window.summaryButton)
    local summaryIcon = Icon(window.summaryButton, 24, 8, -5)
    summaryIcon:SetTexture("Interface\\Icons\\INV_Misc_Book_09")
    SingleLine(Label(window.summaryButton, "Summary", 12, 40, -4, 119, C.accent), 15)
    SingleLine(Label(window.summaryButton, "Guild professions", 9, 40, -20, 119, C.muted), 11)
    window.allButton = Button(window.profPanel, "", 168, 28, function() GC:SelectProfession("all") end)
    window.allButton:SetPoint("TOPLEFT", 6, -80)
    window.allButton.text:SetText("All recipes")
    CategorySurface(window.allButton)
    Hint(window.allButton, "All recipes", "Browse and search across all eight supported professions in the selected Known or Missing tab.")
    Label(window.profPanel, "PROFESSIONS", 10, 13, -118, 154, C.muted)
    window.profPanel:EnableMouseWheel(true)
    window.profPanel:SetScript("OnMouseWheel", function(_, delta)
        GC.profOffset = math.max(0, math.min(math.max(0, #(GC.profList or {}) - PROF_ROWS), (GC.profOffset or 0) - delta))
        GC:RefreshUI()
    end)
    for i = 1, PROF_ROWS do
        local row = Button(window.profPanel, "", 168, 35, function(self)
            if not self.profKey then return end
            GC:SelectProfession(self.profKey)
        end)
        row:SetPoint("TOPLEFT", 6, -137 - (i - 1) * 38)
        row.text:Hide()
        CategorySurface(row)
        row.icon = Icon(row, 26, 8, -4)
        row.name = SingleLine(Label(row, "", 11, 42, -4, 117), 14)
        row.count = SingleLine(Label(row, "", 9, 42, -20, 117, C.muted), 11)
        row:SetScript("OnEnter", function(self)
            if self.profKey then
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:AddLine(self.name:GetText(), 1, 0.82, 0)
                GameTooltip:AddLine(self.count:GetText(), 0.8, 0.8, 0.8)
                GameTooltip:Show()
            end
        end)
        row:SetScript("OnLeave", function() GameTooltip:Hide() end)
        window.profRows[i] = row
    end
    window.profSummary = Label(window.profPanel, "", 9, 10, -508, 160, C.muted)
    window.charactersButton = Button(window.profPanel, "Characters", 160, 28, function() GC:ToggleCharacters() end)
    window.charactersButton:SetPoint("TOPLEFT", 10, -466)
    Hint(window.charactersButton, "Saved crafters", "Verify guild membership, pin saved characters or hide them locally without deleting recipes.")
    window.professionIcon = FramedIcon(window.recipePanel, 28, 15, -13)
    window.professionTitle = Label(window.recipePanel, "", 14, 54, -11, 276, C.accent)
    SingleLine(window.professionTitle, 18)
    window.recipeCount = Label(window.recipePanel, "", 10, 54, -33, 276, C.muted)
    window.collectionNote = SingleLine(Label(window.recipePanel, "", 9, 13, -56, 292, C.muted), 12)
    window.optionsButton = Button(window.recipePanel, "", 22, 21, function()
        local popup = window.recipeOptions
        GameTooltip:Hide()
        if popup:IsShown() then popup:Hide() else GC:RefreshRecipeOptions(); popup:Show() end
    end)
    window.optionsButton:SetPoint("TOPRIGHT", -8, -49)
    for i, knobX in ipairs({7, 12, 9}) do
        local line = window.optionsButton:CreateTexture(nil, "ARTWORK")
        line:SetTexture(1, 0.82, 0, 1); line:SetSize(14, 1); line:SetPoint("TOPLEFT", 4, -i * 5)
        local knob = window.optionsButton:CreateTexture(nil, "OVERLAY")
        knob:SetTexture(1, 0.82, 0, 1); knob:SetSize(3, 3); knob:SetPoint("TOPLEFT", knobX, 1 - i * 5)
    end
    Hint(window.optionsButton, "Recipe options", "Choose categories and sorting. These choices are saved for your next visit.")
    self:BuildRecipeOptions()
    window.recipePanel:EnableMouseWheel(true)
    window.recipePanel:SetScript("OnMouseWheel", function(_, delta) GC:ScrollRecipes(-delta * 3) end)
    for i = 1, 16 do
        local row = Button(window.recipePanel, "", 330, 57, function(self)
            if not self.entry then return end
            if self.entry.isHeader then
                GC.db.collapsedRecipes[self.entry.key] = not GC.db.collapsedRecipes[self.entry.key]
                GC:RefreshUI()
                return
            end
            GC.selectedRecipe = self.entry.key
            if IsShiftKeyDown() then ClickLink(GC:ItemLink(self.entry.recipe.itemID, self.entry.recipe.name) or GC:RecipeLink(self.entry.recipe)) end
            GC:RefreshUI()
            window.detailScroll:SetVerticalScroll(0)
        end)
        row:SetPoint("TOPLEFT", 8, -76 - (i - 1) * 60)
        row.text:Hide()
        AchievementSurface(row)
        row.icon, row.iconBorder = FramedIcon(row, 32, 12, -13)
        row.guildCraftRecipeRow = true
        row.name = Label(row, "", 11, 58, -11, 260, C.accent)
        SingleLine(row.name, 14)
        row.meta = Label(row, "", 9, 58, -35, 205, C.muted)
        row.meta:SetHeight(12)
        row.known = Label(row, "", 9, 262, -35, 56, {0.5, 0.8, 0.45})
        row.known:SetJustifyH("RIGHT")
        row:SetScript("OnEnter", function(self)
            GC.hoverRecipeRow = self
            GC:ShowRecipeTooltip(self)
        end)
        row:SetScript("OnLeave", function(self)
            if GC.hoverRecipeRow == self then GC.hoverRecipeRow = nil end
            GameTooltip:Hide()
        end)
        window.recipeRows[i] = row
    end
    window.empty = Label(window.recipePanel, "", 12, 22, -115, 302, C.muted)
    window.empty:SetJustifyH("CENTER")
    local prev = Button(window.recipePanel, "<", 32, 25, function() GC:ScrollRecipes(-RECIPE_ROWS) end)
    prev:SetPoint("BOTTOMLEFT", 10, 10)
    local nextButton = Button(window.recipePanel, ">", 32, 25, function() GC:ScrollRecipes(RECIPE_ROWS) end)
    nextButton:SetPoint("BOTTOMRIGHT", -10, 10)
    window.page = Label(window.recipePanel, "", 10, 48, -509, 250, C.muted)
    window.page:SetJustifyH("CENTER")
    local scroll = CreateFrame("ScrollFrame", "GuildCraftDetailsScroll", window.detailPanel, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 1, -1)
    scroll:SetPoint("BOTTOMRIGHT", -26, 2)
    window.detailScroll = scroll
    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(465, 525)
    scroll:SetScrollChild(child)
    window.detail = child
    child.empty = Label(child, "Choose a recipe to see the item, materials and guild crafters.", 13, 30, -180, 395, C.muted)
    child.empty:SetJustifyH("CENTER")
    child.output = CreateFrame("Button", nil, child)
    child.output:SetPoint("TOPLEFT", 16, -18)
    child.output:SetSize(430, 60)
    child.output.icon = Icon(child.output, 52, 0, 0)
    child.output.name = Label(child.output, "", 16, 66, -1, 355)
    child.output.name:SetHeight(36)
    child.output.meta = Label(child.output, "", 10, 66, -41, 355, C.muted)
    child.output:SetScript("OnEnter", function(self) if self.recipe then ShowLink(self, self.link, self.recipe.name) end end)
    child.output:SetScript("OnLeave", function() GameTooltip:Hide(); GC:Changed() end)
    child.output:SetScript("OnClick", function(self) ClickLink(self.link) end)
    child.recipeButton = Button(child, "View recipe", 112, 26, function(self) ClickLink(self.link) end)
    child.recipeButton:SetPoint("TOPLEFT", 16, -90)
    child.recipeButton:SetScript("OnEnter", function(self) ShowLink(self, self.link, "Recipe") end)
    child.recipeButton:SetScript("OnLeave", function() GameTooltip:Hide() end)
    child.hint = Label(child, "Shift-click an item to insert its link into chat.", 9, 140, -99, 305, C.muted)
    child.description = Label(child, "", 11, 16, -133, 430)
    child.sourceTitle = Label(child, "RECIPE SOURCES", 10, 16, -175, 430, C.accent)
    child.sources = Label(child, "", 11, 16, -194, 430)
    child.sourceCredit = Label(child, "", 9, 16, -215, 430, C.muted)
    child.materialTitle = Label(child, "MATERIALS", 10, 16, -175, 430, C.accent)
    child.materialNote = Label(child, "Counts show what you have in your bags.", 9, 16, -191, 430, C.muted)
    child.reagentRows, child.crafterRows = {}, {}
    child.crafterTitle = Label(child, "", 10, 16, -300, 430, C.accent)
    child.crafterNote = Label(child, "Knows the recipe. Materials and cooldowns are not verified.", 9, 16, -316, 430, C.muted)
    self:BuildSummary()
    window.cataloguePanel = Panel(window, 210, -98, 852, 533)
    window.cataloguePanel:SetFrameLevel(window:GetFrameLevel() + 30)
    window.cataloguePanel:EnableMouse(true)
    Box(window.cataloguePanel, {0.07, 0.065, 0.055, 1})
    window.cataloguePanel.title = Label(window.cataloguePanel, "Preparing recipes", 20, 40, -185, 772, C.accent)
    window.cataloguePanel.title:SetJustifyH("CENTER")
    window.cataloguePanel.status = Label(window.cataloguePanel, "", 13, 70, -227, 712, C.muted)
    window.cataloguePanel.status:SetJustifyH("CENTER")
    window.cataloguePanel.progress = Progress(window.cataloguePanel, 226, -280, 400, 6)
    Label(window.cataloguePanel, "Known recipes remain available in the Known tab.", 11, 235, -320, 420, C.muted)
    window.cataloguePanel:Hide()
    window.missingStatus = SingleLine(Label(window, "", 11, 210, -634, 852, C.accent), 13)
    window.missingProgress = Progress(window, 210, -630, 852, 2)
    window.status = SingleLine(Label(window, "", 10, 20, -648, 715, C.muted), 14)
    window.versionButton = CreateFrame("Button", nil, window)
    window.versionButton:SetSize(310, 22)
    window.versionButton:SetPoint("BOTTOMRIGHT", -20, 14)
    window.versionButton.text = SingleLine(Label(window.versionButton, "", 10, 0, -4, 310, C.muted), 14)
    window.versionButton.text:SetJustifyH("RIGHT")
    window.versionButton:SetScript("OnClick", function() GC:ShowUpdateLink() end)
    window.versionButton:SetScript("OnEnter", function(self) GC:ShowVersionTooltip(self) end)
    window.versionButton:SetScript("OnLeave", function() GameTooltip:Hide() end)
    self:RefreshUI()
end

function GC:ScrollRecipes(delta)
    self.recipeOffset = math.max(0, math.min(self:MaxRecipeOffset(self.recipeDisplayList or {}), (self.recipeOffset or 0) + delta))
    self:RefreshUI()
end

function GC:BuildSummary()
    local w = self.window
    local panel = Panel(w, 210, -98, 852, 533)
    w.summaryPanel = panel
    local icon = FramedIcon(panel, 48, 23, -22)
    icon:SetTexture("Interface\\Icons\\INV_Misc_Book_09")
    panel.title = Label(panel, "Guild Crafting", 22, 89, -23, 720, C.accent)
    panel.totals = Label(panel, "", 12, 90, -54, 714, C.muted)
    local scroll = CreateFrame("ScrollFrame", "GuildCraftSummaryScroll", panel, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 16, -100)
    scroll:SetPoint("BOTTOMRIGHT", -30, 43)
    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(800, 390)
    scroll:SetScrollChild(child)
    panel.scroll, panel.child, panel.cards = scroll, child, {}
    panel.empty = Label(panel, "No verified professions to display for this character or guild yet.\nEach guild has its own collection.\n\nOpen your own professions or click a guildie's profession link.\nGuildCraft records visible recipes and shares them automatically.\nOther collectors can share their saved recipes without opening windows.\n\nPreviously saved guild characters may be awaiting roster verification.", 13, 65, -185, 720, C.muted)
    panel.empty:SetJustifyH("CENTER")
    panel.note = Label(panel, "Choose a profession to browse its recipes, materials and guild crafters.", 11, 22, -503, 800, C.muted)
end

function GC:RefreshSummary(profList, entries, view, report)
    local panel = self.window.summaryPanel
    local missing = view ~= "known"
    local counts = {}
    for _, entry in ipairs(entries or {}) do counts[entry.profKey] = (counts[entry.profKey] or 0) + 1 end
    panel.title:SetText(missing and (view == "missingMe" and "Missing for me" or "Missing for guild") or "Guild Crafting")
    panel.note:SetText(missing and (report and "Shared missing list, checked against your saved guild recipes. Unscanned recipes may already be known." or "Not recorded in saved scans; unscanned recipes may already be known. TMPZ-LootCodex by Thempz.") or "Choose a profession to browse its recipes, materials and guild crafters.")
    local totalRecipes, totalCrafters = 0, 0
    for name, member in pairs(self.members) do
        for key in pairs(member.professions) do
            if self:IsMemberVisible(name) and self:ProfessionOrder(key) then totalCrafters = totalCrafters + 1; break end
        end
    end
    for _, card in ipairs(panel.cards) do card:Hide() end
    for i, prof in ipairs(profList) do
        local card = panel.cards[i]
        if not card then
            card = Button(panel.child, "", 390, 88, function(self) GC:SelectProfession(self.profKey) end)
            card.text:Hide()
            AchievementSurface(card)
            card.icon = FramedIcon(card, 44, 16, -23)
            card.name = Label(card, "", 14, 77, -10, 300, C.accent)
            SingleLine(card.name, 19)
            card.stats = Label(card, "", 11, 77, -40, 300, C.muted)
            card.own = Label(card, "", 10, 77, -63, 300, C.muted)
            SingleLine(card.own, 14)
            Hint(card, "Profession", function()
                local own = GC.character.professions[card.profKey]
                return own and ("You: " .. GC:ProfessionLabel(GC.player, card.profKey, own) .. "\n" .. GC:Count(own.recipes) .. " recorded recipes") or "Your guild's recorded profession."
            end)
            panel.cards[i] = card
        end
        card:SetPoint("TOPLEFT", ((i - 1) % 2) * 402, -math.floor((i - 1) / 2) * 96)
        card.profKey = prof.key
        card.icon:SetTexture(prof.icon or self.unknownIcon)
        card.name:SetText(prof.name)
        local count = missing and (counts[prof.key] or 0) or self:Count(prof.recipes)
        totalRecipes = totalRecipes + count
        local own = self.character.professions[prof.key]
        if view == "missingMe" and own then card.name:SetText(self:ProfessionLabel(self.player, prof.key, own)) end
        local known = own and self:Count(own.recipes) or 0
        if missing then
            local unscanned = view == "missingMe" and not own
            card.stats:SetText(unscanned and "No personal scan yet" or (count .. " not recorded  /  " .. (prof.catalogueCount or 0) .. (report and " shared entries" or " catalogue entries")))
            card.own:SetText(unscanned and "Open your own profession to compare" or "Browse missing recipes")
        else
            card.stats:SetText(count .. " shared recipes  /  " .. prof.members .. " crafters")
            card.own:SetText(own and ("You know " .. known .. " of these recipes") or "Browse your guild's shared recipes")
            local spec = own and self:ProfessionSpecialization(self.player, prof.key)
            if spec then card.own:SetText("You: " .. spec .. " / " .. known .. " known") end
        end
        card:Show()
    end
    panel.totals:SetText(#profList .. " professions  /  " .. totalRecipes .. (missing and " not recorded in saved scans" or (" shared recipes  /  " .. totalCrafters .. " crafters")))
    panel.child:SetHeight(math.max(390, math.ceil(#profList / 2) * 96))
    if #profList == 0 then panel.empty:Show() else panel.empty:Hide() end
end

function GC:RefreshUI()
    local w = self.window
    if not w or not self.members then return end
    w.subtitle:SetText((self.guildName or "Personal collection") .. "  /  " .. (self.showSummary and "Summary" or "Profession recipes"))
    SelectRow(w.summaryButton, self.showSummary)
    SelectRow(w.allButton, not self.showSummary and self.selectedProf == "all")
    for _, panel in ipairs({ w.search, w.recipePanel, w.detailPanel }) do
        if self.showSummary then panel:Hide() else panel:Show() end
    end
    if self.showSummary then w.summaryPanel:Show(); w.search:ClearFocus() else w.summaryPanel:Hide() end
    w.online.text:SetText("Hide offline")
    w.mine.text:SetText("Show my recipes")
    local view = self.recipeView or "known"
    local normal = view == "known"
    SelectRow(w.knownTab, normal); SelectRow(w.missingTab, not normal)
    SelectRow(w.missingGuild, view == "missingGuild"); SelectRow(w.missingMe, view == "missingMe")
    if normal then w.missingGuild:Hide(); w.missingMe:Hide() else w.missingGuild:Show(); w.missingMe:Show() end
    if normal then w.online:Enable(); w.mine:Enable() else w.online:Disable(); w.mine:Disable() end
    w.online:SetBackdropBorderColor(unpack(normal and self.onlineOnly and C.accent or C.edge))
    w.mine:SetBackdropBorderColor(unpack(normal and self.mineOnly and C.accent or C.edge))
    w.online.text:SetTextColor(unpack(not normal and C.muted or (self.onlineOnly and C.accent or {0.9, 0.93, 0.96})))
    w.mine.text:SetTextColor(unpack(not normal and C.muted or (self.mineOnly and C.accent or {0.9, 0.93, 0.96})))
    self:RefreshRecipeOptions()
    if self.showSummary then w.recipeOptions:Hide() end
    local scope, query, onlineOnly, mineOnly = self.selectedProf, self.query, self.onlineOnly, self.mineOnly
    if self.showSummary then scope, query, onlineOnly, mineOnly = "all", "", false, false end
    local professions, list, browseNotice, report, pending = self:GetBrowseCatalogue(scope, query, onlineOnly, mineOnly, view)
    local blocked = not normal and pending
    w.catalogueBlocked, w.catalogueNotice = blocked, browseNotice
    w.catalogueSourceText = report and ("Shared by " .. report.author .. " / " .. date("%d %b %Y %H:%M", report.stamp) .. ". This is a snapshot of missing IDs, checked against your saved guild recipes. Install TMPZ-LootCodex by Thempz for a full local comparison and materials.") or "Local catalogue: TMPZ-LootCodex by Thempz. Guild missing lists are shared automatically with GuildCraft 0.8.0 or later."
    w.catalogueSource:SetText(report and ("Shared: " .. report.author .. " / " .. date("%d %b %H:%M", report.stamp)) or "TMPZ-LootCodex by Thempz")
    if normal then w.catalogueSource:Hide(); w.catalogueSourceHint:Hide() else w.catalogueSource:Show(); w.catalogueSourceHint:Show() end
    for _, button in ipairs({w.summaryButton, w.allButton, unpack(w.profRows)}) do
        if blocked then button:Disable() else button:Enable() end
    end
    w.search:EnableMouse(not blocked)
    if blocked then
        w.search:ClearFocus(); w.recipeOptions:Hide()
        w.cataloguePanel:Show()
        self:RefreshRecipeHover(true); self:RefreshStatus()
        return
    end
    w.cataloguePanel:Hide()
    local profList = {}
    for _, prof in pairs(professions) do profList[#profList + 1] = prof end
    table.sort(profList, function(a, b)
        local left, right = self:ProfessionOrder(a.key), self:ProfessionOrder(b.key)
        if left ~= right then return left < right end
        return a.name < b.name
    end)
    self.profList = profList
    if self.selectedProf ~= "all" and (not self.selectedProf or not professions[self.selectedProf]) then
        self.selectedProf = profList[1] and profList[1].key or "all"
        self.selectedRecipe, self.recipeOffset = nil, 0
        if not self.showSummary then professions, list, browseNotice, report = self:GetBrowseCatalogue(self.selectedProf, self.query, self.onlineOnly, self.mineOnly, view) end
    end
    SelectRow(w.allButton, not self.showSummary and self.selectedProf == "all")
    self.recipeList = list
    self.profOffset = math.min(self.profOffset or 0, math.max(0, #profList - PROF_ROWS))
    for i, row in ipairs(w.profRows) do
        local prof = profList[i + self.profOffset]
        row.profKey = prof and prof.key
        if prof then
            row:Show(); row.name:SetText(prof.name); row.icon:SetTexture(prof.icon or self.unknownIcon)
            if not normal then
                row.count:SetText(view == "missingMe" and not self.character.professions[prof.key] and "Scan your profession" or ((prof.catalogueCount or 0) .. (report and " shared entries" or " catalogue entries")))
            else row.count:SetText(self:Count(prof.recipes) .. " recipes / " .. prof.members .. (prof.members == 1 and " crafter" or " crafters")) end
            SelectRow(row, not self.showSummary and prof.key == self.selectedProf)
        else row:Hide() end
    end
    w.profSummary:SetText(#profList .. " professions" .. (#profList > PROF_ROWS and " / scroll for more" or ""))
    if self.showSummary then
        self:RefreshRecipeHover(true)
        self:RefreshSummary(profList, list, view, report)
        self:RefreshStatus()
        return
    end
    local profession = professions[self.selectedProf]
    local own = self.selectedProf and self.character.professions[self.selectedProf]
    local all = self.selectedProf == "all"
    w.professionTitle:SetText(all and "All recipes" or (profession and profession.name or "Recipes"))
    if not all and own and (view == "missingMe" or (normal and self.mineOnly)) then
        w.professionTitle:SetText(self:ProfessionLabel(self.player, self.selectedProf, own))
    end
    w.professionIcon:SetTexture(profession and profession.icon or self.unknownIcon)
    local crafterCount = profession and profession.members or 0
    if all then local names = {}; for _, entry in ipairs(list) do for _, c in ipairs(entry.crafters) do names[c.name] = true end end; crafterCount = self:Count(names) end
    w.recipeCount:SetText(#list .. " recipes shown  /  " .. crafterCount .. " crafters")
    if not normal then
        w.collectionNote:SetText(report and "Shared list / not recorded for guild" or (view == "missingMe" and "Not recorded for you / LootCodex" or "Not recorded for guild / LootCodex"))
    else w.collectionNote:SetText(own and ("You know " .. self:Count(own.recipes) .. " of " .. self:Count(profession.recipes) .. " shared recipes") or "Recipes recorded by your guild's crafters") end
    local display = self:RecipeDisplayList(list)
    self.recipeDisplayList = display
    self.recipeOffset = math.min(self.recipeOffset or 0, self:MaxRecipeOffset(display))
    local chosen
    for _, entry in ipairs(list) do if entry.key == self.selectedRecipe then chosen = entry; break end end
    if not chosen then chosen = list[1]; self.selectedRecipe = chosen and chosen.key end
    local used, visible, exhausted = 0, 0, false
    for i, row in ipairs(w.recipeRows) do
        local entry = display[i + self.recipeOffset]
        local height = entry and (entry.isHeader and 26 or 60) or 60
        if exhausted or used + height > 420 then entry, exhausted = nil, true end
        row.entry = entry
        if entry and entry.isHeader then
            row:Show(); row:SetHeight(23)
            row.icon:Hide(); row.iconBorder:Hide(); row.meta:Hide(); row.known:Hide()
            row.name:ClearAllPoints(); row.name:SetPoint("TOPLEFT", 10, -5); row.name:SetWidth(308)
            row.name:SetText((entry.collapsed and "+ " or "- ") .. entry.category .. " (" .. entry.count .. ")")
            SelectRow(row, false)
        elseif entry then
            local online = 0
            for _, crafter in ipairs(entry.crafters) do if self:IsOnline(crafter.name) then online = online + 1 end end
            row:SetHeight(57); row.icon:Show(); row.iconBorder:Show(); row.meta:Show(); row.known:Show()
            row.name:ClearAllPoints(); row.name:SetPoint("TOPLEFT", 58, -11); row.name:SetWidth(260)
            row:Show(); row.icon:SetTexture(entry.recipe.icon or self.unknownIcon); row.name:SetText(entry.recipe.name)
            local skill = self:RecipeSkill(entry.recipe)
            row.meta:SetText(all and ((entry.profName or "") .. " / Skill " .. (skill or "?")) or ("Skill " .. (skill or "?") .. "  /  " .. #entry.crafters .. " crafters  /  " .. online .. " online"))
            row.known:SetText(self:KnowsEntry(entry) and "Known" or "")
            SelectRow(row, entry == chosen)
        else row:Hide() end
        if entry then
            row:ClearAllPoints(); row:SetPoint("TOPLEFT", 8, -76 - used)
            used, visible = used + height, visible + 1
        end
    end
    if #list == 0 then
        w.empty:Show()
        w.empty:SetText(not normal and ((browseNotice or "") .. "\n\nNo matching entries in this view. Try another profession or search.") or (#profList == 0 and "Open your professions or click a guildie's profession link to record recipes.\n\nSaved collections are shared automatically with other addon users, without opening profession windows." or "No matching recipes yet.\n\nTry another search or turn off the filters.\n\nOpen a profession or click a guild link to record more recipes."))
    else w.empty:Hide() end
    w.page:SetText(#display > 0 and string.format("%d - %d of %d", self.recipeOffset + 1, self.recipeOffset + visible, #display) or "No recipes yet")
    self:RefreshRecipeHover(true)
    self:RefreshDetail(chosen)
    self:RefreshStatus()
end

function GC:RefreshDetail(entry)
    local d = self.window.detail
    for _, row in ipairs(d.reagentRows) do row:Hide() end
    for _, row in ipairs(d.crafterRows) do row:Hide() end
    local elements = { d.output, d.recipeButton, d.hint, d.description, d.sourceTitle, d.sources, d.sourceCredit,
        d.materialTitle, d.materialNote, d.crafterTitle, d.crafterNote }
    for _, frame in ipairs(elements) do if entry then frame:Show() else frame:Hide() end end
    if not entry then self:GetRecipeSources(nil); d.empty:Show(); d:SetHeight(525); return end
    d.empty:Hide()
    local r = entry.recipe
    d.output.recipe, d.output.link = r, self:ItemLink(r.itemID, r.name) or self:RecipeLink(r)
    d.output.icon:SetTexture(r.icon or self.unknownIcon)
    local itemName, _, quality = GetItemInfo(r.itemID or 0)
    d.output.name:SetText(itemName or r.name)
    local red, green, blue = 0.9, 0.93, 0.96
    if quality and GetItemQualityColor then red, green, blue = GetItemQualityColor(quality) end
    d.output.name:SetTextColor(red, green, blue)
    local quantity = tostring(r.minMade or 1)
    if r.maxMade and r.maxMade ~= r.minMade then quantity = quantity .. " - " .. r.maxMade end
    d.output.meta:SetText((r.itemID or 0) > 0 and ((r.catalogueOnly and "Crafted item" or ("Creates " .. quantity)) .. "  /  " .. (r.category or "")) or ("Enchantment / " .. (r.category or "")))
    local sourceInfo = self:GetRecipeSources(entry)
    local recipeItem = r.recipeItemID or sourceInfo.recipeItemID
    d.recipeButton.link = recipeItem and self:ItemLink(recipeItem, r.recipeItemName or sourceInfo.recipeItemName) or self:RecipeLink(r)
    if not d.recipeButton.link then d.recipeButton:Hide() end
    local description = r.description or ""
    if entry.catalogue then
        description = description .. (description ~= "" and "\n\n" or "") .. (r.sharedMissing and "From a shared guild missing list, checked against your saved guild recipes. Unscanned recipes may already be known. Install TMPZ-LootCodex by Thempz for a full local comparison, materials and skill requirements." or "Compared with TMPZ-LootCodex by Thempz. Not recorded in the saved scans; unscanned recipes may already be known. Alternative recipes that make the same item are grouped.")
    end
    d.description:SetText(description)
    local sourceY = 150 + d.description:GetStringHeight()
    d.sourceTitle:SetPoint("TOPLEFT", 16, -sourceY)
    d.sources:SetPoint("TOPLEFT", 16, -sourceY - 19)
    d.sources:SetText(sourceInfo.text)
    local creditY = sourceY + 23 + d.sources:GetStringHeight()
    d.sourceCredit:SetPoint("TOPLEFT", 16, -creditY)
    d.sourceCredit:SetText(sourceInfo.credit)
    local materialY = creditY + (sourceInfo.credit ~= "" and 27 or 12)
    d.materialTitle:SetPoint("TOPLEFT", 16, -materialY)
    d.materialNote:SetPoint("TOPLEFT", 16, -materialY - 17)
    for i, reagent in ipairs(r.reagents or {}) do
        local row = d.reagentRows[i]
        if not row then
            row = CreateFrame("Button", nil, d)
            row:SetSize(210, 45)
            Box(row)
            row.icon = Icon(row, 30, 5, -7)
            row.name = Label(row, "", 10, 43, -5, 161)
            row.name:SetHeight(23)
            row.count = Label(row, "", 10, 43, -28, 161, C.muted)
            row:SetScript("OnEnter", function(self) ShowLink(self, self.link, self.reagent.name) end)
            row:SetScript("OnLeave", function() GameTooltip:Hide(); GC:Changed() end)
            row:SetScript("OnClick", function(self) ClickLink(self.link) end)
            d.reagentRows[i] = row
        end
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", 16 + ((i - 1) % 2) * 220, -materialY - 38 - math.floor((i - 1) / 2) * 51)
        row.reagent, row.link = reagent, self:ItemLink(reagent.id, reagent.name)
        row.icon:SetTexture(reagent.icon or self.unknownIcon)
        local name = reagent.id > 0 and GetItemInfo(reagent.id)
        row.name:SetText(name or reagent.name)
        local have = reagent.id > 0 and GetItemCount(reagent.id) or 0
        row.count:SetText((have >= reagent.count and "|cff65d49c" or "|cffe3b174") .. have .. " / " .. reagent.count .. "|r in bags")
        row:Show()
    end
    local crafterY = materialY + 53 + math.ceil(#(r.reagents or {}) / 2) * 51
    if r.sharedMissing then d.materialNote:SetText("Install TMPZ-LootCodex by Thempz for materials.")
    elseif #(r.reagents or {}) == 0 then d.materialNote:SetText("No material requirements recorded.")
    else d.materialNote:SetText("Counts show what you have in your bags.") end
    d.crafterTitle:SetPoint("TOPLEFT", 16, -crafterY)
    d.crafterTitle:SetText("CAN CRAFT  /  " .. #entry.crafters)
    d.crafterNote:SetPoint("TOPLEFT", 16, -crafterY - 18)
    d.crafterNote:SetText(#entry.crafters == 0 and "No verified guild crafter recorded for this entry." or "Knows the recipe. Materials and cooldowns are not verified.")
    for i, crafter in ipairs(entry.crafters) do
        local row = d.crafterRows[i]
        if not row then
            row = Button(d, "", 430, 58, function(self)
                -- Prepare a whisper; never send a chat message automatically.
                if self.crafter and self.crafter.name ~= GC.player then ChatFrame_SendTell(self.crafter.name) end
            end)
            row.text:Hide()
            row.name = Label(row, "", 12, 10, -6, 250)
            row.profession = SingleLine(Label(row, "", 10, 10, -23, 410, C.muted), 12)
            row.meta = SingleLine(Label(row, "", 9, 10, -40, 410, C.muted), 11)
            row.state = Label(row, "", 10, 319, -8, 102, C.muted)
            row.state:SetJustifyH("RIGHT")
            row:SetScript("OnEnter", function(self)
                local c = self.crafter
                if not c then return end
                local source = c.source == "link" and "Profession link" or c.source == "legacy" and "Older cache" or "Self scan"
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:AddLine(c.name, 1, 0.82, 0)
                GameTooltip:AddLine(self.profession:GetText(), 0.9, 0.9, 0.9, true)
                GameTooltip:AddLine(source .. " / recorded by " .. (c.observer or c.name), 1, 1, 1)
                GameTooltip:AddLine("Observed " .. date("%d %b %Y %H:%M", c.scanned or 0), 0.8, 0.8, 0.8)
                GameTooltip:AddLine("Click to open a whisper. Materials, cooldowns and availability are not verified.", 0.8, 0.8, 0.8, true)
                GameTooltip:Show()
            end)
            row:SetScript("OnLeave", function() GameTooltip:Hide() end)
            d.crafterRows[i] = row
        end
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", 16, -crafterY - 39 - (i - 1) * 63)
        row.crafter = crafter
        local profKey = entry.profKey or self.selectedProf
        local profile = self.members[crafter.name] and self.members[crafter.name].professions[profKey]
        row.profession:SetText(self:ProfessionLabel(crafter.name, profKey, profile))
        row.name:SetText(crafter.name .. (crafter.name == self.player and " (you)" or ""))
        local class = self.roster[crafter.name] and self.roster[crafter.name].class
        local color = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
        row.name:SetTextColor(color and color.r or 0.9, color and color.g or 0.93, color and color.b or 0.96)
        local source = crafter.source == "link" and "Link" or crafter.source == "legacy" and "Cache" or "Self scan"
        row.meta:SetText(string.format("Skill %d / %d  /  %s  /  %s", crafter.rank or 0, crafter.maxRank or 0, source, date("%d %b %Y", crafter.scanned or 0)))
        row.state:SetText(self:IsOnline(crafter.name) and "|cff65d49cOnline|r" or (self.roster[crafter.name] and "Offline" or "Cached"))
        row:Show()
    end
    d:SetHeight(math.max(525, crafterY + 46 + #entry.crafters * 63))
end

function GC:RefreshMissingStatus()
    local w = self.window
    if not w or not w.missingStatus then return end
    if (self.recipeView or "known") == "known" then
        w.missingStatus:Hide(); w.missingProgress:Hide(); return
    end
    local title, message, progress, busy
    local receiving, parts = 0, 0
    for _, transfer in pairs(self.incoming or {}) do receiving = receiving + transfer.count; parts = parts + transfer.parts end
    if self.catalogueJob then
        title, message, progress, busy = "Loading recipe catalogue", self.catalogueStatus, self.catalogueJob.progress, true
    elseif self.sharedCatalogueJob then
        title, message, progress, busy = "Preparing shared recipes", self.sharedCatalogueJob.status, self.sharedCatalogueJob.progress, true
    elseif self.missingComparisonJob then
        title, message, progress, busy = "Comparing saved recipes", self.missingComparisonJob.status, self.missingComparisonJob.progress, true
    elseif self.missingIncoming then
        local r = self.missingIncoming
        progress, busy = self:Count(r.chunks) / r.parts, true
        title, message = "Receiving missing recipes", "Receiving guild missing list from " .. r.sender .. "... " .. math.floor(progress * 100) .. "%"
    elseif parts > 0 then
        progress, busy = receiving / parts, true
        title, message = "Syncing guild recipes", "Receiving guild recipes... " .. math.floor(progress * 100) .. "%"
    elseif self.missingOutgoing then
        local r = self.missingOutgoing
        progress, busy = math.max(0, r.next - 1) / r.parts, true
        title, message = "Sharing missing recipes", "Sharing the guild missing list... " .. math.floor(progress * 100) .. "%"
    elseif self.transfers and #self.transfers > 0 then
        title, message, busy = "Sharing guild recipes", "Sharing saved guild recipes in the background...", true
    elseif self.missingRequested and GetTime() - self.missingRequested < 100 then
        title, message, busy = "Waiting for guild data", "Waiting for a guild member to send the missing list...", true
    end
    if busy and (self.catalogueJob or self.missingComparisonJob or self.sharedCatalogueJob) and
        (self.missingIncoming or parts > 0 or self.missingOutgoing or (self.transfers and #self.transfers > 0)) then
        message = message .. " / Guild sync also active"
    end
    w.missingStatus:Show()
    w.missingStatus:SetText(message or (w.catalogueBlocked and "Missing list unavailable - see the details above." or "Ready - saved comparison. New guild data updates this list automatically."))
    w.missingStatus:SetTextColor(unpack(busy and C.accent or C.muted))
    if busy then w.missingProgress:Show(); UpdateProgress(w.missingProgress, progress) else w.missingProgress:Hide() end
    if w.catalogueBlocked then
        w.cataloguePanel.title:SetText(title or "Missing list unavailable")
        w.cataloguePanel.status:SetText(message or self.missingComparisonError or w.catalogueNotice or "Waiting for recipe data...")
        if busy then
            w.cataloguePanel.progress:Show(); UpdateProgress(w.cataloguePanel.progress, progress)
        else w.cataloguePanel.progress:Hide() end
    end
end

local IMPORT_ROWS = 6
local importStates = { queued = "Queued", reading = "Reading", done = "Read", failed = "Still unread", skipped = "Skipped" }

local function ImportName(item)
    return (item.owner or "Owner pending") .. " - " .. (item.name or "Profession")
end

function GC:ScrollImportQueue(delta)
    local w = self.window and self.window.importPanel
    if not w then return end
    w.offset = math.max(0, math.min(w.maxOffset or 0, (w.offset or 0) + delta))
    self:RefreshImportProgress()
end

function GC:BuildImportProgress()
    local w = CreateFrame("Frame", "GuildCraftImportProgress", self.window)
    self.window.importPanel = w
    w:SetSize(650, 514); w:SetPoint("CENTER", self.window, "CENTER", 0, 0)
    w:SetFrameLevel(self.window:GetFrameLevel() + 50)
    Box(w, {0.045, 0.04, 0.03, 1}); w:EnableMouse(true)
    w:SetMovable(true); w:RegisterForDrag("LeftButton"); w:SetClampedToScreen(true)
    w:SetScript("OnDragStart", function(self) self:StartMoving() end)
    w:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    w:SetScript("OnHide", function() GameTooltip:Hide() end)
    UISpecialFrames[#UISpecialFrames + 1] = "GuildCraftImportProgress"
    Label(w, "Profession import", 18, 20, -18, 350, C.accent)
    w.activity = SingleLine(Label(w, "", 11, 430, -23, 174, C.accent), 15)
    local close = CreateFrame("Button", nil, w, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -3, -3); close:SetScript("OnClick", function() w:Hide() end)
    Hint(close, "Close progress", "Reading continues. Click Import again to reopen this overview.")
    w.summary = SingleLine(Label(w, "", 14, 20, -48, 610, C.accent), 19)
    w.totalBar = Progress(w, 20, -73, 610, 10)
    w.counts = SingleLine(Label(w, "", 11, 20, -91, 610, C.muted), 15)
    w.current = SingleLine(Label(w, "", 13, 20, -115, 610, C.accent), 18)
    w.state = Label(w, "", 11, 20, -139, 610); w.state:SetHeight(31); w.state:SetJustifyV("TOP")
    w.steps = {}
    for i, title in ipairs({"1. Open link", "2. Prepare", "3. Read recipes", "4. Save"}) do
        local x = 20 + (i - 1) * 154
        local step = { title = SingleLine(Label(w, title, 11, x, -178, 148, C.muted), 15),
            bar = Progress(w, x, -200, 148, 7),
            text = SingleLine(Label(w, "", 10, x, -214, 148), 14) }
        w.steps[i] = step
    end
    w.queueTitle = SingleLine(Label(w, "Queue and results", 12, 20, -242, 610, C.accent), 16)
    local function Wheel(_, delta) GC:ScrollImportQueue(-delta * 3) end
    w.rows = {}
    for i = 1, IMPORT_ROWS do
        local row = Panel(w, 20, -264 - (i - 1) * 32, 592, 30)
        row.name = SingleLine(Label(row, "", 11, 9, -8, 435), 15)
        row.state = SingleLine(Label(row, "", 10, 450, -9, 132, C.muted), 14)
        row.state:SetJustifyH("RIGHT")
        row:EnableMouse(true); row:EnableMouseWheel(true); row:SetScript("OnMouseWheel", Wheel)
        row:SetScript("OnEnter", function(self) GC:ShowImportTooltip(self) end)
        row:SetScript("OnLeave", function() GameTooltip:Hide() end)
        w.rows[i] = row
    end
    w.scrollbar = CreateFrame("Slider", "GuildCraftImportScrollBar", w)
    w.scrollbar:SetSize(16, 190); w.scrollbar:SetPoint("TOPLEFT", 622, -264)
    w.scrollbar:SetOrientation("VERTICAL"); w.scrollbar:SetValueStep(1); Box(w.scrollbar)
    w.scrollbar:SetThumbTexture("Interface\\Buttons\\UI-ScrollBar-Knob")
    w.scrollbar:GetThumbTexture():SetSize(20, 28)
    w.scrollbar:SetScript("OnValueChanged", function(_, value)
        if w.refreshing then return end
        local offset = math.max(0, math.min(w.maxOffset or 0, math.floor(value + 0.5)))
        if offset ~= w.offset then w.offset = offset; GC:RefreshImportProgress() end
    end)
    w.scrollbar:EnableMouseWheel(true); w.scrollbar:SetScript("OnMouseWheel", Wheel)
    w:EnableMouseWheel(true); w:SetScript("OnMouseWheel", Wheel)
    w.range = SingleLine(Label(w, "", 10, 20, -465, 610, C.muted), 14)
    Label(w, "Closing this overview keeps reading. Unread links can be tried again with Import.", 10, 20, -489, 610, C.muted)
    w:SetScript("OnUpdate", function(self, elapsed)
        self.animationElapsed = (self.animationElapsed or 0) + elapsed
        if self.animationElapsed < 0.06 then return end
        self.animationElapsed = 0
        if self.active then
            self.activity:SetText((self.waiting and "WAITING" or "WORKING") .. string.rep(".", math.floor(GetTime() * 3) % 4))
            self.activity:SetAlpha(0.65 + 0.35 * math.abs(math.sin(GetTime() * 2)))
            for _, step in ipairs(self.steps) do if step.indeterminate then UpdateProgress(step.bar, nil) end end
        end
    end)
end

function GC:OpenImportProgress()
    if not self.window then self:BuildUI() end
    if not self.window.importPanel then self:BuildImportProgress() end
    if not self.manualCapture and not self.importJob and (self:CaptureQueueCounts() > 0 or not self.captureProgress) then
        self:ImportNextLink(true)
    end
    self.window.importPanel:Show()
    self:RefreshImportProgress()
end

function GC:ShowImportTooltip(row)
    local item = row.item
    if not item then return end
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT"); GameTooltip:ClearLines()
    GameTooltip:AddLine(ImportName(item), 1, 0.82, 0)
    GameTooltip:AddLine(importStates[item.state] or "Queued", 0.9, 0.9, 0.9)
    if not item.owner then GameTooltip:AddLine("Owner is verified when WoW opens the link.", 0.9, 0.9, 0.9, true) end
    if item.postedBy then GameTooltip:AddLine("Shared by: " .. item.postedBy, 0.68, 0.65, 0.58) end
    if item.reason then GameTooltip:AddLine(item.reason, 1, 0.82, 0, true) end
    if item.partial then GameTooltip:AddLine("Only visible recipes were read. WoW could not expose every category/filter.", 1, 0.82, 0, true) end
    if item.rows and item.rows > 0 then
        GameTooltip:AddLine(string.format("%d / %d visible recipes ready", item.read or 0, item.rows), 0.9, 0.9, 0.9)
    end
    GameTooltip:Show()
end

function GC:RefreshImportProgress(pending)
    local w = self.window and self.window.importPanel
    if not w or not w:IsShown() then return end
    local p = self.captureProgress
    local total, processed, done, failed, skipped = self:CaptureProgressCounts()
    local remaining = total - processed
    local current = p and p.items[p.next or p.current]
    local running = p and p.running and (self.manualCapture or self.importJob or self.db.autoLinks == true)
    local reason = running and self:CaptureWaitReason()
    local percent = total > 0 and math.floor(processed / total * 100) or 0
    w.active, w.waiting = running and true or false, reason and true or false
    w.activity:SetText(running and (reason and "WAITING" or "WORKING") or (total == 0 and "IDLE" or "FINISHED"))
    w.activity:SetAlpha(1)
    w.summary:SetText(string.format("%d%%  -  %d / %d links processed  -  %d left", percent, processed, total, remaining))
    UpdateProgress(w.totalBar, total > 0 and processed / total or 0)
    w.counts:SetText(string.format("%d read  /  %d unsuccessful  /  %d skipped  /  %d unread in saved queue", done, failed, skipped, pending or self:CaptureQueueCounts()))
    w.current:SetText(current and ((self.importJob and "Current: " or p.next and "Next: " or "Last: ") .. ImportName(current)) or "Waiting to open the first profession link")
    local message
    if reason then message = reason
    elseif self.importJob then
        if current and current.stage == 3 then
            message = "Reading recipes and materials. Waiting for WoW to fill any missing item data."
        else message = "Opening the profession and waiting for WoW to identify its owner." end
    elseif running then message = "Preparing the next link. New links received during this pass join the queue."
    elseif total == 0 then message = self.guildName and "No unread guild profession links. Links shared in guild chat appear here." or "Join a guild to collect profession links."
    elseif failed > 0 or remaining > 0 then message = "Pass finished with unread links. Hover a result for details; click Import to try the saved queue again."
    else message = "Pass complete. Saved recipes are shared with other guild collectors automatically." end
    w.state:SetText(message)
    if total == 0 then w.current:SetText("No profession link selected") end
    for i, step in ipairs(w.steps) do
        local stage = current and current.stage or 1
        local value, detail = 0, "0% - queued"
        if current and stage > i then value, detail = 1, "100% - done"
        elseif current and i == 3 and current.rows and current.rows > 0 then
            value = (current.read or 0) / current.rows
            detail = string.format("%d%% - %d / %d recipes", math.floor(value * 100), current.read or 0, current.rows)
        elseif current and i == stage and current.state == "reading" then
            value, detail = nil, reason and "Waiting" or "Waiting for WoW"
        elseif current and i == stage and current.state == "failed" then detail = "Incomplete" end
        step.indeterminate = value == nil and running and not reason
        if value == nil and not step.indeterminate then value = 0 end
        step.text:SetText(detail); UpdateProgress(step.bar, value)
        step.title:SetTextColor(unpack(current and stage == i and C.accent or C.muted))
    end
    w.maxOffset = math.max(0, total - IMPORT_ROWS)
    w.offset = math.max(0, math.min(w.maxOffset, w.offset or 0))
    w.refreshing = true
    w.scrollbar:SetMinMaxValues(0, math.max(1, w.maxOffset)); w.scrollbar:SetValue(w.offset)
    if w.maxOffset > 0 then w.scrollbar:Show() else w.scrollbar:Hide() end
    w.refreshing = nil
    for i, row in ipairs(w.rows) do
        row.item = p and p.order[w.offset + i]
        if row.item then
            row:Show(); row.name:SetText(ImportName(row.item)); row.state:SetText(importStates[row.item.state])
            row.name:SetTextColor(unpack(row.item.state == "reading" and C.accent or {0.9, 0.93, 0.96}))
            row.state:SetTextColor(unpack(row.item.state == "done" and {0.4, 0.9, 0.4} or row.item.state == "failed" and C.accent or C.muted))
            if GameTooltip:IsOwned(row) and GameTooltip:IsShown() then self:ShowImportTooltip(row) end
        else
            if GameTooltip:IsOwned(row) then GameTooltip:Hide() end
            row:Hide()
        end
    end
    w.range:SetText(total > 0 and string.format("%d - %d of %d links  |  Scroll to see every character and result", w.offset + 1, math.min(total, w.offset + IMPORT_ROWS), total) or "No links in this pass")
end

function GC:RefreshStatus()
    if not self.window then return end
    self:RefreshMissingStatus()
    local received, total = 0, 0
    for _, transfer in pairs(self.incoming or {}) do received = received + transfer.count; total = total + transfer.parts end
    local pending, retry, nextRetry = self:CaptureQueueCounts()
    self.window.importButton.text:SetText("Import (" .. pending .. ")")
    self:RefreshImportProgress(pending)
    local state = "Saved recipes sync automatically. Open a profession or click a guild link to record more."
    if self.importJob then
        local reason = self:CaptureWaitReason()
        state = reason and ("Link reading paused. " .. reason .. " Resumes automatically.") or "Reading a saved profession link... You can keep GuildCraft open."
    elseif total > 0 then state = string.format("Receiving guild recipes... %d%%  /  Keep playing while the sync finishes.", math.floor(received / total * 100))
    elseif self.transfers and #self.transfers > 0 then state = "Sharing saved guild recipes... Keep playing while the sync finishes."
    elseif self.missingIncoming then state = "Receiving a shared guild missing list... " .. math.floor(self:Count(self.missingIncoming.chunks) / self.missingIncoming.parts * 100) .. "%"
    elseif self.missingOutgoing then state = "Sharing the guild missing list... Keep playing while the sync finishes."
    elseif pending > 0 then
        local reason = self:CaptureWaitReason()
        if not self.manualCapture and self.db.autoLinks ~= true then reason = "Click Import to read the saved queue (/gc import)."
        elseif not self.manualCapture and pending == retry and not reason then
            reason = "Retrying automatically in " .. math.max(1, math.ceil((nextRetry or GetTime()) - GetTime())) .. " seconds."
        end
        state = pending .. " unread profession links. " .. (reason or "Reading automatically. You can keep GuildCraft open.")
    elseif not self.guildName then state = "Personal collection. Join a guild to share professions." end
    self.window.status:SetText(state)
    local update = self:AvailableUpdate()
    self.window.versionButton.text:SetText("v" .. self.version .. (update and "  |  Update available" or (self:IsTestBuild() and "  |  Test" or "")))
    self.window.versionButton.text:SetTextColor(unpack(update and {1, 1, 0} or C.muted))
    if GameTooltip:IsOwned(self.window.versionButton) and GameTooltip:IsShown() then
        self:ShowVersionTooltip(self.window.versionButton)
    end
end

function GC:ShowRecipeTooltip(row)
    local entry = row and row.entry
    if not entry then return end
    GameTooltip:ClearLines()
    if entry.isHeader then
        GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
        GameTooltip:AddLine(entry.category, 1, 0.82, 0)
        GameTooltip:AddLine(entry.count .. " recipes. Click to " .. (entry.collapsed and "expand." or "collapse."), 0.9, 0.9, 0.9)
        GameTooltip:Show()
    else
        ShowLink(row, self:ItemLink(entry.recipe.itemID, entry.recipe.name) or self:RecipeLink(entry.recipe), entry.recipe.name)
    end
    self.hoverRecipeKey = entry.key
end

function GC:RefreshRecipeHover(force)
    local previous, row = self.hoverRecipeRow, self.hoverRecipeRow
    if GetMouseFocus then
        local focus = GetMouseFocus()
        row = focus and focus.guildCraftRecipeRow and focus or nil
    end
    if self.showSummary or not self.window or not self.window:IsShown() or (self.window.cataloguePanel and self.window.cataloguePanel:IsShown()) or not row or not row:IsShown() or not row.entry then
        if previous and GameTooltip:IsOwned(previous) then GameTooltip:Hide() end
        self.hoverRecipeRow, self.hoverRecipeKey = nil, nil
        return
    end
    self.hoverRecipeRow = row
    if force or row ~= previous or self.hoverRecipeKey ~= row.entry.key then self:ShowRecipeTooltip(row) end
end

function GC:ShowVersionTooltip(button)
    GameTooltip:SetOwner(button, "ANCHOR_TOP")
    GameTooltip:ClearLines()
    GameTooltip:AddLine("GuildCraft " .. self.version .. (self:IsTestBuild() and " (Test)" or " (Live)"), 1, 0.82, 0)
    local update = self:AvailableUpdate()
    if update then
        GameTooltip:AddLine("Update available: " .. update.version, 1, 1, 0)
        GameTooltip:AddLine(update.notes, 0.9, 0.9, 0.9, true)
    elseif self:IsTestBuild() then
        GameTooltip:AddLine("This build does not advertise an update to guild members.", 0.8, 0.8, 0.8, true)
        GameTooltip:AddLine(self.releaseNotes, 0.9, 0.9, 0.9, true)
    else GameTooltip:AddLine(self.releaseNotes, 0.9, 0.9, 0.9, true) end
    GameTooltip:AddLine("Click to copy the download link.", 0.7, 0.8, 0.8)
    GameTooltip:Show()
end

function GC:ShowUpdateLink()
    if not self.updateWindow then
        local window = CreateFrame("Frame", "GuildCraftUpdateWindow", UIParent)
        self.updateWindow = window
        window:SetSize(620, 150); window:SetPoint("CENTER"); window:SetFrameStrata("FULLSCREEN_DIALOG")
        window:SetClampedToScreen(true); window:EnableMouse(true); Box(window)
        Label(window, "GuildCraft download", 16, 18, -16, 570, C.accent)
        Label(window, "Press Ctrl+C to copy the link, then paste it into your browser.", 11, 18, -47, 580, C.muted)
        window.link = CreateFrame("EditBox", nil, window)
        window.link:SetSize(580, 26); window.link:SetPoint("TOPLEFT", 18, -70)
        window.link:SetFontObject(GameFontHighlightSmall); window.link:SetAutoFocus(false)
        window.link:SetTextInsets(8, 8, 2, 2); Box(window.link)
        window.link:SetScript("OnEscapePressed", function() window:Hide() end)
        local close = Button(window, "Close", 90, 24, function() window:Hide() end)
        close:SetPoint("BOTTOMRIGHT", -18, 12)
        UISpecialFrames[#UISpecialFrames + 1] = "GuildCraftUpdateWindow"
    end
    self.updateWindow:Show(); self.updateWindow.link:SetText(self.updateURL)
    self.updateWindow.link:SetFocus(); self.updateWindow.link:HighlightText()
end

function GC:Toggle()
    if not self.character then return end
    if not self.window then self:BuildUI(); self.window:Show()
    elseif self.window:IsShown() then self.window:Hide()
    else self.window:Show() end
end

function GC:ConfirmHideCharacter()
    local w = self.charactersWindow
    local pending = w and w.pendingHide
    if not pending or pending.context ~= self.contextKey then return end
    w.pendingHide = nil
    self:SetMemberHidden(pending.name, true)
end

local CHARACTER_ROWS, CHARACTER_ROW_STEP = 7, 64
local characterStatusColors = { {0.5, 0.85, 0.55}, C.muted, {0.95, 0.78, 0.4}, {0.85, 0.5, 0.4}, {0.55, 0.55, 0.55} }

function GC:ScrollCharacters(delta)
    local w = self.charactersWindow
    if not w then return end
    w.offset = math.max(0, math.min(w.maxOffset or 0, (w.offset or 0) + delta))
    self:RefreshCharacters()
end

function GC:ShowCharacterTooltip(row)
    local entry = row and row.entry
    if not entry then return end
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT"); GameTooltip:ClearLines()
    GameTooltip:AddLine(entry.name .. (entry.state.pinned and " [Pinned]" or ""), 1, 0.82, 0)
    GameTooltip:AddLine(entry.professions, 0.9, 0.9, 0.9, true)
    GameTooltip:AddLine(entry.status, 0.8, 0.8, 0.8)
    GameTooltip:AddLine(entry.state.checkedAt and ("Roster check: " .. date("%d %b %Y %H:%M", entry.state.checkedAt)) or "No verified roster evidence yet", 0.7, 0.7, 0.7, true)
    GameTooltip:AddLine(entry.version and ("GuildCraft " .. entry.version .. (entry.versionCached and " (last known)" or "")) or "GuildCraft version unknown", 0.6, 0.6, 0.6)
    if entry.version and entry.versionSeenAt then GameTooltip:AddLine("Reported: " .. date("%d %b %Y %H:%M", entry.versionSeenAt), 0.6, 0.6, 0.6)
    elseif not entry.version then GameTooltip:AddLine("Requires a report from GuildCraft 0.6.1 or later. Unknown does not mean the addon is missing.", 0.6, 0.6, 0.6, true) end
    GameTooltip:Show()
    self.hoverCharacterRow, self.hoverCharacterKey = row, row.tooltipKey
end

function GC:RefreshCharacterHover()
    local previous, row = self.hoverCharacterRow, self.hoverCharacterRow
    if GetMouseFocus then
        local focus = GetMouseFocus()
        row = focus and focus.guildCraftCharacterRow and focus or nil
    end
    local w = self.charactersWindow
    if not w or not w:IsShown() or not row or not row:IsShown() or not row.entry then
        if previous and GameTooltip:IsOwned(previous) then GameTooltip:Hide() end
        self.hoverCharacterRow, self.hoverCharacterKey = nil, nil
    elseif row ~= previous or row.tooltipKey ~= self.hoverCharacterKey then self:ShowCharacterTooltip(row) end
end

function GC:RefreshCharacters()
    local w = self.charactersWindow
    if not w or not self.store then return end
    if w.pendingHide and w.pendingHide.context ~= self.contextKey then w.pendingHide = nil end
    local list, counts = self:GetCharacterList(w.search:GetText())
    local field, descending, pinsFirst = self:CharacterSortSettings()
    w.maxOffset = math.max(0, #list - CHARACTER_ROWS)
    w.offset = math.max(0, math.min(w.offset or 0, w.maxOffset))
    w.refreshing = true
    w.scrollbar:SetMinMaxValues(0, math.max(1, w.maxOffset)); w.scrollbar:SetValue(w.offset)
    if w.maxOffset > 0 then w.scrollbar:Show() else w.scrollbar:Hide() end
    if w.offset > 0 then w.scrollUp:Enable() else w.scrollUp:Disable() end
    if w.offset < w.maxOffset then w.scrollDown:Enable() else w.scrollDown:Disable() end
    w.scrollUp.text:SetTextColor(unpack(w.offset > 0 and C.accent or C.muted))
    w.scrollDown.text:SetTextColor(unpack(w.offset < w.maxOffset and C.accent or C.muted))
    w.pinsFirst.check:SetChecked(pinsFirst)
    for key, header in pairs(w.headers) do
        local selected = key == field
        header:SetBackdropBorderColor(unpack(selected and C.accent or C.edge))
        header.text:SetTextColor(unpack(selected and C.accent or C.muted))
        header.arrow:SetText(selected and (descending and "v" or "^") or "")
    end
    w.subtitle:SetText((self.guildName or "Personal collection") .. " / Saved characters, including inactive and hidden records")
    w.summary:SetText(counts.total .. " saved / " .. counts.online .. " online / " .. counts.inactive .. " inactive / " .. counts.hidden .. " hidden")
    if w.search:GetText() == "" then w.searchHint:Show() else w.searchHint:Hide() end
    for i, row in ipairs(w.rows) do
        local entry = list[i + w.offset]
        row.entry = entry
        if entry then
            row.name:SetText(entry.name)
            row.pinMarker:SetText(entry.state.pinned and "Pinned" or "")
            row.professions:SetText(entry.professions)
            row.state:SetText(entry.status)
            row.state:SetTextColor(unpack(characterStatusColors[entry.statusOrder] or C.muted))
            row.checked:SetText(entry.state.checkedAt and date("%d %b %Y\n%H:%M", entry.state.checkedAt) or "No roster check")
            row.version:SetText(entry.version and ("v" .. entry.version .. (entry.versionCached and " (cached)" or "")) or "Version unknown")
            row.pin.text:SetText(entry.state.pinned and "Unpin" or "Pin")
            row.hide.text:SetText(entry.state.hidden and "Restore" or "Hide locally")
            row.tooltipKey = self:Fields(entry.name, entry.professions, entry.status, entry.state.pinned, entry.state.checkedAt,
                entry.version, entry.versionCached, entry.versionSeenAt)
            row:SetBackdropBorderColor(unpack(entry.state.pinned and C.accent or C.edge))
            row:Show()
        else row:Hide() end
    end
    w.page:SetText(#list > 0 and string.format("%d - %d of %d characters%s", w.offset + 1, math.min(#list, w.offset + CHARACTER_ROWS), #list,
        #list ~= counts.total and (" / " .. counts.total .. " saved") or "") or "No saved characters match this search")
    if w.pendingHide then
        w.confirmText:SetText("Hide " .. w.pendingHide.name .. " from your directory? Recipes remain saved.")
        w.confirmText:Show(); w.confirm:Show(); w.cancel:Show()
    else w.confirmText:Hide(); w.confirm:Hide(); w.cancel:Hide() end
    w.note:SetText(self.rosterVerification and "Verifying the full guild roster... Missing names require two complete checks." or "Click a heading to sort. Scroll with the mouse wheel or scrollbar. Hover a row for full details. Hiding is local.")
    w.refreshing = nil
    self:RefreshCharacterHover()
end

function GC:BuildCharacters()
    local w = CreateFrame("Frame", "GuildCraftCharactersWindow", UIParent)
    self.charactersWindow = w
    w:SetSize(1080, 708)
    w:SetScale(math.min(1, (UIParent:GetWidth() - 30) / 1080, (UIParent:GetHeight() - 30) / 708))
    w:SetPoint("CENTER")
    w:SetFrameStrata("DIALOG")
    w:SetFrameLevel(20)
    w:SetClampedToScreen(true)
    w:EnableMouse(true); w:SetMovable(true); w:RegisterForDrag("LeftButton")
    w:SetScript("OnDragStart", function(self) self:StartMoving() end)
    w:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    w:SetScript("OnHide", function() w.pendingHide = nil; GC.hoverCharacterRow, GC.hoverCharacterKey = nil, nil; GameTooltip:Hide() end)
    local function Wheel(_, delta) GC:ScrollCharacters(-delta * 3) end
    w:EnableMouseWheel(true); w:SetScript("OnMouseWheel", Wheel)
    w:SetBackdrop({ bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border", tile = true, tileSize = 32, edgeSize = 32,
        insets = { left = 11, right = 12, top = 12, bottom = 11 } })
    UISpecialFrames[#UISpecialFrames + 1] = "GuildCraftCharactersWindow"
    Label(w, "Saved Characters", 20, 25, -25, 550, C.accent)
    w.subtitle = SingleLine(Label(w, "", 11, 25, -57, 1000, C.muted), 15)
    local close = CreateFrame("Button", nil, w, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -7, -7); close:SetScript("OnClick", function() w:Hide() end)
    w.verify = Button(w, "Verify guild", 140, 27, function() GC:VerifyGuildMembers(); GC:RefreshCharacters() end)
    w.verify:SetPoint("TOPRIGHT", -50, -27)
    Hint(w.verify, "Verify membership", "Request the full guild roster, temporarily including offline members. Two complete checks at least five seconds apart are required before marking an absent character inactive. The previous offline filter is restored after the check.")
    w.search = CreateFrame("EditBox", nil, w)
    w.search:SetSize(430, 26); w.search:SetPoint("TOPLEFT", 25, -85)
    Box(w.search); w.search:SetFontObject(GameFontHighlightSmall)
    w.search:SetAutoFocus(false); w.search:SetMaxLetters(100); w.search:SetTextInsets(9, 9, 2, 2)
    w.search:SetScript("OnTextChanged", function() w.offset = 0; GC:RefreshCharacters() end)
    w.search:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    w.search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    w.searchHint = SingleLine(Label(w.search, "Search character or profession...", 10, 9, -8, 408, C.muted), 13)
    w.summary = SingleLine(Label(w, "", 10, 475, -93, 440, C.muted), 14)
    w.pinsFirst = CreateFrame("Button", nil, w)
    w.pinsFirst:SetSize(118, 24); w.pinsFirst:SetPoint("TOPLEFT", 937, -86)
    w.pinsFirst.check = CreateFrame("CheckButton", nil, w.pinsFirst, "UICheckButtonTemplate")
    w.pinsFirst.check:SetSize(22, 22); w.pinsFirst.check:SetPoint("LEFT", 0, 0); w.pinsFirst.check:EnableMouse(false)
    SingleLine(Label(w.pinsFirst, "Pins first", 11, 27, -6, 90, C.accent), 14)
    w.pinsFirst:SetScript("OnClick", function() GC.db.characterPinsFirst = GC.db.characterPinsFirst == false; w.offset = 0; GC:RefreshCharacters() end)
    Hint(w.pinsFirst, "Pinned characters", "Keep pinned characters first, then apply the selected sort within each group. Turn this off to sort everyone together. Your choice is saved.")
    w.headers = {}
    for _, column in ipairs({ {"name", "Character", 10, 136}, {"status", "Status", 156, 155},
        {"professions", "Professions", 321, 266}, {"version", "Version", 597, 116}, {"checked", "Roster check", 723, 140} }) do
        local field, title = column[1], column[2]
        local header = Button(w, "", column[4], 26, function() GC:SetCharacterSort(field) end)
        header:SetPoint("TOPLEFT", 25 + column[3], -120)
        header.text:SetText(title); header.text:SetWidth(column[4] - 25)
        header.text:ClearAllPoints(); header.text:SetPoint("LEFT", 6, 0); header.text:SetJustifyH("LEFT")
        header.arrow = SingleLine(Label(header, "", 11, column[4] - 16, -7, 12, C.accent), 14)
        Hint(header, "Sort by " .. title:lower(), "Click to sort; click again to reverse. Unknown versions and missing roster dates stay last within each pin group. Sorting is saved.")
        w.headers[field] = header
    end
    SingleLine(Label(w, "Actions", 11, 900, -127, 124, C.muted), 15)
    w.scrollbar = CreateFrame("Slider", "GuildCraftCharacterScrollBar", w)
    w.scrollbar:SetSize(16, 402); w.scrollbar:SetPoint("TOPLEFT", 1043, -174)
    w.scrollbar:SetOrientation("VERTICAL"); w.scrollbar:SetValueStep(1); Box(w.scrollbar)
    w.scrollbar:SetThumbTexture("Interface\\Buttons\\UI-ScrollBar-Knob")
    w.scrollbar:GetThumbTexture():SetSize(20, 28)
    w.scrollbar:SetScript("OnValueChanged", function(_, value)
        if w.refreshing then return end
        local offset = math.max(0, math.min(w.maxOffset or 0, math.floor(value + 0.5)))
        if offset ~= w.offset then w.offset = offset; GC:RefreshCharacters() end
    end)
    w.scrollbar:EnableMouseWheel(true); w.scrollbar:SetScript("OnMouseWheel", Wheel)
    w.scrollUp = Button(w, "^", 24, 20, function() GC:ScrollCharacters(-1) end)
    w.scrollUp:SetPoint("TOPLEFT", 1039, -151)
    w.scrollDown = Button(w, "v", 24, 20, function() GC:ScrollCharacters(1) end)
    w.scrollDown:SetPoint("TOPLEFT", 1039, -579)
    w.rows = {}
    for i = 1, CHARACTER_ROWS do
        local row = Panel(w, 25, -151 - (i - 1) * CHARACTER_ROW_STEP, 1010, 60)
        Box(row, i % 2 == 0 and {0.10, 0.09, 0.075, 1} or {0.065, 0.06, 0.05, 1})
        row.guildCraftCharacterRow = true
        row.name = SingleLine(Label(row, "", 12, 10, -8, 136, C.accent), 17)
        row.pinMarker = SingleLine(Label(row, "", 9, 10, -29, 136, C.muted), 12)
        row.state = Label(row, "", 10, 156, -9, 155, C.muted); row.state:SetHeight(42)
        row.professions = Label(row, "", 11, 321, -8, 266); row.professions:SetHeight(46)
        row.checked = Label(row, "", 10, 723, -9, 140, C.muted); row.checked:SetHeight(42)
        row.version = Label(row, "", 9, 597, -9, 116, {0.6, 0.6, 0.6}); row.version:SetHeight(42)
        for _, label in ipairs({row.state, row.professions, row.checked, row.version}) do
            label:SetWordWrap(true); label:SetNonSpaceWrap(true); label:SetJustifyV("TOP")
        end
        row.pin = Button(row, "Pin", 124, 22, function() if row.entry then GC:ToggleMemberPin(row.entry.name) end end)
        row.pin:SetPoint("TOPLEFT", 875, -6)
        Hint(row.pin, "Keep a bookmark", "Pin this character. Pins appear first when Pins first is checked. A pin does not bypass guild verification or show a non-member in recipe results.")
        row.hide = Button(row, "Hide locally", 124, 22, function()
            if not row.entry then return end
            if row.entry.state.hidden then GC:SetMemberHidden(row.entry.name, false)
            else w.pendingHide = { name = row.entry.name, context = GC.contextKey }; GC:RefreshCharacters() end
        end)
        row.hide:SetPoint("TOPLEFT", 875, -32)
        row:EnableMouse(true)
        row:SetScript("OnEnter", function() GC:ShowCharacterTooltip(row) end)
        row:SetScript("OnLeave", function() if GC.hoverCharacterRow == row then GC.hoverCharacterRow, GC.hoverCharacterKey = nil, nil end; GameTooltip:Hide() end)
        for _, target in ipairs({row, row.pin, row.hide}) do target:EnableMouseWheel(true); target:SetScript("OnMouseWheel", Wheel) end
        w.rows[i] = row
    end
    w.confirmText = SingleLine(Label(w, "", 11, 25, -620, 690), 16)
    w.confirm = Button(w, "Hide character", 160, 26, function() GC:ConfirmHideCharacter() end)
    w.confirm:SetPoint("TOPLEFT", 735, -613)
    w.cancel = Button(w, "Cancel", 150, 26, function() w.pendingHide = nil; GC:RefreshCharacters() end)
    w.cancel:SetPoint("TOPLEFT", 905, -613)
    w.page = Label(w, "", 11, 25, -653, 1030, C.muted); w.page:SetJustifyH("CENTER")
    w.note = SingleLine(Label(w, "", 10, 25, -680, 1030, C.muted), 15)
end

function GC:ToggleCharacters()
    if not self.charactersWindow then self:BuildCharacters()
    elseif self.charactersWindow:IsShown() then self.charactersWindow:Hide(); return end
    self.charactersWindow:Show(); self:RefreshCharacters()
    if GuildRoster then GuildRoster() end
end
