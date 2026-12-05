# SDD ledger — plan: docs/superpowers/plans/2026-12-05-acidease-app.md

Progress log for the AcidEase working prototype. Newest entries at the bottom. Every agent working on the app appends here.

Pre-flight: Tasks 3–4 consume Task 2's `Entry`/`Settings`; Tasks 5–8 consume `AppState` (Task 5) and logic (3–4). No conflicts found.

Ruling: no git repo and no commits — the folder is not a git repository and the user has not asked for commits; ledger lives here instead of `.superpowers/sdd/` — cost if wrong: no history to diff; run `git init` if wanted.
Ruling: `readme/` (project root) holds all agent-facing context and this ledger, per the user's request — cost if wrong: none.

Task 1: Ruling: images cut from the mockups with three modes (opaque for single-background mascots, whiten + multiply blend for light-background images, yellow key for the home mascot) — plain color keying deleted eyes/body — cost if wrong: slight edge mismatch, re-run `acidease/tool/crop_assets.mjs`.
Task 1: Ruling: fonts are the Google Fonts variable TTFs; weights set via `fontVariations` — cost if wrong: none.
Task 1: Ruling: Android namespace stays `ph.acidease.acidease`, applicationId is `ph.acidease.app` — cost if wrong: none.
Task 2: complete (tests: flutter test test/repo_test.dart → 4/4 passed). Sample data moved to Task 3 where its numbers are asserted.
Task 3: Ruling: sample calendar differs from Figure 9 by one cell — the yellow on week 2 Sunday moved to today (week 4 Saturday) so Home ("Mild, heartburn at 3:40 PM") and Patterns agree and the count stays 13 — cost if wrong: one cell looks different from the mockup.
Task 3: Ruling: "followed" = a symptom (level ≥ 1) within 24 h after the habit; "late dinner" = any meal at 21:00 or later; "coffee, empty stomach" = the day's first meal is only coffee — cost if wrong: different counts on real data, logic is in lib/logic/patterns.dart.
Task 3: complete (tests: flutter test test/logic_test.dart → 13/13 passed)
Task 4: complete (tests: flutter test → 26/26 passed). Ruling: the PDF uses the built-in Helvetica font, not the brand fonts — the pdf package does not handle variable TTFs reliably — cost if wrong: PDF looks plainer than the screen.
Task 5: complete. Ruling: shared widgets merged into lib/ui/widgets/common.dart and lib/ui/widgets/log_parts.dart instead of one file per widget — fewer files, same interfaces — cost if wrong: none.
Task 6: complete (Today, Log a meal 3 steps, Log symptom/sleep/stress). Ruling: Name screen added between Welcome and Today (not in mockups) to ask the name and offer sample data — cost if wrong: one extra screen.
Task 7: complete (Ask, Warning). Ruling: "Track <symptom>" logs a Mild symptom now with the user's words and adds it to the symptom list — cost if wrong: one extra entry per tap.
Task 8: complete (Patterns, Report, Me). Ruling: Me "Space used" reads real sizes via a MethodChannel in MainActivity.kt (APK + splits for "App", the whole app data dir for "Your data") — cost if wrong: figures differ slightly from Android Settings.
Task 8: Ruling: Save as PDF writes to the app's external files dir (Android/data/ph.acidease.app/files) and offers Share in the snackbar — no storage permission needed — cost if wrong: the file is not in Downloads.
Task 9: tests: flutter test → 55/55 passed (widget_smoke_test loads the real fonts; overflows found and fixed in Today (Material ancestor) and meal tabs (negative margin → FullBleed)).
Task 9: Ruling: build setup bumped — compileSdk 37, AGP 9.1.0, Gradle 9.3.1, and an SDK junction platforms/android-37 → android-37.0 (outside the project) — required by flutter_local_notifications 23 / androidx.core 1.19 — cost if wrong: remove the junction and reinstall platform 37.
Task 9: emulator run (AcidEase_Phone, Android, 1080x2400). Fixed from screenshots, each with a failing test first:
  - IndicatorStrip, Today level bar, Me space bar and Patterns bars drew at 0 height (ColoredBox in a loose-height Row/Stack) — indicator_strip_test, "real height", "colored fill" RED→GREEN.
  - Ruling: windows (Patterns 28 days, Report 30 days, calendar) end at midnight tonight, not at "now" — in the morning the sample's 3:40 PM heartburn was counted on Today but not Patterns (12 vs 13) — cost if wrong: an entry timed later today counts early. Test "windows count whole calendar days".
  - Meal follow-up symptom time = meal + 30 min, never later than now — test "never in the future".
  - Long level words (Medium/Strong/Severe) scale down beside Lito; long names ellipsized on Today — test "very long name".
  - Me shows "App" (APK) and "Your log" (database file) per spec §11; total = app + app data. Ask scrolls to the newest message. Report PDF snackbar no longer persists (Flutter makes action snackbars persist by default).
  - Launcher icon (and Android splash) now Lito's head instead of the Flutter logo.
