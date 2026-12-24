# App Store Submission Checklist — Lemma (iOS v1.0)

Use this checklist to take the native iOS app in [ios/](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Lemma/ios/) from prototype to an approved Apple App Store release.

---

## 1. Content & Curriculum Completeness
- [x] **Complete JSON problem banks** so every track offered in onboarding has real, non-repetitive problems (264 curated problems across 5 JSON banks + all 7 Foundations procedural drill subjects):
  - [sat_math.json](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Lemma/src/data/problems/sat_math.json) — 58 problems (Heart of Algebra, Passport to Advanced Math, Problem Solving & Data Analysis, Geometry & Trigonometry)
  - [ib_math.json](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Lemma/src/data/problems/ib_math.json) — 56 open-ended problems (Algebra & Logarithms, Calculus & Optimization, Vectors & Complex Numbers, Trigonometry & Probability)
  - [ap_calculus.json](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Lemma/src/data/problems/ap_calculus.json) — 30 problems (Basic Derivatives, Limits & Continuity, Fundamental Theorem)
  - [uni_math.json](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Lemma/src/data/problems/uni_math.json) — 72 problems (24 University Calculus, 24 Linear Algebra, 24 Discrete Math)
  - [competition_math.json](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Lemma/src/data/problems/competition_math.json) — 48 problems (24 AMC/AIME, 24 Putnam/IMC)
- [x] **Verify every answer & explanation** (fixed `comp_hs_002` Inclusion-Exclusion arithmetic `33 + 19 - 6 = 46`, tightened `comp_uni_001` real-matrix determinant proof, aligned `ParallelTransversal` diagram acute angle `x°` arc/label on both Web & iOS, expanded stacked-fraction parsing for powers/Greek/functions, and verified all `acceptableAnswers` equivalence).
- [x] **Wire subject filtering** in [ProblemRepository.swift](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Lemma/ios/Shared/ProblemRepository.swift), [AppGroupStore.swift](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Lemma/ios/Shared/AppGroupStore.swift), [SettingsView.swift](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Lemma/ios/LemmaApp/Views/SettingsView.swift), and [proceduralEngine.js](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Lemma/src/engine/proceduralEngine.js) so onboarding & Settings focus topics filter queued problems accurately.

---

## 2. Mandatory iOS Bundle Assets & Manifests
Apple App Store Connect automatically rejects uploads missing these items:

- [x] **App Icon (`Assets.xcassets/AppIcon.appiconset`)**
  - Added flat `1024×1024` RGB opaque PNG (zero alpha channel) in [AppIcon-1024.png](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Lemma/ios/LemmaApp/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png) + `AccentColor` (`#D94E28`) and wired [Assets.xcassets](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Lemma/ios/LemmaApp/Assets.xcassets/Contents.json) into [project.yml](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Lemma/ios/project.yml) (`ASSETCATALOG_COMPILER_APPICON_NAME: AppIcon`).
- [x] **Privacy Manifest (`PrivacyInfo.xcprivacy`)**
  - Added [LemmaApp/PrivacyInfo.xcprivacy](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Lemma/ios/LemmaApp/PrivacyInfo.xcprivacy) and [LemmaWidget/PrivacyInfo.xcprivacy](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Lemma/ios/LemmaWidget/PrivacyInfo.xcprivacy) (bundled via [project.yml](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Lemma/ios/project.yml)) declaring `NSPrivacyTracking = false` and `NSPrivacyAccessedAPICategoryUserDefaults` with reasons `CA92.1` and `1C8F.1`.
- [x] **iPad Orientation / Device Family Alignment**
  - Kept Universal `TARGETED_DEVICE_FAMILY: "1,2"` in [project.yml](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Lemma/ios/project.yml) and added `UISupportedInterfaceOrientations~ipad` with all 4 orientations (including `UIInterfaceOrientationPortraitUpsideDown`) in [Info.plist](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Lemma/ios/LemmaApp/Info.plist).
- [x] **Export Compliance Key**
  - Added `<key>ITSAppUsesNonExemptEncryption</key><false/>` to [Info.plist](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Lemma/ios/LemmaApp/Info.plist).

