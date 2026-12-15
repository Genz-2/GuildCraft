# Publishing updates

The addon files are at the repository root, so a Git clone named `GuildCraft` can be placed directly in `Interface/AddOns`.

1. Change the version in `GuildCraft.toc` and `Core.lua` together.
2. Update `CHANGELOG.md` and `docs/RELEASE_NOTES.md`, including the ZIP filename.
3. Build the installable ZIP with `python tools/build_release.py`. Python is only needed for development.
4. Commit the changes and push `main`.
5. Create and push a matching tag, for example `git tag v0.5.4` followed by `git push origin v0.5.4`.

The GitHub workflow prepares the package, checks that the tag matches the addon version, and publishes the installable ZIP plus its SHA-256 checksum. Packages use an explicit list of addon files and never include SavedVariables or account data. See [GitHub's release documentation](https://docs.github.com/en/repositories/releasing-projects-on-github/managing-releases-in-a-repository).

Use the new GitHub account when authenticating with `gh auth login --git-protocol https --web --scopes workflow`. SSH keys are optional. Repository-local Git identity settings keep commits separate from other accounts on the computer.
