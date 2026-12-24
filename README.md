# Lemma — Lock Screen Math

A bite-sized math trainer for iPhone that surfaces focused problems on your Lock Screen, Home Screen widgets, and expandable Rich Notifications—with a full Chalk & Ledger interactive simulator for desktop and mobile web testing.

---

## Key Features

- **Smart iPhone Surface Routing**:
  - **Lock Screen Widgets (`.accessoryRectangular` & `.accessoryInline`)**: Automatically filtered to crisp, glanceable text-only math problems with 1-tap `AppIntent` interactions.
  - **Home Screen Widgets (`.systemSmall`, `.systemMedium`, `.systemLarge`)**: Full-width parametric vector diagrams and 2×2 interactive option grids.
  - **Expandable Lock Screen Rich Notifications**: Offscreen-rendered PNG diagram attachments with quick-answer actions directly on the Lock Screen.
- **Typographic Math Typesetting**:
  - Renders true superscripts, subscripts, nested exponents, scaled integrals, and stacked vertical fractions (numerator over denominator) across both React and native SwiftUI.
- **Parametric Vector Diagrams**:
  - Reusable renderers for right triangles, parabola/line bounded areas, circular sectors, parallel lines & transversals, and coordinate triangles shared by web and SwiftUI.
- **4-Step Onboarding & Full Settings**:
  - Education Level (Foundations, High School [Default], University), Curriculum Track (SAT/ACT, IB Math AA/AI, AP Calculus, AMC/AIME, University Calculus, Linear Algebra, Discrete Math, Putnam/IMC), Topics, Refresh Cadence (`3h`, `6h`, `12h`, `24h`), Lock Screen Display toggle, Daily Reminders, and Quiet Hours (`22:00 – 07:00`).
- **Chalk & Ledger Design System**:
  - Documented in [DESIGN.md](DESIGN.md): warm archival paper workspace paired with an anodized obsidian OLED keyguard surface.

---

## Project Structure

```text
├── DESIGN.md                        # Chalk & Ledger Design System Spec
├── APP_STORE_CHECKLIST.md           # Pre-Submission & Apple Review Checklist
├── GEMINI.md                        # Architecture & Product Decisions
├── ios/                             # Native iOS 17+ SwiftUI + WidgetKit Project
│   ├── project.yml                  # XcodeGen Manifest (LemmaApp + LemmaWidget)
│   ├── Shared/                      # Models, MathTypesetter, DiagramCanvasView, AppGroupStore
│   ├── LemmaApp/                    # Main SwiftUI App (LemmaApp target + NotificationScheduler)
│   └── LemmaWidget/                 # WidgetKit Extension + iOS 17 AppIntents
└── src/                             # React 19 + Vite Interactive Simulator
    ├── components/                  # LockScreen Studio, MainApp, OnboardingFlow, DiagramRenderer
    ├── data/problems/               # Curated JSON Banks (SAT, IB, University, Competitions)
    ├── engine/proceduralEngine.js   # Hybrid Static + Procedural Queue Generator
    ├── store/appStore.js            # Local Persistence (lemma_app_state_v1)
    ├── utils/mathEvaluator.js       # Equivalence Checker + Fraction/Script Typesetter
    └── styles/index.css             # Chalk & Ledger Stylesheet
```

---

## Quick Start (Web Simulator)

```bash
npm install
npm run dev
```

Open `http://localhost:5173` in your browser to test Lock Screen Studio (`Lock Screen`, `Rich Alert`, `Home Widget`), Practice Drills, Mistake Bank, and Settings. See [ios/README.md](ios/README.md) for XcodeGen instructions on macOS.