Task 9: verified on device — onboarding with sample data, all 5 tabs, meal 3-step flow, warning-sign chat → Warning screen, Save as PDF (5 KB, one page, pulled and read), dinner reminder alarm at 8:30 PM, Delete all → Welcome with the alarm cancelled.
Task 9: complete (tests: flutter test → 61/61 passed; flutter analyze → no issues; flutter build apk --debug → built). Screenshots: docs/screenshots/fig7..fig10 (mockup beside app) and app-*.png.
Final review: self-review (no subagent tool). No Critical/Important findings left open.
Final: minor (deferred): "Track throat tightness" adds a new entry on every tap (no "already tracked" state).
Final: minor (deferred): after an app restart, "Track …" uses the symptom name as the own words (the chat summary is kept in memory only).
Final: minor (deferred): Save as PDF uses Android external app storage; on iOS it would show an error snackbar (Android-first prototype).
Final: minor (deferred): the Patterns tab icon is Lucide chart-no-axes-column; the mockup glyph has a base line.
Final: minor (deferred): fried chicken image has a small notch where the mockup's check badge was erased; launcher icon is upscaled from a 132 px crop.
Final: minor (deferred): debug APK only; no release signing or Play Store setup.
Change (user request, 2026-12-05): bottom tab bar is now a floating, see-through "frosted glass" pill (BottomNav in lib/ui/widgets/common.dart): inset 16 dp from the sides, 66 dp tall, radius 24, white at 72% over an 18 px backdrop blur, soft shadow; active tab = soft ink pill + bold ink label + small 5-color strip. Shell uses `extendBody: true`, so tab screens draw behind the bar and pad the end of their lists with `MediaQuery.paddingOf(context).bottom`.
  Ruling: this replaces the mockups' flat full-width bar (user request) — cost if wrong: revert BottomNav and extendBody.
  Tests: test/floating_nav_test.dart (inset/floating, blur + translucency, last item of Today/Report/Me reachable above the bar, Ask input above the bar) RED→GREEN; Me padding mutation-checked. Shared test setup moved to test/test_helpers.dart. Suite 67/67, analyze clean, verified on the emulator.
  Note: docs/screenshots/ comparison sheets still show the old flat bar.
Change (user request, 2026-12-05): Today header is interactive. Lito is now drawn in code (Chapter 3 logo style, lib/ui/widgets/lito_mood.dart) instead of the 3D picture, so his face follows the reading:
  Calm open grin + sparkles (hops), Mild smile (bobs), Medium flat mouth + brows (sways), Strong frown + sweat (shivers), Severe worried brows + tears + sweat (shakes). Faces blend over 650 ms when the reading changes; he blinks; eyes follow a finger dragged on him.
  Tap Lito: squish-and-jump (happy ^^ eyes at Calm/Mild, a flinch at Strong/Severe) + speech bubble with a self-care line (litoLine in lib/logic/lito_mood.dart, cycles per tap, hides after 5 s). When the reading changes after logging, Lito comments by himself.
  Tap a level on the bar: Lito previews that face for 3 s with what the level means (levelMeaning); outlined marker + underlined label; the reading itself never changes.
  Ruling: drawn Lito replaces the 3D lito_mild/lito_worried images on Today (user chose "drawn Lito, real faces") — cost if wrong: flatter look than the mockup; the 3D images are still in assets/img.
  Ruling: Shell pauses hidden tabs with TickerMode, so Lito does not animate (or drain battery) off-screen; the system "remove animations" setting stops his idle loop and blinking.
  Tests: test/lito_mood_test.dart (8: faces per level, blending, motions, lines never name a medicine/condition), test/today_header_test.dart (3), floating_nav_test "hidden tabs are paused" — all RED→GREEN. Suite 79/79, analyze clean, verified on the emulator.
