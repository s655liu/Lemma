# App Store Connect Metadata — Lemma (iOS v1.0)

Use this copy when filling out the App Store Connect listing for **Lemma** (Section 5 of [APP_STORE_CHECKLIST.md](file:///C:/Users/s314l/OneDrive/Desktop/Projects/Lemma/APP_STORE_CHECKLIST.md)).

---

## 1. Hosting Legal URLs via GitHub Pages (One-Time Setup)

The static legal and support pages are already built in [docs/](file:///C:/Users/s314l/OneDrive/Desktop/Projects/Lemma/docs/):
- [docs/index.html](file:///C:/Users/s314l/OneDrive/Desktop/Projects/Lemma/docs/index.html)
- [docs/privacy.html](file:///C:/Users/s314l/OneDrive/Desktop/Projects/Lemma/docs/privacy.html)
- [docs/support.html](file:///C:/Users/s314l/OneDrive/Desktop/Projects/Lemma/docs/support.html)

To publish them live with HTTPS `200 OK` (free, zero login wall):
1. Open your GitHub repository → **Settings** → **Pages**.
2. Under **Build and deployment**, set **Source** to **Deploy from a branch**.
3. Select Branch **`main`** and folder **`/docs`**, then click **Save**.
4. Wait ~1–2 minutes and confirm both URLs load cleanly in a private browser window:
   - **Privacy Policy URL:** `https://s655liu.github.io/Lemma/privacy.html`
   - **Support URL:** `https://s655liu.github.io/Lemma/support.html`
   - **Marketing URL (optional):** `https://s655liu.github.io/Lemma/`

> These exact URLs are already wired into [SettingsView.swift](file:///C:/Users/s314l/OneDrive/Desktop/Projects/Lemma/ios/LemmaApp/Views/SettingsView.swift).

---

## 2. App Information

- **Name (max 30 chars):** `Lemma — Lock Screen Math` *(24 chars)* — or `Lemma` if trademark/App Store search shows no conflict.
- **Subtitle (max 30 chars):** `Daily Math Widgets & Drills` *(27 chars)*
- **Primary Category:** `Education`
- **Secondary Category:** `Productivity`
- **Age Rating:** `4+` (No objectionable content, no UGC, no web browser, no gambling)
- **Price:** `Free` (No In-App Purchases in v1.0)
- **Copyright:** `© 2026 Lemma` *(update to your legal name or entity name before submission)*

---

## 3. Promotional Text (max 170 chars)

> Practice SAT, IB, AP Calculus, University, and Competition math straight from your iPhone Lock Screen and Home Screen widgets—completely offline, with zero account required.

*(175 chars — shortened version below is 159 chars)*

```text
Practice SAT, IB, AP Calculus, University, and Competition math from your iPhone Lock Screen and Home Screen widgets—completely offline, no account required.
```

---

## 4. Description

```text
Lemma puts one focused math problem at a time on your iPhone Lock Screen and Home Screen—turning everyday phone glances into consistent math practice.

INTERACTIVE LOCK SCREEN & HOME SCREEN WIDGETS
• Answer multiple-choice problems or reveal answers directly on iOS 17+ Lock Screen widgets without unlocking your phone.
• Add Small, Medium, or Large Home Screen widgets for full parametric geometry and calculus diagrams alongside interactive choices.
• Tap any widget to jump straight to the full step-by-step worksheet inside the app.

CURATED & PROCEDURAL CURRICULA
Choose your education level, exam track, and focus topics:
• High School & Exams: SAT/ACT Math, IB Math (AA/AI), AP Calculus (AB/BC), and High School Competitions (AMC 8/10/12, AIME).
• University: Calculus, Linear Algebra, Discrete Math, and University Competitions (Putnam, IMC).
• Foundations: Procedural Mental Math, Arithmetic Shortcuts, Percentages, and Fractions drills.

BUILT FOR DAILY CONSISTENCY
• Flexible Refresh Cadence: Surface a new problem every 3h, 6h, 12h, or 24h—or tap Next anytime.
• Daily Rich Notifications: Optional daily problem reminders with crisp rendered diagrams and quick-answer buttons on the Lock Screen.
• Mistake Bank: Missed questions are logged automatically with explanations so you can search, filter by track, and mark problems mastered.
• Quiet Hours: Pause Lock Screen updates overnight (22:00–07:00) or pause display anytime with one tap.

PRIVATE & OFFLINE BY DESIGN
No login wall, no ads, and no analytics tracking. Your preferences, streaks, and Mistake Bank stay strictly on your device.
```

---

## 5. Keywords (max 100 chars, comma-separated, no spaces after commas)

```text
math,widget,lock screen,SAT,ACT,IB math,AP calculus,AMC,AIME,Putnam,linear algebra,study,flashcards
```
*(99 characters)*

---

## 6. App Privacy ("Nutrition Label")

In App Store Connect → **App Privacy**:
- **Do you or your third-party partners collect data from this app?** → Select **No, we do not collect data from this app**.
- Matches both [LemmaApp/PrivacyInfo.xcprivacy](file:///C:/Users/s314l/OneDrive/Desktop/Projects/Lemma/ios/LemmaApp/PrivacyInfo.xcprivacy) and [LemmaWidget/PrivacyInfo.xcprivacy](file:///C:/Users/s314l/OneDrive/Desktop/Projects/Lemma/ios/LemmaWidget/PrivacyInfo.xcprivacy) (`NSPrivacyTracking = false`, empty `NSPrivacyCollectedDataTypes`, `UserDefaults` reasons `CA92.1` & `1C8F.1`).

---

## 7. App Review Notes (Guideline 2.1)

Paste this directly into **App Review Information → Notes** in App Store Connect:

```text
No login or demo account is required—Lemma works immediately offline after completing the 4-step onboarding setup (Education Level → Track → Focus Topics → Refresh Cadence).

How to test interactive widgets:
1. Lock Screen widgets (.accessoryRectangular / .accessoryInline): Touch and hold the Lock Screen → Customize → Lock Screen → tap below the clock → add Lemma. Tap an answer choice, Reveal Answer, or Next directly on the Lock Screen (Lock Screen widgets intentionally filter to glanceable text-only problems).
2. Home Screen widgets (.systemSmall / .systemMedium / .systemLarge): Touch and hold the Home Screen → Edit → Add Widget → search Lemma. Medium and Large widgets display full vector diagrams and interactive answer buttons.
3. Daily Rich Notifications (with rendered diagram attachment): Open Settings → enable "Daily problem reminders" → tap "Send 5-second notification preview". Lock the device or wait 5 seconds, then press and hold the notification to view the expanded diagram and quick-answer actions.

All study state is stored locally on-device in the shared App Group container; no network calls, accounts, or In-App Purchases are included in v1.0.
```

---

## 8. Screenshot Capture Checklist (Once Xcode/TestFlight Build Is Live)

Capture real screenshots from the compiled iOS app (Guideline 2.3.3 — no mockups or unshipped features):
- [ ] **6.9" iPhone (1320 × 2868) / 6.7" iPhone (1290 × 2796)**:
  1. Home Study Ledger + OLED Lock Screen Widget Preview
  2. Practice Worksheet with a Vector Geometry/Calculus Diagram & Stacked Fractions
  3. Real iPhone Lock Screen showing the Lemma Rectangular Widget
  4. Real iPhone Home Screen showing the Large Diagram Widget
  5. Mistake Bank with Search & Category Filter
  6. Settings & Focus Topics
- [ ] **13" iPad (2064 × 2752)** *(required because `TARGETED_DEVICE_FAMILY: "1,2"` is Universal)*:
  1. Home Study Ledger (Portrait)
  2. Practice Worksheet with Diagram (Landscape or Portrait)
  3. Mistake Bank
