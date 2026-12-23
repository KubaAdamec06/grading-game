# Grading Game — project guide

A relaxed first-person incremental game: a teacher at a desk grades a finite pile of student
tests until the school year ends. Full design: `DESIGN.md` (read it before planning).

## Tech
- **Godot 4** (latest stable 4.x), **GDScript**. 3D, first-person camera, simple physics.
- Exports: Web (for itch.io) and Windows.
- Placeholder art: Godot primitives (BoxMesh, CylinderMesh, Label3D) until the loop is fun.
- Tests: **GUT** addon in `addons/gut/`. Run headless:
  `godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit`
  (if `godot` is not on PATH, ask the user for the path to the Godot executable).

## Structure
- `scenes/` — `.tscn` scenes (desk, room, test paper, UI)
- `scripts/` — node scripts (player, interaction, UI)
- `scripts/logic/` — pure game logic with NO node/scene access (test generation, grading and
  scoring, coffee and ink meters, upgrades, events, progress). Extends `RefCounted`, so GUT can test it.
- `scripts/logic/config.gd` — ALL balance numbers (points, prices, drain rates, ink per mark,
  pile size, event frequency). No magic numbers elsewhere.
- `tests/` — GUT tests for `scripts/logic/`

## Game design (MVP)
- First person at a desk: ungraded pile on the left, graded pile on the right. No time limit, no fail state.
- Pick up a test (≈5 questions with student answers), mark each answer ✓ or ✗, write the final
  grade on top (must match the number of correct answers), put it on the right pile.
- Points: perfect test = full points, each wrong mark costs some, a wrong final grade costs a lot.
- Math tests: no key, mental math (2+2 at first, harder later).
- Multiple-choice quizzes: pull the key out of the drawer and compare.
- Coffee meter drains; when low, the pen line gets shaky, the eyelids droop and the view blurs (marking never pauses). Walk to the coffee machine to refill.
- Pen ink: each mark uses ink; refill or swap the pen when empty.
- Finite pile (≈500 tests, in config); grading the last one shows an ending stats screen.

Later (after MVP): upgrades shop (coffee, stamps, keys, pens, Quick Maffs), colleague's advanced
class event, bribes (fun only, no gameplay effect), ending scene. See `DESIGN.md`.

## Language
All in-game text in English for now; keep strings in one place so they can be translated later.

## Workflow — ALWAYS follow this
Build the game in small milestones (one feature at a time). For each milestone:
1. Implement the feature and add/update GUT tests for the logic.
2. Run the tests headless and fix failures.
3. Ask the **code-reviewer** subagent to review the changes.
4. Fix every bug and important issue it reports, re-run tests.
5. Repeat review → fix until it reports no serious issues (max 3 rounds), then summarize what changed
   and tell the user what to try in the editor (press F5).
6. Commit the milestone to git (one commit per milestone) and push it if a remote is set.
   In the same commit, move the "Next milestone" line at the top of MILESTONES.md (and the
   "(NEXT)" tag) to the following milestone, and update "Current status" below: the user
   clears the conversation before every milestone, so those are what the next session reads.

## Current status (handoff, 2026-12-18)
- Milestones 1–55 are done, committed and pushed (last: "Milestone 55: release packaging").
  All 707 tests passed at the M55 commit.
- M56 in short: F ("eat") also drinks from the mug in hand (`DeskState.drink_in_hand`, food first);
  every drink plays a sip (`main._start_sip`, `DeskJuice.sip_lift`). `HeldPaper` cuts every line to
  the sheet. `PaperPlanes` (logic: when, flight, points) shown by `PaperPlane`; the optional save key is
  "planes_caught". Perfect tests: `StarBurst`, `StreakBanner` at Config.STREAK_MILESTONES, class hop.
- The suite is quick in parts: run 8 Godot processes at once, each with some of the test files
  (-gtest=a,b,c) and its own APPDATA folder, so their user:// test saves don't collide (~30 s).
- M55 in short: the game is called **Teachers Duty** (the user's choice, spelled so). The
  user folder stays "Godot/app_userdata/Grading Game" (project.godot custom_user_dir_name) on
  purpose so old saves load: don't "fix" it. Music is ~112 kbps .ogg (ffmpeg, installed via
  winget as Gyan.FFmpeg). Release builds: `"$G" --headless --export-release "Web"
  build/web/index.html` and `... "Windows" build/windows/TeachersDuty.exe`; build/store/ has
  the store GIF and zips (build/ is gitignored). (M46 was test-only: saving works in the browser.)