---

## 3. Apple Developer Portal & Signing Setup
See [SIGNING_SETUP.md](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Lemma/ios/SIGNING_SETUP.md) for the step-by-step Windows → GitHub Actions → TestFlight walkthrough.

- [x] **Automated signing configs & GitHub Actions macOS pipelines prepared**
  - Parameterized `CFBundleShortVersionString` / `CFBundleVersion` (`$(MARKETING_VERSION)` / `$(CURRENT_PROJECT_VERSION)`) in both `Info.plist` files, added `CODE_SIGN_STYLE: Automatic` + `LemmaApp` scheme in [project.yml](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Lemma/ios/project.yml), and created [ExportOptions.plist](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Lemma/ios/ExportOptions.plist).
  - Created [configure-ios-identifiers.mjs](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Lemma/scripts/configure-ios-identifiers.mjs) (`npm run ios:configure`) to update Bundle IDs, App Group ID, URL Type Name, and Team ID atomically across all 6 iOS files.
  - Added unsigned CI check [ios-ci.yml](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Lemma/.github/workflows/ios-ci.yml) (works immediately before Apple Developer enrollment) and TestFlight release workflow [ios-testflight.yml](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Lemma/.github/workflows/ios-testflight.yml) (App Store Connect API Key cloud signing).
- [ ] Active **Apple Developer Program** membership ($99/year) — enroll at developer.apple.com/programs.
- [ ] Register unique **Bundle IDs** (`com.<yourdomain>.lemma` & `com.<yourdomain>.lemma.LemmaWidget`) and matching **App Group ID** (`group.com.<yourdomain>.lemma`) in Apple Developer Portal, then run `npm run ios:configure com.<yourdomain>.lemma <TEAM_ID>`.
- [ ] Create an **App Store Connect API Key** (`Admin` access) and add the 4 GitHub Secrets (`APPLE_TEAM_ID`, `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8_BASE64`) to trigger [ios-testflight.yml](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Lemma/.github/workflows/ios-testflight.yml).

---

## 4. First Real Compile & Device QA (macOS + Xcode 15+)
Because `ios/` was authored on Windows, run a full compile and real-device pass before submitting:

- [ ] Run `xcodegen generate` in `ios/` and achieve a clean Xcode Release archive with zero compiler errors.
- [ ] Test on a **physical iPhone (iOS 17+)** via Xcode or TestFlight:
  - [ ] 4-step onboarding flow completes and populates the queue immediately.
  - [ ] Lock Screen widgets (`.accessoryRectangular` and `.accessoryInline`) render cleanly, stay text-only, and respond to `AppIntent` taps (`SelectOptionIntent`, `ToggleRevealIntent`, `NextProblemIntent`, `ResumeWidgetIntent`).
  - [ ] Home Screen widgets (`.systemSmall`, `.systemMedium`, `.systemLarge`) render stacked fractions and parametric vector diagrams cleanly.
  - [ ] Daily Rich Notification expands on the Lock Screen with the rendered PNG diagram attachment and working `Choose A / B / C / D` actions.
  - [ ] Quiet Hours (22:00–07:00) and Display Pause states render cleanly.
  - [ ] Deep links (`lemma://practice?index=...`) open directly to the tapped problem.
  - [ ] Mistake Bank search, filter, Mark Mastered, and Hold-to-Confirm Clear All work reliably.
- [ ] Test on an **iPad Simulator or iPad device** (Apple tests iPhone apps on iPad under Guideline 2.4.1):
  - [ ] Zero clipped text, overlapping tabs, broken modals, or unreachable buttons in portrait and landscape.

---

