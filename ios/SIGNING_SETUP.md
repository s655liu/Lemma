# Apple Developer Portal & GitHub Actions Signing Setup (Windows → TestFlight)

This guide walks you from zero to automated macOS builds and TestFlight uploads without needing a local Mac.

---

## Step 0 — Verify Compilation Today (No Apple Developer Account Needed)

Push this repository to GitHub and open **Actions → iOS Build Verification (Unsigned)** ([ios-ci.yml](../.github/workflows/ios-ci.yml)).

- Runs on `macos-15` with Xcode and `xcodegen`.
- Compiles both `LemmaApp` and `LemmaWidget` for iOS Simulator (`CODE_SIGNING_ALLOWED=NO`).
- Verifies that `Assets.car`, both `PrivacyInfo.xcprivacy` manifests, and all 5 JSON problem banks are bundled inside the compiled `.app` and `.appex`.

---

## Step 1 — Enroll in the Apple Developer Program

1. Enroll at [developer.apple.com/programs](https://developer.apple.com/programs/) ($99/year, Individual or Organization).
2. Once approved, note your 10-character **Team ID** under **Membership details** (e.g., `A1B2C3D4E5`).

---

## Step 2 — Choose Your Reverse-Domain Bundle ID & Configure the Repo

Pick a unique reverse-domain Bundle ID you control (for example, `com.yourdomain.lemma`). Run one command from the repository root on Windows:

```powershell
node scripts/configure-ios-identifiers.mjs --bundle-id com.yourdomain.lemma --team-id A1B2C3D4E5
# Or shorthand:
npm run ios:configure com.yourdomain.lemma A1B2C3D4E5
```

This atomically updates all 6 iOS configuration files:
- `ios/project.yml` (`bundleIdPrefix`, `LemmaApp` & `LemmaWidget` Bundle IDs, `DEVELOPMENT_TEAM`)
- `ios/Shared/AppGroupStore.swift` (`appGroupID`)
- `ios/LemmaApp/LemmaApp.entitlements` (`com.apple.security.application-groups`)
- `ios/LemmaWidget/LemmaWidget.entitlements` (`com.apple.security.application-groups`)
- `ios/LemmaApp/Info.plist` (`CFBundleURLName`)
- `ios/ExportOptions.plist` (`teamID`)

You can preview changes safely first with `--dry-run`.

---

## Step 3 — Register Identifiers in the Apple Developer Portal

Open [developer.apple.com/account/resources/identifiers/list](https://developer.apple.com/account/resources/identifiers/list):

### 3.1 Register the App Group
1. Click **+** → **App Groups** → **Continue**.
2. Description: `Lemma Shared Container`
3. Identifier: `group.com.yourdomain.lemma` (must match `appGroupID` exactly).
4. Click **Register**.

### 3.2 Register the Main App Bundle ID
1. Click **+** → **App IDs** → **App** → **Continue**.
2. Description: `Lemma`
3. Bundle ID (Explicit): `com.yourdomain.lemma`
4. Capabilities: check **App Groups** → click **Configure** → select `group.com.yourdomain.lemma`.
5. Click **Register**.

### 3.3 Register the Widget Extension Bundle ID
1. Click **+** → **App IDs** → **App** → **Continue**.
2. Description: `Lemma Widget`
3. Bundle ID (Explicit): `com.yourdomain.lemma.LemmaWidget`
4. Capabilities: check **App Groups** → click **Configure** → select `group.com.yourdomain.lemma`.
5. Click **Register**.

### 3.4 Create the App Record in App Store Connect
1. Open [appstoreconnect.apple.com](https://appstoreconnect.apple.com) → **Apps** → **+** → **New App**.
2. Platform: **iOS**, Name: `Lemma — Lock Screen Math`, Primary Language: English (U.S.), Bundle ID: `com.yourdomain.lemma`, SKU: `lemma-ios-v1`.

---

## Step 4 — Create an App Store Connect API Key (Cloud Signing)

1. In App Store Connect, go to **Users and Access → Integrations → App Store Connect API → Team Keys**.
2. Click **+** (`Generate API Key`):
   - Name: `GitHub Actions CI`
   - Access: **Admin** (required for cloud-managed certificate & provisioning profile updates).
3. Copy the **Issuer ID** (UUID at top of page) and the new **Key ID** (10 characters).
4. Download the `AuthKey_<KEY_ID>.p8` file (Apple only lets you download it once).
5. On Windows PowerShell, base64-encode the `.p8` file so you can paste it into GitHub Secrets:

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes(".\AuthKey_YOURKEYID.p8")) | Set-Clipboard
```

---

## Step 5 — Add GitHub Repository Secrets

In your GitHub repository, open **Settings → Secrets and variables → Actions → Repository secrets** and add:

| Secret Name | Value |
|---|---|
| `APPLE_TEAM_ID` | Your 10-character Apple Developer Team ID |
| `ASC_KEY_ID` | App Store Connect API Key ID |
| `ASC_ISSUER_ID` | App Store Connect API Issuer UUID |
| `ASC_KEY_P8_BASE64` | Base64-encoded contents of `AuthKey_<ID>.p8` |

*(Optional)* If you prefer importing a pinned Distribution Certificate instead of pure cloud signing, also add `DIST_CERT_P12_BASE64` and `DIST_CERT_PASSWORD`.

*(Optional)* If you kept placeholder `com.lemma.app` in git and want CI to substitute your real Bundle ID only during release builds, add a Repository Variable (under **Variables** tab) named `IOS_BUNDLE_ID` set to `com.yourdomain.lemma`.

---

## Step 6 — Trigger Your First TestFlight Upload

1. Open GitHub **Actions → iOS Release & TestFlight Upload** ([ios-testflight.yml](../.github/workflows/ios-testflight.yml)).
2. Click **Run workflow** (leave `build_number` blank to auto-increment using the GitHub run number).
3. Wait ~5–8 minutes. Once green, the signed build appears in **App Store Connect → TestFlight** ready to install on your iPhone via the TestFlight app.