Change (user request, 2026-12-05): "all of the tabs are ai slops… make it all interactive and visually appealing". User chose "Playful and alive" and "Free to redesign" (keep brand colors, fonts, Lito and every feature). All five tabs redesigned; see SCREENS.md for each.
  New pure logic lib/logic/insights.dart (loggingStreak, followedFlags, entriesOn, experiment days, reportDays, quickReplies, patternMood) + redFlagFor() in red_flags.dart + Settings.experimentKey/experimentStart. Shared widgets lib/ui/widgets/playful.dart.
  Ruling: Today's long-press-to-delete dialog became swipe-left with Undo — cost if wrong: an accidental swipe deletes (Undo covers it for ~4 s).
  Ruling: Ask holds Lito's reply ~750 ms behind a typing indicator (UI only; the reply is already saved) — cost if wrong: slightly slower chat.
  Ruling: the experiment's daily "kept/broke" uses the same habit rules as triggers(); a past day with nothing logged counts as "no log", not kept.
  Ruling: answering "Yes" to a warning sign on the Report saves it and always opens the Warning screen (rule: warning signs → Warning screen).
  Ruling: Me header is solid cobalt (not a gradient) so the lito_lock picture, drawn on cobalt, blends in.
  Tests: insights_test (13) and playful_tabs_test (10) RED→GREEN; updated tests that assumed the old layouts (Me space bar → storage ring, Patterns "13" now read from the count-up since dates show in the calendar, floating-nav last-item scroll, paused-tabs test now counts several Litos). Suite 102/102, analyze clean, every tab and sheet checked on the emulator.
  Note: docs/screenshots/ comparison sheets still show the earlier mockup-exact look.
