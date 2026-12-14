# Publishing SmartPassword in the Microsoft Store

Maintainer notes. SmartPassword ships in two forms built from the same exe:

| | GitHub download (exe / installer) | Microsoft Store |
|---|---|---|
| File | `SmartPassword.exe`, `SmartPassword-Setup-<ver>.exe` | `SmartPassword-<ver>.msix` |
| Signed by | nobody (yet) | Microsoft, when the Store publishes it |
| Smart App Control | blocks it | allows it |
| Updates | built-in updater from GitHub | the Store; the built-in updater switches itself off (`Updater.IsStorePackage`) |

## One-time setup

1. **Developer account.** Sign up as an *individual* at <https://storedeveloper.microsoft.com>. It needs a Microsoft account and ID verification.
2. **Reserve the name.** In [Partner Center](https://partner.microsoft.com/dashboard/apps-and-games/overview): **Apps and games → New product → MSIX or PWA app**, and reserve **SmartPassword** (or the closest free name).
3. **Copy the identity.** Open the product → **Product management → Product identity**, and copy these into [`packaging/msix/store-identity.json`](../packaging/msix/store-identity.json):
   - `Package/Identity/Name` → `IdentityName`
   - `Package/Identity/Publisher` → `Publisher` (starts with `CN=`)
   - `Package/Properties/PublisherDisplayName` → `PublisherDisplayName`

   Commit the file. These values are public; they are not secrets.

## Each release

1. Push a tag `vX.Y.Z` as usual. The **Release** workflow attaches the exe and installer to the GitHub release and uploads the MSIX as the workflow artifact `SmartPassword-X.Y.Z-msix`.
   Or build locally: `.\packaging\build.ps1 -Version X.Y.Z` → `artifacts\SmartPassword-X.Y.Z.msix`.
2. Partner Center → SmartPassword → **Start submission** (or **Update** for later versions).
3. **Packages:** upload the `.msix`. Partner Center checks that the identity matches.
4. **First submission only**, fill in:
   - **Pricing and availability:** free, the markets you want.
   - **Properties:** category *Security* (or *Utilities & tools*), and the **privacy policy URL**:
     `https://github.com/Frache/SmartPassword/blob/main/docs/PRIVACY.md`
   - **Age ratings:** the questionnaire. No user-generated content or online interaction.
   - **Store listings (Danish, optionally English):** description, at least one screenshot (1366×768 or larger), search terms.
   - **Submission options → Restricted capabilities:** explain `runFullTrust`, for example: *"SmartPassword is a desktop (Win32/.NET) application packaged with MSIX; runFullTrust is required for any packaged desktop app."*
5. **Submit to the Store.** Certification usually takes 1–3 working days. Later updates are just a new package upload.

The Store version number is `X.Y.Z.0`. The Store requires the last part to be 0 and each new upload to be higher than the last.

## Testing the MSIX before upload (optional)

An unsigned MSIX cannot be installed directly. To try it locally, turn on **Settings → System → For developers → Developer Mode**, unpack the package and register it:

```powershell
& "<path to makeappx.exe>" unpack /p artifacts\SmartPassword-X.Y.Z.msix /d artifacts\msix-test
Add-AppxPackage -Register artifacts\msix-test\AppxManifest.xml
```

The start screen should then show *"opdateres via Microsoft Store"* next to the version, and no update check box. Remove it again with `Get-AppxPackage *SmartPassword* | Remove-AppxPackage`.
