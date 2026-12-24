# Lemma — Design System & Redesign Specification

## 1. Design Direction & Visual World

**Surface Mode:** Operate (interactive lock screen widget simulator, daily study ledger, practice drills, mistake review, and configuration).

**Visual World — "Chalk & Ledger" (Editorial Mathematical Instrument):**
Lemma replaces generic dark-mode SaaS cards, decorative blur panels, and emoji chrome with a tactile contrast between two physical surfaces:

1. **Study Ledger (App & Workbench):** Warm archival paper (`#F6F4EE`), recessed structural trays (`#ECE9E0`), and crisp elevated sheets (`#FBF9F5`) set in deep carbon ink (`#141413`). Hairline rules and disciplined spacing create the clarity of a printed mathematical monograph and precision drafting sheet.
2. **Anodized OLED Keyguard (Lock Screen Device):** A deep obsidian hardware frame (`#0B0C0E`) and widget surface (`#141619`) grounded inside the paper studio workbench. The light-paper / dark-OLED figure-ground separation makes the phone simulator read immediately as a physical device rather than another card on the page.

**One Bright Moment:** International Signal Vermilion (`#D94E28`, darkened to `#B83B1A` for small text on paper) is reserved strictly for active navigation indicators, live lockscreen status dots, primary focus rings, and hold-to-confirm progress—never decorative gradients, ambient glows, or multi-color badges.

---

## 2. Color Tokens

| Token | Value | Role | Contrast / Rule |
|---|---|---|---|
| `--surface-canvas` | `#F6F4EE` | Primary page & workbench background | Warm archival paper |
| `--surface-recessed` | `#ECE9E0` | Navigation tracks, diagram wells, secondary strips | Structural separation layer |
| `--surface-elevated` | `#FBF9F5` | Primary cards, practice sheets, settings panels | Crisp foreground sheet |
| `--ink-primary` | `#141413` | Primary headings, math prompts, active labels | > 15:1 on paper |
| `--ink-secondary` | `#57534E` | Supporting descriptions, metadata | > 6.2:1 on paper |
| `--ink-muted` | `#78716C` | Timestamps, secondary captions | ≥ 4.5:1 on paper |
| `--border-subtle` | `rgba(20, 20, 19, 0.11)` | Hairline structural dividers | 1px solid |
| `--border-strong` | `rgba(20, 20, 19, 0.24)` | Interactive hover borders, active controls | 1px solid |
| `--accent` | `#D94E28` | Active indicators, focus ring, live widget dot | Signal vermilion |
| `--accent-ink` | `#B83B1A` | Text/icon accent on paper surfaces | ≥ 4.9:1 on `#F6F4EE` |
| `--accent-soft` | `rgba(217, 78, 40, 0.10)` | Subtle active tint for selected controls | Low saturation |
| `--state-correct` | `#1E6B4B` | Correct answer ink & border | Paired with `#E7F3ED` wash |
| `--state-incorrect` | `#B42318` | Incorrect answer ink & border | Paired with `#FCECEB` wash |
| `--oled-bezel` | `#1E1F22` | Phone chassis bezel | Metallic rim highlight |
| `--oled-screen` | `#0B0C0E` | Phone lock screen OLED canvas | High contrast vs paper |
| `--oled-widget` | `#15181C` | WidgetKit rectangular card | Subtle 1px hairline border |
| `--oled-ink` | `#F4F4F0` | Primary lock screen text | > 14:1 on OLED |
| `--oled-muted` | `#A1A3A8` | Secondary lock screen metadata | > 6.5:1 on OLED |

---

## 3. Typography

All typefaces are commercial-safe (SIL Open Font License 1.1) and loaded via `<link rel="preconnect">` in `index.html` (no render-blocking CSS `@import`, no Inter).

| Role | Family | Weights | Usage |
|---|---|---|---|
| **UI & Reading** | `Manrope` | `400, 500, 600, 700` | Navigation, labels, prompts, options, settings, explanations |
| **Editorial Display** | `Instrument Serif` | `400` (regular & italic) | Page headers, onboarding titles, keyguard hero clock numerals |
| **Precision / Data** | `JetBrains Mono` | `400, 500, 600` | Tabular stats, cadence timers (`+12h`), queue indices (`01/10`), math answer inputs, keycap hints |

**Typographic Rules:**
- Fixed `rem` scale with tight Operate-mode steps (`0.75rem`, `0.8125rem`, `0.875rem`, `0.9375rem`, `1rem`, `1.25rem`, `1.75rem`, `2.25rem`).
- `font-variant-numeric: tabular-nums` on every counter, clock, streak, timeline offset, and problem index.
- Body/explanation measure constrained to `65–72ch`.
- Clean HTML `<sup>` superscript formatting with angle-bracket escaping (`<` / `>`) before DOMPurify sanitization.

