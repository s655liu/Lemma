# Lemma — Native iOS (SwiftUI + WidgetKit)

Native iOS 17+ implementation of **Lemma** (*Lock Screen Math*) following the **Chalk & Ledger** design system in [DESIGN.md](../DESIGN.md).

## Structure

- `Shared/` — Compiled into both `LemmaApp` and `LemmaWidget` targets:
  - `DesignTokens.swift` — Warm archival paper, carbon ink, signal vermilion accent, and OLED tokens.
  - `MathModels.swift` — `EducationLevel`, `DiagramSpec`, `MathProblem`, `MistakeEntry`, `UserPreferences`, `LemmaState`.
  - `MathEvaluator.swift` — Equivalence checker + native SwiftUI typesetter for superscripts, subscripts, integrals, and stacked vertical fractions (`MathRichText`).
  - `ProblemRepository.swift` — Loads the shared JSON problem banks (`../src/data/problems/*.json`) with Swift procedural fallback drills.
  - `DiagramCanvasView.swift` — Reusable SwiftUI parametric vector diagrams (right triangle, parabola/line, circle sector, parallel lines & transversal, coordinate triangle).
  - `AppGroupStore.swift` — Shared App Group (`group.com.lemma.app`) persistence and `WidgetCenter` timeline reloads.
- `LemmaApp/` (`LemmaApp` target) — Main iOS 17+ SwiftUI application (4-step Onboarding, Study Ledger Home, Practice Drills, Mistake Bank, Settings, Lock Screen Rich Notifications via `NotificationScheduler.swift`, deep linking `lemma://`).
- `LemmaWidget/` (`LemmaWidget` target) — iOS 17+ `WidgetKit` extension supporting `.accessoryRectangular`, `.accessoryInline` (text-only glanceable routing), `.systemSmall`, `.systemMedium`, and `.systemLarge` (full diagram + 2×2 interactive options) with `AppIntent` actions, Quiet Hours (22:00–07:00), and Paused state.
- `project.yml` — [XcodeGen](https://github.com/yonaskolb/XcodeGen) manifest wiring both targets, App Groups, and shared JSON resources.

## Building & Running on iPhone (macOS + Xcode 15+)

### Option A: One-command project generation (Recommended)

```bash
brew install xcodegen
cd ios
xcodegen generate
open Lemma.xcodeproj
```

1. In Xcode, select your **Apple Development Team** under **Signing & Capabilities** for both `LemmaApp` and `LemmaWidget`.
2. Verify the App Group `group.com.lemma.app` is checked on both targets (if using a free personal Apple ID, change the bundle ID prefix and App Group ID to a unique reverse-domain string in `project.yml`, `AppGroupStore.swift`, and both `.entitlements` files).
3. Connect your iPhone (with Developer Mode enabled) or pick an iOS 17+ Simulator and press **⌘R**.
4. Lock your iPhone → long-press Lock Screen → **Customize → Add Widgets → Lemma**.

### Option B: Manual Xcode setup (without XcodeGen)

1. Create a new iOS App project (`Lemma`, SwiftUI, iOS 17+) and add a **Widget Extension** target (`LemmaWidget`).
2. Add the **App Groups** capability (`group.com.lemma.app`) to both targets.
3. Add `LemmaApp/` to the App target, `LemmaWidget/` to the Widget target, and both `Shared/` + `../src/data/problems/*.json` to **both** targets.
