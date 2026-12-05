# AcidEase mobile app — design (pilot build, "Option A")

Date: 2026-12-05
Source of truth for the look: Chapter 2, Figures 7–10 (8 phone mockups). Brand: Chapter 3 (logo, colors, fonts).

## 1. Intent and why

The team's business plan (Chapters 1–5) proposes AcidEase, an on-device acid reflux companion. I am assigned to build the
app. The mockups in Chapter 2 are the agreed UI; the app must reproduce them exactly and make every screen actually work,
so it can be demoed and used in the 4-week, 30-user pilot that Chapters 3–5 require before launch.

## 2. Goals

- Reproduce the 8 mockup screens exactly: layout, colors, fonts, sizes, copy, mascot images, bottom nav.
  - Welcome, Home (Today), Log a meal, Lito chat (Ask), Red-flag warning, Patterns, Report, Me (privacy settings).
- Every control works, with data stored only on the phone (SQLite).
- Lito is scripted (rule-based), not a real language model, but behaves like the mockup: follow-up question that screens
  for warning signs, a personalised suggestion built from the user's own log, source line, "can't diagnose" line, and the
  two action links.
- Red-flag safety layer: English, Filipino and Taglish keywords → the red warning screen, never tips.
- Doctor report can be saved as a PDF and shared.

## 3. Non-goals (this build)

- Real on-device LLM (Option B, after the pilot).
- AcidEase Plus payments / Google Play billing, free-tier chat limits, clinic licences.
- iPhone build (same code can produce it later), Filipino-language screens, voice input (mic icon shows "coming soon").
- Accounts, servers, analytics, any network calls except opening maps / phone dialer / share sheet.

## 4. Anti-goals (failure even if it "works")

- Lito diagnosing, naming a disease as the user's condition, or suggesting medicine or doses.
- Any health data leaving the phone.
- Screens that look "inspired by" the mockups instead of matching them.
- A red-flag message that gets a normal tip instead of the warning screen.

## 5. Constraints

- Android first; must run on 4 GB RAM budget phones (Galaxy A07 class). Works fully offline.
- Brand tokens (Chapter 3): Litmus Cobalt #2457D6, Deep Ink #101A2C, Alert Red #D92B25, Signal Orange #F28A25,
  Mild Yellow #F6C21B, Calm Green #49B05A. "Strong" step = #E8572A (sampled from mockup). Indicator strip also uses teal,
  light blue and violet as in the logo. Fonts: Bricolage Grotesque ExtraBold (headings, big numbers), Figtree (everything
  else), bundled as assets.
- Indicator colors always mean symptom level (green calm → red severe); red is never decoration.

## 6. Approaches considered

