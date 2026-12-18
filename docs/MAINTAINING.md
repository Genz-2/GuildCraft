# Publishing updates

The addon files are at the repository root, so a Git clone named `GuildCraft` can be placed directly in `Interface/AddOns`.

Use a numbered **-test.N** suffix in both `Core.lua` and `GuildCraft.toc` for development builds, for example `0.6.0-test.1`. These builds keep recipe synchronization but do not announce or relay version updates. A tag such as `v0.6.0-test.1` publishes a GitHub prerelease without replacing the live download.

For a live release, use a plain version in both files, update `GuildCraft.releaseNotes` in `Versions.lua` (maximum 160 bytes, one plain-text line), and remove the development-branch download paragraph from README. Use the same plain version in the release filename and tag. Only plain versions can be advertised as updates. A live tag publishes to the usual latest-release download.

1. Change the version in `GuildCraft.toc` and `Core.lua` together.
2. Update `CHANGELOG.md` and `docs/RELEASE_NOTES.md`, including the ZIP filename.
3. Build the installable ZIP with `python tools/build_release.py`. Python is only needed for development.
4. Commit and push the development branch for a test build, or `main` for a live release.
5. Create and push a matching tag, for example `git tag v0.6.0-test.1` followed by `git push origin v0.6.0-test.1`.

The GitHub workflow prepares the package, checks that the tag matches the addon version, and publishes the installable ZIP plus its SHA-256 checksum. Packages use an explicit list of addon files and never include SavedVariables or account data. See [GitHub's release documentation](https://docs.github.com/en/repositories/releasing-projects-on-github/managing-releases-in-a-repository).

Use the new GitHub account when authenticating with `gh auth login --git-protocol https --web --scopes workflow`. SSH keys are optional. Repository-local Git identity settings keep commits separate from other accounts on the computer.
