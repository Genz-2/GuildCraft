local GC = GuildCraft
GC.updateURL = "https://github.com/Genz-2/GuildCraft/releases/latest"
GC.releaseNotes = "Compact recipe-options popup with categories, name/skill and ascending/descending choices; local update preview."

local function Stable(value)
    if type(value) ~= "string" or #value > 24 then return end
    local major, minor, patch = value:match("^(%d+)%.(%d+)%.(%d+)$")
    major, minor, patch = tonumber(major), tonumber(minor), tonumber(patch)
    if not major or major > 999 or minor > 999 or patch > 999 then return end
    if value ~= string.format("%d.%d.%d", major, minor, patch) then return end
    return major * 1000000 + minor * 1000 + patch
end

function GC:IsTestBuild()
    return not Stable(self.version)
end

function GC:ValidRelease(release)
    return type(release) == "table" and Stable(release.version) and type(release.notes) == "string"
        and #release.notes <= 160 and not release.notes:find("[%c|]")
end

function GC:InitializeVersions()
    if not self:ValidRelease(self.db.latestRelease) then self.db.latestRelease = nil end
    if not self:IsTestBuild() then
        local known = self.db.latestRelease
        if not known or Stable(self.version) >= Stable(known.version) then
            self.db.latestRelease = { version = self.version, notes = self.releaseNotes }
        end
    end
    self.versionNoticeAt = GetTime() + 6
end

function GC:AvailableUpdate()
    if self:IsTestBuild() then return end
    local release = self.db and self.db.latestRelease
    if self:ValidRelease(release) and Stable(release.version) > Stable(self.version) then return release end
end

function GC:DisplayUpdate()
    return self.updatePreview or self:AvailableUpdate()
end

function GC:PreviewUpdate(enabled)
    -- UI-only example: never saved in the release cache or sent to other players.
    if enabled then
        self.updatePreview = { version = "0.6.1", notes = "Example: improved recipe browsing and sorting options." }
        if not self.window then self:BuildUI() end
        self.window:Show()
        self:Print("[Preview] Update available: 0.6.1. Hover the version at the bottom right for changes; click to copy the download link. /gc updatepreview off ends this local example.")
    else
        self.updatePreview = nil
        self:Print("Update preview closed.")
    end
    if self.window then self:RefreshStatus() end
end

function GC:AnnounceVersion()
    -- Development builds neither announce themselves nor relay release notices.
    -- Recipe exchange still uses the unchanged GuildCraft2 protocol.
    if self:IsTestBuild() then return end
    local release = self.db.latestRelease
    if self:ValidRelease(release) then self:Queue(self:Fields("V", 1, release.version, release.notes), "GUILD") end
end

function GC:ReceiveVersion(fields, channel)
    if channel ~= "GUILD" or #fields ~= 4 or fields[2] ~= "1" then return end
    local release = { version = fields[3], notes = fields[4] }
    if not self:ValidRelease(release) then return end
    local known = self.db.latestRelease
    if not known or Stable(release.version) > Stable(known.version) then
        self.db.latestRelease = release
        self.versionNoticeAt = GetTime() + 2
        self:Changed()
    end
end

function GC:VersionTick(now)
    if not self.versionNoticeAt or now < self.versionNoticeAt then return end
    self.versionNoticeAt = nil
    local update = self:AvailableUpdate()
    self.versionNotified = self.versionNotified or {}
    if update and not self.versionNotified[update.version] then
        self.versionNotified[update.version] = true
        self:Print("Update available: " .. update.version .. ". Click the version at the bottom right of GuildCraft, or use /gc update.")
    end
end