- M48 in short: first lesson 135 s (`LessonClock.length_of()`), spelling at 5%, a one-time
  "you can afford an upgrade, the catalog is in your cabinet" note at a bell
  (`DeskState.take_shop_note()`, optional save key "shop_note_done").
- M49 in short: `Seasons` (logic) maps graded/total to the term (wall calendars, `WallCalendar`)
  and a smoothly blended seasonal light; main's `_show_season()` (from `_refresh()`) sets the
  Sun, the ambient colour (only a light tint) and `School.show_season()` (calendars, and the
  window view: `WindowView.paint_layers` paints three 96x36 layers that
  shaders/window_view.gdshader puts at depths behind the glass, for parallax). Nothing saved.
- M50 in short: recurring students Vincent (doodles), Gus (absurd answers), Archie (a bribe and
  a story note every time): `TestGenerator.Recurring`, `recurring_for_index`, `_add_running_gag`;
  `StudentTest.recurring`, `doodles`, `bribe_note`. Tests that check ordinary papers skip Gus's.
- M51 in short: the result note names the wrong marks and the right grade
  (`Scoring.Result.wrong_questions`, `right_grade`; `TextFormat.wrong_questions_text`).
- M52 in short: `DeskJuice` curves; a filed paper flies (`FlyingPaper`) onto the graded pile,
  slaps and bounces it; stamps shake the paper and pop an `InkRing`; STAMP_BIG from
  `Config.STAMP_BIG_STREAK`.
- M53 in short: `AnnualReview.text(stats_of(desk))` is the stats screen's subtitle (a title and
  a reason; rules in `RULE_ORDER`, thresholds Config REVIEW_*).
- M54 in short: `StudentLooks` (looks from the seed, faces), `SchoolProps` (blackboard chalk,
  posters, plants; shared materials), `CoffeeMachine`, `DeskLamp`. Nothing saved.
- M44 in short: BribeItems (`scripts/logic/bribe_items.gd`, Place DESK/HAND/WORLD) and
  BribeProps (`scripts/bribe_props.gd`, node "LooseBribes" in main). A bribe falls out onto the
  desk when its test is picked up (`bribe_pocketed` now means "fell out", name kept for old
  saves). E takes it, puts it down on a surface or stashes it in the open drawer; F (rebindable
  "eat") eats food (Config.BRIBE_FOOD_KINDS). The save keys "bribes" and "bribes_eaten" are optional.
- Known, not M44: when the pen is out of ink, the red "Out of ink!" note and the bottom hint line
  can overlap while marking.

## Next steps
- Every planned milestone (1–55) is done. Ask the user what comes next (e.g. publishing on
  itch.io, playtest feedback). Never commit NEXT_PROMPT.md or POLISH_PLAN.md (they are in
  .git/info/exclude).

## Working notes
- Godot: `/c/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64_console.exe` (call it `$G`).
  Tests: `"$G" --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit`; one file with
  `-gtest=res://tests/x.gd`. After adding new class_name scripts run `"$G" --headless --import`.
- Screenshots: copy a script into the project as `_shot_tmp.gd`, run
  `"$G" --path . -s res://_shot_tmp.gd --write-movie <dir>/frame.png --fixed-fps 30 --quit-after N`,
  then delete `_shot_tmp.gd` and its `.uid`. Old shot scripts lived in a temp scratchpad that
  may be gone: write a new one (instance scenes/main.tscn, call `start_game()`, set state, aim
  with `Player.look_toward(yaw, pitch)`, not `camera.look_at`).
- Tests that need the main scene's player files safe: main uses TEST_SAVE_PATH /
  TEST_SETTINGS_PATH when it isn't the root scene.
- Sounds and music are CC0 from OpenGameArt (assets/LICENSES.md). Ask before downloading anything.
- Export templates 4.8.stable (Web no-threads, Windows x86_64) are installed for this app in
  %APPDATA%/Godot/export_templates/4.8.stable; the verified .tpz is in
  C:/Users/Kubik/Downloads/godot-4.8-templates/. Web build:
  `"$G" --headless --export-debug "Web" build/web/index.html` (build/ is gitignored), served by
  a small static server (Node; no Python on this machine), tested in the built-in browser. Its
  pane can't capture the mouse, so the game pauses itself: the pause menu still works.
- After each milestone: summarize, tell the user what to try with F5, then stop and wait.
