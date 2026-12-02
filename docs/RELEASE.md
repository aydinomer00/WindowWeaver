# Releasing WindowWeaver

WindowWeaver is distributed outside the Mac App Store as a Developer ID signed,
notarized DMG. The App Sandbox, which the Mac App Store requires, blocks the
Accessibility API that moves other apps' windows (see `AppStore/METADATA.md`).

## One-time setup

1. **Apple Developer Program** membership (paid) for team `HUA8TA8398`.
   Free accounts cannot create Developer ID certificates.
2. **Developer ID Application certificate**: Xcode → Settings → Accounts →
   select the team → Manage Certificates → `+` → *Developer ID Application*.
3. **Notarization credentials** stored in the keychain. Create an
   app-specific password at <https://account.apple.com> → Sign-In and Security →
   App-Specific Passwords, then run:

   ```sh
   xcrun notarytool store-credentials WindowWeaver \
       --apple-id <your Apple ID email> --team-id HUA8TA8398
   ```

   Paste the app-specific password when asked. It is stored in the keychain,
   never in the repo.

## Each release

1. Bump `MARKETING_VERSION` (and `CURRENT_PROJECT_VERSION`) in Xcode.
2. Run `scripts/release.sh`. It archives, exports with Developer ID, builds the
   DMG, notarizes, staples and checks it with Gatekeeper.
   `SKIP_NOTARIZE=1 scripts/release.sh` stops after signing.
3. Create a GitHub release tagged `v<version>` and upload
   `build/release/WindowWeaver-<version>.dmg`.