Change (user request, 2026-12-05): "enhance more of the ui/ux… more visually appealing". Second polish pass on the screens the tab redesign did not reach.
  Log screens (shared parts in log_parts.dart, so all four change together): each has its own color through the `LogAccent` InheritedWidget (Meal orange, Symptom red, Sleep violet, Stress teal; the meal's "Saved!" step green). Gradient rounded header with bubbles, icon tile, step dots. LevelPicker shows a still drawn Lito (`LitoStill`) wearing each level's face; the picked tile pops. Segmented has a sliding thumb; chips, switch rows and buttons squish (Bouncy) and take the screen color. PrimaryButton/OutlineButtonAE squish with a colored shadow.
  Meal: meal-type pills with icons, food tiles with an orange check badge, dashed "Something else?" tile, "Saved!" step with a pop-in check, a meal summary card and Lito's tip bubble. Sleep: night-sky card with stars and a moon that grows from crescent to full with the hours, plus a "Short night / Okay night / Well rested" pill. Stress: teal tip card.
  Welcome: gradient hero (flat cobalt in the lower half so the lito_wave picture has no visible box), Lito bobs, "on-device" pill, lines and icon bullets rise in one by one. Name: Lito says "Hi! I'm Lito." and then "Nice to meet you, <name>!" while you type; sample data is a SwitchRow. Warning: gradient hero with a pulsing alert badge, each worry on its own red card, 911 card squishes; wording and actions unchanged.
  Global: every pushed screen fades in while rising a little (theme pageTransitionsTheme, `_RiseTransition` in theme.dart). `AeImage(soft: true)` fades a picture's edges (used for Report's lito_clipboard and Me's lito_lock).
  Ruling: the Warning screen gets motion only from the badge pulse and entrances, with no playful colors or Lito tips, so it stays serious — cost if wrong: looks plainer than the other screens.
  Ruling: GridView/ListView inside log screens set `padding: EdgeInsets.zero`; otherwise they add the status-bar inset and leave a gap — cost if wrong: none.
  Tests: test/log_polish_test.dart (6: color per log screen, Lito faces in LevelPicker, Save button squishes, Welcome reveals, Warning cards + 911 Bouncy, Name greeting) RED→GREEN. Suite 108/108, analyze clean, Welcome/Name/Meal (3 steps)/Symptom/Sleep/Report/Me checked on the emulator.
Change (user request, 2026-12-05): "remove all of the sample data". User chose "remove from the app" (not just clearing the emulator).
  Removed: the Name screen's "Load sample data" switch (replaced by "Your log starts empty and stays on this phone."), AppState.loadSample, Settings.sampleData, and the "Sample data" pills on Patterns and Report (Report now shows "For <name>" whenever a name is set). lib/data/sample_data.dart moved to test/sample_data.dart as a fixture; tests seed it with seedSample() in test_helpers.dart, so the mockup-number checks still run.
  Ruling: old installs that already loaded the sample keep those entries until "Delete all my data"; there is no migration because the app was never released — cost if wrong: a tester's phone still shows demo entries (Me → Delete all my data clears them).
  Emulator: app data cleared and setup redone with no sample; Today opens empty (Calm, 0 logged).
  Tests: test/no_sample_test.dart RED→GREEN. Suite 109/109, analyze clean.
Check (user request, 2026-12-05): restarted the emulator and checked every tab with an empty log. Found and fixed:
  - Me "Space used": the ring's total (287 MB) included 96 MB of other app files (caches, debug engine assets) that no row listed, so App + Your log did not add up. Added `StorageSizes.files` (data − log) as an "App files" row and a light-blue donut segment.
  - Patterns with nothing logged said "A calm month. Keep doing what you're doing!" under a red 0. Now: "Nothing logged yet. Log your meals and symptoms and I will watch the month for you." and the 0 is green (red only when > 0).
  - Today's empty "Your day" card (lito_wave) and Patterns' empty tip (lito_think) showed the 3D picture as a hard-edged square. Both now use the drawn LitoStill.
  Ruling: "App files" is shown rather than hidden so the figures stay true (earlier user decision: real sizes) — cost if wrong: one more row.
  Note: `adb emu kill` lost app data written shortly before the kill (setup had to be redone); a normal force-stop keeps it. Shut the emulator down from its own window if the data matters.
  Tests: no_sample_test.dart +3 (empty Patterns wording, empty states use LitoStill, storage parts add up) RED→GREEN. Suite 112/112, analyze clean.
Change (user request, 2026-12-05): "the design doesn't look like the original where it has hands and feet… update also the mascot in the Report tab and Me tab as well as the other tabs". The drawn Lito (lito_mood.dart) now has arms with white ball hands and two blue oval feet with a ground shadow, like the 3D renders, plus a faint white rim so he stands out on cobalt. New options: `LitoPose { rest, wave }` (right arm waves) and `LitoProp { none, clipboard, lock }` (right hand holds the prop). A happy tap throws both arms up.
  Every 3D mascot picture was replaced by the drawn Lito: Welcome (waving), Report (clipboard), Me (lock, tap for privacy lines), Warning (level 3, worried, sweating), Stress tip card, Ask chat avatar. `LitoAvatar` (common.dart) was removed because nothing uses it. The lito_*.png assets stay in assets/ but are unused; only the food pictures are still shown.
  Ruling: Lito is drawn in code everywhere instead of mixing 3D pictures with the drawn version, so one character animates and reacts the same on every screen — cost if wrong: less detailed than the renders (no 3D shading).
  Ruling: the Welcome Lito is 0.44 × screen width (not 0.5) so his sparkle doesn't cover the subtitle — cost if wrong: a slightly smaller hero.
  Tests: test/lito_body_test.dart (pixel checks: white hand and blue foot are drawn; Welcome waves, Report holds the clipboard, Me holds the lock, Warning is level ≥ 3; no lito_* AeImage left) RED→GREEN. floating_nav "hidden tabs are paused" now expects one ticking Lito on Me. Suite 114/114, analyze clean. Welcome, Name, Today, Report, Me, Ask and Warning checked on the emulator.
Fix (user request, 2026-12-06): the Warning lead repeated itself ("You said you vomited blood and you vomited.") because "vomited blood" also matched the plain vomiting sign. detectRedFlags() now drops the plain 'vomit' hit whenever 'blood_vomit' is found, so the lead reads "You said you vomited blood." and "What worried me" shows only "Vomiting blood needs emergency care now." Same for English and Tagalog ("nagsuka ng dugo").
  Ruling: drop the plain sign rather than only rewording the lead — the blood sign is the more serious one and already sends the user to the Warning screen — cost if wrong: "vomited blood and vomited again three times" shows only the blood card.
  Tests: test/warning_lead_test.dart (3: blood vomiting is one sign, lead doesn't repeat, plain vomiting still works next to other signs) RED→GREEN. Suite 117/117, analyze clean, checked on the emulator via Ask.
