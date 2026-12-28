local GC = GuildCraft
GC.updateURL = "https://github.com/Genz-2/GuildCraft/releases/latest"
GC.releaseNotes = "Character professions show specializations in Characters, crafters, personal views and searches. Reports sync separately without changing recipe compatibility."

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

local function ClientVersion(value)
    if type(value) ~= "string" or #value > 32 then return false end
    if Stable(value) then return true end
    local base, build = value:match("^(%d+%.%d+%.%d+)%-test%.(%d+)$")
    local number = tonumber(build)
    return base and Stable(base) and number and number > 0 and number <= 999999 and tostring(number) == build
end

function GC:RememberClientVersion(name, version)
    if not self.store or not name or name == "" or not ClientVersion(version) then return end
    self.store.clientVersions = self.store.clientVersions or {}
    self.store.clientVersions[name] = { version = version, seenAt = time() }
    self.sessionClientVersions = self.sessionClientVersions or {}
    self.sessionClientVersions[name] = version
end

function GC:ClientVersionInfo(name)
    if name == self.player then return self.version, false end
    local info = self.store and self.store.clientVersions and self.store.clientVersions[name]
    if type(info) ~= "table" or not ClientVersion(info.version) then return end
    local current = self.sessionClientVersions and self.sessionClientVersions[name] == info.version and self:IsOnline(name)
    return info.version, not current, info.seenAt
end

function GC:AnnounceClientVersion()
    -- Own installed version, separate from V messages that relay the latest known release.
    self:RememberClientVersion(self.player, self.version)
    self:Queue(self:Fields("I", 1, self.version), "GUILD")
end

function GC:ReceiveClientVersion(fields, channel, sender)
    if channel ~= "GUILD" or #fields ~= 3 or fields[2] ~= "1" then return end
    self:RememberClientVersion(sender, fields[3])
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
        self:Print("|cffffff00Update available: " .. update.version .. "|r. Click the version at the bottom right of GuildCraft, or use /gc update.")
    end
end