## 5. Legal URLs & App Store Connect Metadata
See [APP_STORE_METADATA.md](file:///C:/Users/s314l/OneDrive/Desktop/Projects/Lemma/APP_STORE_METADATA.md) for ready-to-paste copy, GitHub Pages activation steps, and screenshot sizes.

- [x] **Static Privacy Policy & Support Pages built** in [docs/privacy.html](file:///C:/Users/s314l/OneDrive/Desktop/Projects/Lemma/docs/privacy.html), [docs/support.html](file:///C:/Users/s314l/OneDrive/Desktop/Projects/Lemma/docs/support.html), and [docs/index.html](file:///C:/Users/s314l/OneDrive/Desktop/Projects/Lemma/docs/index.html) (Chalk & Ledger design, zero login wall).
- [ ] **Publish Legal URLs live (Guidelines 1.5 & 5.1.1):** Enable GitHub Pages (`main` → `/docs`) in repo Settings → Pages and verify `200 OK` on `https://s655liu.github.io/Lemma/privacy.html` and `https://s655liu.github.io/Lemma/support.html`.
- [x] **In-app Legal Links & 5s Notification Preview:** Wired clickable Privacy Policy & Support `Link` rows, version info, and a 5-second Rich Notification preview button inside [SettingsView.swift](file:///C:/Users/s314l/OneDrive/Desktop/Projects/Lemma/ios/LemmaApp/Views/SettingsView.swift) + notification tap routing in [NotificationScheduler.swift](file:///C:/Users/s314l/OneDrive/Desktop/Projects/Lemma/ios/LemmaApp/NotificationScheduler.swift) & [LemmaApp.swift](file:///C:/Users/s314l/OneDrive/Desktop/Projects/Lemma/ios/LemmaApp/LemmaApp.swift).
- [x] **App Store Connect Metadata & App Review Notes drafted** in [APP_STORE_METADATA.md](file:///C:/Users/s314l/OneDrive/Desktop/Projects/Lemma/APP_STORE_METADATA.md) (description, ≤100-char keywords, "Data Not Collected" privacy label answers, and reviewer steps).
- [ ] **App Store Name & Subtitle Trademark Check:** Confirm `Lemma — Lock Screen Math` has no existing App Store or USPTO trademark conflict.
- [ ] **Screenshots (Guideline 2.3.3):** Capture real screenshots from the compiled iOS app (6.9" / 6.7" iPhone, plus 13" iPad since Universal) showing only live shipped UI—no mockups or unshipped features.

---

## 6. Apple Review 12-Point Compliance Audit

| # | Guideline | v1.0 Status | Notes / Action |
|---|---|---|---|
| 1 | No Stripe / external checkout for digital goods (3.1.1) | **PASS (N/A)** | Free v1. If adding Pro/subscriptions later, use **StoreKit IAP** only. |
| 2 | Working "Restore Purchases" (3.1.1) | **PASS (N/A)** | Required only once IAP/subscriptions are added. |
| 3 | Paid feature disclosure in screenshots (2.3 / 3.1.2) | **PASS (N/A)** | Required only once paid features exist. |
| 4 | Sign in with Apple alongside social login (4.8) | **PASS (N/A)** | No login in v1. Mandatory if adding Google/social auth in Phase 2. |
| 5 | In-app permanent Account Deletion (5.1.1(v)) | **PASS (N/A)** | No accounts in v1. Mandatory if adding Supabase Auth in Phase 2. |
| 6 | UGC Report / Block / Moderation (1.2) | **PASS (N/A)** | Curated content only; no user-generated posts or chat. |
| 7 | Genuine native value, not WebView wrapper (4.2) | **PASS** | Native SwiftUI + WidgetKit + `AppIntent` + Rich Notifications. |
| 8 | Bulletproof demo login (2.1) | **PASS** | Works immediately offline with zero login wall. |
| 9 | Zero "Coming soon" or dead controls (2.1) | **PASS** | Audited `ios/` — zero placeholders; hide any empty curriculum tracks before shipping. |
| 10 | Unbroken iPad layout (2.4.1) | **PENDING QA** | Uses `maxWidth: 720` layouts; verify on iPad Simulator in Xcode. |
| 11 | Accurate up-to-date screenshots (2.3.3) | **TODO** | Capture from final Xcode build. |
| 12 | Live Privacy Policy & Support URLs (1.5 / 5.1.1) | **IN PROGRESS** | Pages built in `docs/` & linked in `SettingsView.swift`; enable GitHub Pages to publish live `200 OK`. |
