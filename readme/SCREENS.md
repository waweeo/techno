# Screens

Mockups: Chapter 2, Figures 7–10 (8 screens). The file for each screen is under `acidease/lib/ui/screens/`.

| Screen | File | Mockup | Behaviour |
|---|---|---|---|
| Welcome | `welcome.dart` | Fig 7 left (polished) | Gradient cobalt hero (flat cobalt in the lower half), "on-device" pill, drawn Lito waving with sparkles; headline, subtitle and three icon bullets rise in one by one; "Get started" → Name screen |
| Name (extra) | `name_screen.dart` | none | Drawn Lito in a bubble says "Hi! I'm Lito.", then "Nice to meet you, <name>!" as you type. "What should Lito call you?", name field (cobalt when focused), "Your log starts empty and stays on this phone." (no sample data) |
| Today | `today.dart` | Fig 7 right (redesigned) | Rounded header colored by today's level with **interactive drawn Lito** (face/motion per level, tap for a tip, drag = eyes follow, tap a bar level to preview); Lito also thanks you after each new log. Streak pill + "N logged today". Cobalt **dinner card** with a countdown ring — tap opens the time wheel. Four bouncy colored log tiles (Meal, Symptom, Sleep, Stress). "Your day" timeline with a colored spine; **swipe left to delete, Undo** in the snackbar |
| Log a meal | `log_meal.dart` | Fig 8 left (restyled) | Orange screen. Step 1: meal-type pills with icons (default by clock), food tiles that pop with an orange check (+ "Something else?" adds a remembered custom food), portion, "How did you feel afterward?". Step 2 only if the feeling is Mild or worse: which symptom + antacid → logs a symptom 30 min after the meal. Step 3 (green "Saved!"): pop-in check, meal summary card, Lito's tip bubble |
| Log symptom / sleep / stress | `log_other.dart` | none (same style as Fig 8) | All log screens share a colored gradient header (Step x of 3 dots where relevant) and a level picker where each tile shows Lito with that level's face. Symptom (red): chips + "Other", level, antacid, own words (checked for warning signs → Warning screen). Sleep (violet): night-sky card with stars, a moon that grows with the hours, "Short night / Okay night / Well rested", slider, "lay down within 2 h of eating". Stress (teal): 5-level picker + tip card |
| Ask (Lito) | `ask.dart` | Fig 8 right (redesigned) | Header with a small drawn Lito (worried face while screening) and "Lito is typing…". Your message shows first, then bouncing typing dots (~750 ms), then Lito's reply sliding in. **Quick-reply chips** fit the stage (idle: I have heartburn / Sour taste at night / Give me tips; screening: Throat only. No to the rest. / Chest only… / Yes, one of those.). Card dots fill one by one; Track … and See the N nights are pill buttons. Mic = coming soon. Any warning sign → Warning screen |
| Warning | `warning.dart` | Fig 9 left (polished) | Red gradient hero with a pulsing alert badge and a worried drawn Lito (level 3, sweating), "See a doctor soon.", a lead sentence from what was said, "What worried me" as red cards, Call 911 card (squishes) (tel:), Find a clinic (geo: search), Doctor report (Report tab) |
| Patterns | `patterns.dart` | Fig 9 right (redesigned) | Mood card: count-up heartburn days in 28 + a drawn Lito whose face follows the month (patternMood: 0 Calm, ≤5 Mild, ≤13 Medium, ≤20 Strong, else Severe). Running **7-day test** card (violet): day bubbles kept/broke/no log/today/ahead, Stop/Finish. Calendar with dates, today outlined, future faded; **tap a day** → sheet with that day's entries. Trigger cards with animated bars: **tap to expand** → each occurrence (flame = symptom within a day, check = none) and **Try it for a week**. Lito tip on the strongest pattern |
| Report | `report.dart` | Fig 10 left (redesigned) | Header with the drawn Lito holding a clipboard. Summary card with color strip. Three tinted count-up stats — **tap one** → sheet listing those days (newest first, with the worst level). Strongest pattern and own words rows. Warning signs: **tap a row** → "Have you had this in the last 30 days?" No / Yes; Yes saves it and opens the Warning screen. Save as PDF and Share unchanged |
| Me | `me.dart` | Fig 10 right (redesigned) | Cobalt header: **"Hi, name" — tap to edit**; tap the drawn Lito holding a lock for privacy lines in a bubble. Privacy tiles (offline always on, cloud always off — toggles explain why), Dinner reminder tile (switch; tap = time wheel). Space used as an animated **donut** (App + App files + Your log, real sizes that add up to the total). Delete all my data → confirm → Welcome |

## Known differences from the mockups

- **All five tabs were redesigned** in a playful, interactive style (user request, 2026-12-05: "free to redesign"; brand colors, fonts, Lito and every feature kept). The layouts no longer match Figures 7–10, and `docs/screenshots/` still shows the earlier mockup-exact version.

- Log screens, Welcome, Name and Warning got a second polish pass (2026-12-05: "more visually appealing"). Every pushed screen fades in while rising slightly.

- Lito is drawn in code on every screen (Chapter 3 logo style, with arms, ball hands and feet like the 3D renders), not the 3D pictures (user requests, 2026-12-05). Welcome waves, Report holds a clipboard, Me holds a lock.

- Tab bar: a floating, translucent frosted-glass pill instead of the flat full-width bar (user request, 2026-12-05).

- Me: the subtitle reads "The pilot Lito runs fully on your phone…" and Space used shows real sizes (user decision).
- Patterns calendar: one sample cell moved so today matches the Home screen (see the PROGRESS ruling).
- The status bar is the real Android one.
- Me shows "App" (installed size), "App files" (other app data: caches, engine files) and "Your log" (database size) instead of "Model" and "Your log".
- Today: words longer than "Mild" shrink to fit beside Lito.

Screenshots of the app next to each mockup: `docs/screenshots/fig7-welcome-home.png` … `fig10-report-me.png`.