---

## 4. Layout, Spacing & Architecture

- **4-Point Spacing Scale:** `4, 8, 12, 16, 20, 24, 32, 48px`. Tight grouping inside related controls, generous separation between regions.
- **Iconography:** Unified `lucide-react` strokes (`strokeWidth={1.75}`, `16–18px`). Zero raw emojis in UI chrome.
- **Persistent Top Shell:** Compact header bar containing:
  - Left: Geometric `∑` brand stamp + `Lemma` wordmark.
  - Center: Five-mode segmented navigation (`Lock Screen`, `Dashboard`, `Practice`, `Mistakes`, `Settings`) with sliding pill indicator.
  - Right: Live tabular streak and solved counter.
- **Screen Structures:**
  1. **Onboarding Flow (4 Steps):** Left-aligned archival setup sheet with crisp top progress bar, semantic `<button>` choice rows (Level → Track → Topics → Refresh Cadence), and Back / Continue footer. Preserves all preference flags on completion.
  2. **Lock Screen Studio (Default Post-Onboarding View):** Two-column workbench on desktop (stacked on mobile):
     - **Left/Primary:** Physical iOS 17+ phone frame with live clock, Dynamic Island status indicator, WidgetKit rectangular problem widget (multiple-choice 2×2 grid, open-ended math input with equivalence checking + reveal fallback, `currentColor` inline SVG diagram container, inline non-blocking result feedback, and clean Paused / Quiet Hours states), plus bottom unlock bar.
     - **Right Rail:** Live Simulator Controls — Lock Screen Display switch, Simulate Quiet Hours preview toggle, Next Problem trigger, active track summary, and clickable 48-hour scheduled timeline (`Now`, `+Nh`, `+2Nh`, `+3Nh`).
  3. **Dashboard:** Horizontal typographic KPI ledger (Streak, Solved, Mistake Queue, Refresh Cadence) separated by hairline dividers—replacing generic icon-box grids—above an asymmetric two-column layout: Active Track & Next Problem preview on the left, 48-hour Widget Queue schedule on the right.
  4. **Practice Drills:** Focused archival worksheet with Prev/Next navigation, keyboard shortcuts (`1–4` / `A–D` for multiple choice, `Enter` to submit/advance, `R` to reveal, `←`/`→` to step), real mathematical equivalence checking (`evaluateMathEquivalence`) for open-ended IB Math prompts alongside manual Reveal & Self-Grade, drafting-grid SVG diagram frame, and inline step-by-step derivation.
  5. **Mistake Bank:** Searchable, category-filterable review ledger with inline **Mark Mastered** actions (optimistic removal), comparison of submitted vs. correct answers, formatted derivations, and a **Hold-to-Confirm** clear-all action.
  6. **Settings:** Grouped preference rows with tactile toggle switches, segmented refresh cadence selector (`3h`, `6h`, `12h`, `24h`), Level & Curriculum Track pickers, and a **Hold-to-Confirm** setup reset control.

---

## 5. Tactile Micro-Interactions (`ui-craft`)

Three deliberate, state-driven interactions—all honoring `prefers-reduced-motion: reduce`:

1. **Tab Pill Glide:** The active navigation indicator slides across tabs using measured geometry (`translateX` + `width`) with a crisp exponential ease-out (`220ms cubic-bezier(0.22, 1, 0.36, 1)`).
2. **Toggle Squash:** Switch thumbs stretch horizontally (`width` expansion) while pressed/transitioning across the track, then snap back round at rest.
3. **Hold-to-Confirm:** Destructive/reset controls (Restart Onboarding, Clear Mistake Bank) fill a vermilion progress sweep over `950ms` while pointer or `Space`/`Enter` is held, and drain back smoothly (`220ms`) if released early—preventing accidental resets without blocking modal dialogs.

---

## 6. Accessibility, Responsive & Browser Surface Craft

- Semantic `<button>` elements for all interactive cards, tabs, switches (`role="switch"` + `aria-checked`), and options; zero clickable `<div>` controls.
- Distinct `:focus-visible` `2px` vermilion focus rings with `2px` offset, themed text selection (`rgba(217, 78, 40, 0.18)`), and clean scrollbars.
- Structural responsive layout: studio rail and dashboard split collapse smoothly to single-column below `900px`, and navigation wraps cleanly for mobile viewports (`375px+`).
- Reduced motion media query disables slide/squash travel in favor of crisp opacity/color transitions.