| Approach | Trade-off | Decision |
|---|---|---|
| **Flutter** | One codebase for Android now and iPhone later; precise pixel control; already installed (3.44, Android SDK, JDK 21). | **Chosen** (builder's call; user left the "how" to us) |
| Kotlin + Jetpack Compose | Native Android, but iPhone would be a rewrite — contradicts the Year-5 iPhone milestone. | Rejected |
| React Native / Expo | Workable, but exact custom drawing (strip, calendar, bars) is more effort; nothing set up. | Rejected |

Scope option chosen by the user: **A — working app with scripted Lito** (not B, real on-device model).

## 7. Screens and behaviour

Bottom nav (Today, Patterns, Ask, Report, Me) on all tab screens; the active tab is bold ink with a small 5-color
indicator strip above it, as in the mockups. Real system status bar (not drawn).

1. **Welcome** (first launch only). Exact mockup. "Get started" → one short screen asking "What should Lito call you?"
   (builder's call; needed for "Good evening, Ana") → Home.
2. **Home / Today.** Yellow header whose color follows today's reading (Calm green, Mild yellow, Medium orange, Strong,
   Severe red); mascot image swaps to match. "Today's reading" = highest symptom severity logged today (Calm if none).
   Sub-line: "One symptom so far: heartburn at 3:40 PM." / "No symptoms so far." Triangle marker sits on the current
   level. "Finish dinner by" = bedtime − 2½ h; bedtime defaults to 11:00 PM and is set in Me (dinner reminder time).
   Four log buttons (Meal, Symptom, Sleep, Stress). "Today" timeline lists entries with a color bar (gray for meals,
   level color for symptoms). Greeting changes with time of day.
3. **Log a meal** (exact mockup). Tabs Breakfast/Lunch/Dinner/Snack (default by clock). Food tiles: Fried chicken, Rice,
   Softdrink, Coffee, Sinigang, plus "Something else?" (opens a text field; custom foods are remembered as new tiles).
   Selected tiles get the thick ink border and check badge. Portion segmented control. "How did you feel afterward?"
   5-color scale (optional; if picked, also logs a symptom entry). "Step 1 of 3" (builder's call): 1 = meal,
   2 = "Any symptom?" quick pick (skippable), 3 = saved confirmation with Lito. Symptom, Sleep and Stress logs are new
   screens built in the same style (no mockups exist): symptom picker (heartburn, sour taste, regurgitation, throat
   tightness, chest discomfort, cough, plus user-added) with the 5-color scale; sleep hours + "lay down within 2 h of
   eating"; stress 1–5.
4. **Ask / Lito chat** (exact mockup). Header avatar + "Runs on this phone. No internet needed." Ink user bubbles, light
   gray Lito bubbles. Scripted engine:
   - Every message first goes through the red-flag check → warning screen if hit.
   - Recognises symptom words (EN/FIL/Taglish). For a new symptom, asks the screening follow-up shown in the mockup.
   - After the answer, builds the "That matches your log" card from the pattern engine: the dot row (bad nights with
     vs without the trigger), the "Try this week" tip from a fixed, ACG-2022-based tip list, the source/disclaimer line,
     and links "Track <symptom>" (adds it to the symptom list) and "See the N nights" (opens Patterns filtered).
   - Unknown input → asks a clarifying question; never guesses a condition.
   - Chat history saved on the phone.
5. **Red-flag warning** (exact mockup). Red screen, worried red Lito. Lead text quotes what triggered it; "What worried
   me" lists one plain line per flag. Black call box → dials 911. "Find a clinic" → maps search for gastroenterologist
   near me. "Doctor report" → Report tab. Flags: painful/hard swallowing, repeated vomiting, vomiting blood, black or
   bloody stools, chest pain, trouble breathing, unintended weight loss, choking at night.
6. **Patterns** (exact mockup). Big red number "13 of 28 days had heartburn" from the last 28 days. 7×4 calendar colored
   by each day's worst level (gray = none). "What came before symptoms" bars: Dinner after 9 PM, Fried or fatty meal,
   Coffee on an empty stomach, Under 6 hours of sleep, plus soft drinks / large portion / high stress when they qualify;
   "x of y" = symptom within 24 h after the trigger / times the trigger happened; top 4 shown, bar color by strength.
   Lito tip names the strongest pattern and always says "A pattern is not proof". "Sample data" label shows only while
   demo data is loaded.
7. **Report** (exact mockup). Last 30 days: days with heartburn, nights with symptoms, days antacid used (antacid is a
   checkbox on the symptom log), strongest pattern, "In the patient's words" (latest user-described symptom), warning
   signs asked about with Yes/No from the user's answers. "Save as PDF" renders the same summary as a one-page A4 PDF;
   "Share" opens the Android share sheet with that PDF.
8. **Me / privacy** (exact mockup). Work offline (on, informational), Send data to the cloud (off; there is no cloud, the
   switch explains that), Dinner reminder (local notification at the chosen time; tapping the row changes the time and
   bedtime), Space used bar, "Delete all my data" with confirmation → wipes the database and returns to Welcome.

**Demo data.** On first launch the app offers "Load sample data" so every screen looks like the mockups (Ana, 13 of 28
days, 6 of 8 dinners after 9 PM, etc.). Deleting data removes it. Real entries are never mixed with sample labels.

## 8. Structure (builder's guide)

- Flutter project `acidease/` in the project folder; package id `ph.acidease.app`.
- Packages: sqflite, path_provider, pdf, printing or share_plus, url_launcher, flutter_local_notifications, intl.
- Layers: `data/` (SQLite repo, models: Entry{meal|symptom|sleep|stress}, ChatMessage, Settings),
  `logic/` (reading, pattern engine, red-flag detector, Lito script engine, report builder — pure Dart, unit tested),
  `ui/` (one file per screen + shared widgets: IndicatorStrip, LevelScale, BottomNav, Tile, Toggle).
- Assets: mascot images and food images cropped from the Chapter 2 mockups at their native resolution, placed on the exact
  sampled background colors so edges are invisible; fonts in `assets/fonts`.

## 9. Testing / done means

- Unit tests: red-flag detector (EN/FIL/Taglish positives and safe negatives), pattern counts on the sample data match the
  mockup numbers, today's reading, report numbers.
- Run on an Android emulator; screenshot each of the 8 screens with sample data and compare side by side with the
  mockups; fix differences.
- `flutter analyze` clean; debug APK builds.

## 10. Builder's calls (flagged for review)

Name prompt after Get started; meaning of "Step 1 of 3"; designs for Symptom/Sleep/Stress logs; default bedtime 11 PM;
which trigger bars exist; sample-data offer; mic = coming soon.

## 11. Decided by the user

- Me screen shows **true figures**: same layout, but copy says Lito is the pilot version running on the phone, and the
  space bar shows real app size and real log size instead of "Model 512 MB".
- Design approved 2026-12-05. Framing: a **working prototype** — every screen functional, not production-hardened.
