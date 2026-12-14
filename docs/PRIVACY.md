# SmartPassword privacy policy

*Last updated: 14 December 2026*

SmartPassword is a password manager that runs entirely on your own PC. It has no account, no server and no analytics.

## What SmartPassword stores

- **Your vault** (`.spv` file), in the place you choose. It is encrypted with a key derived from your master password (Argon2id + AES-GCM). Nobody, including the developer, can read it without that password.
- **A backup of the vault** (`.spv.bak`) next to it, encrypted the same way.
- **Preferences** (`settings.json`): the location of your last vault, the auto-lock time and the clipboard clearing time. No passwords.

All of this stays on your PC, or wherever you yourself choose to put the vault file, for example a OneDrive folder.

## What SmartPassword sends over the internet

- **Microsoft Store version:** nothing. Updates are delivered by the Microsoft Store.
- **Downloaded version (exe or installer from GitHub):** when **Søg efter opdateringer ved start** is on, one anonymous request to `api.github.com` at start-up, containing only the app name and version, to see whether a newer version exists. When you click **Opdater nu**, the new version is downloaded from GitHub. You can turn the check off on the start screen; the app then makes no network connections at all.

No vault content, passwords, usage data, crash reports or personal information is ever sent anywhere. GitHub's handling of the update request is covered by the [GitHub privacy statement](https://docs.github.com/site-policy/privacy-policies/github-general-privacy-statement).

## Clipboard

When you copy a password, SmartPassword clears the clipboard again after a short time (20 seconds by default) and asks Windows to keep it out of clipboard history and cloud clipboard sync.

## Contact

Questions about privacy: open an issue at <https://github.com/Frache/SmartPassword/issues>. Security problems: see [SECURITY.md](../SECURITY.md).
