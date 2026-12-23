# MVP milestones

Each milestone is small, tested, reviewed and committed on its own (see CLAUDE.md workflow).

**Next milestone: none planned (all of 1–56 are done; ask the user what's next).** Done: 1–56. Update this line whenever a
milestone is committed. Each milestone starts in a fresh conversation, so this line and
CLAUDE.md are what carry over.

1. **Desk scene + look-around camera** — room, desk, ungraded pile (left) and graded pile
   (right) sized from the pile count in config, seated first-person camera with mouse look,
   Esc frees the mouse, click captures it again.
2. **Test generation (logic only)** — math tests (2+2 style, difficulty grows with progress)
   and multiple-choice quizzes with answer keys; ~5 questions each; student answers that are
   right or wrong at a controlled rate. GUT tests for correctness.
3. **Pick up and put down** — look at the left pile and click to take the top test into view;
   put it on the right pile; piles shrink/grow; can't hold two tests.
4. **Marking answers** — test paper UI showing questions and student answers; click ✓ or ✗
   per answer; marks are drawn on the paper.
5. **Final grade + scoring** — write the grade on top; scoring logic (perfect = full points,
   wrong mark penalty, wrong grade big penalty); points HUD. Test can only be filed once.
6. **Answer key drawer** — open the drawer, pull out the quiz key and compare.
7. **Pen ink** — each mark uses ink; empty pen blocks marking; refill / grab a new pen.
8. **Coffee** — meter drains over time (paused in menus); low coffee slows marking and blurs
   the view; stand up, walk to the coffee machine, refill, sit back down.
9. **End of year** — grading the last test of the finite pile shows the stats screen
   (tests graded, accuracy, coffees, pens).
10. **Polish + exports** — main menu/pause, sounds, Web and Windows export presets.

## After the MVP

11. **Upgrades I** — an upgrade catalog on the desk to spend points; Coffee (slower drain,
    bigger mug, thermos, desk coffee machine), Pens (more ink, faster writing, automatic
    spare pen), Stamps (no ink for marks, no ink for grades, automatic grade).
12. **Upgrades II** — Keys (key always at hand, see-through overlay) and Quick Maffs (hint
    flash, highlight wrong answers, show the right answer).
13. **Colleague's advanced class** — a few knocks per year; accept a stack of hard tests for a
    big payout.
14. **Bribes** — the odd test with something taped inside; a drawer that fills up.
15. **Pixel art look** — the 3D view renders at low resolution, scaled up with sharp pixels,
    a small colour palette and light dithering; crisp unsmoothed UI text.
16. **The class** — a classroom of students in front of the teacher's desk; students try to
    cheat now and then (peek, phone, note) with a whisper cue; click a cheater to catch them.
17. **Lessons and the bell** — the year is split into timed lessons; the bell shows a lesson
    report and the upgrade shop (no more catalog on the desk); next lesson when ready.
18. **The school** — three classrooms along a corridor and the teacher's cabinet; the coffee
    machine moves to the cabinet; students cheat more while the teacher is out of the room.
19. **Between classes** — at the bell, pick up the paper stacks and carry them to the next
    classroom (in turn); the shop moves to the cabinet; the lesson report becomes a HUD note.
20. **Ending scene** — a short scene before the stats.
21. **Hand-drawn marks** — draw checks, crosses and the letter grade (A–F) on the paper with
    the mouse; the drawing is read by a point-cloud recognizer; ink is used by the line drawn;
    unreadable drawings stay as smudges.
22. **Falling asleep** — when the coffee runs low the eyelids droop, hang, and pop open as the
    teacher jerks awake; the lower the coffee, the lower they sink.
23. **The pen on the paper** — a red pen follows the mouse over the paper, writes on the line and
    lifts between strokes; its barrel shows the ink left.
24. **Graded at the desk** — tests are marked only sitting at the desk; standing with one, the
    hint says to sit down.
25. **The mug and the thermos** — coffee is drunk at the desk from the mug; an empty mug is carried
    to the cabinet's coffee machine and back; upgrades: better beans, bigger mug, thermos, desk machine.
26. **Cheating sounds** — a note is whispered about, a phone beeps, a peek rustles paper; cheats
    are rarer, and innocent students make the same noises (false alarms).
27. **Pen stand in the corner** — fresh pens are on a stand in the classroom's back corner, out
    of reach from the chair: getting a new pen means getting up.
28. **Answer keys as real objects** — the drawer holds one labelled key sheet per quiz subject;
    pick one (the wrong one too), put it back, or leave it anywhere (it stays put). Keys on the
    desk or in hand are read while marking, lined up row by row with the answers. Key upgrades:
    labelled dividers (the right key lights up), key ring (keys never get lost), see-through key.
29. **Upgrades that change how you play** — stamps (one click marks, one click grades), income
    upgrades (perfect-streak multiplier in the HUD, speed bonus, flat points boost); cheap first
    tiers, steeper later, last upgrades around 70–80% through the year.
30. **The pen** — the nib sits exactly on the cursor; thicker, smoothed strokes; no forced pause
    when tired (a shaky line and the eyelids show it instead).
31. **Flip between the test and the key** — Tab or the mouse wheel flips between the quiz and
    the answer key at hand (a quick slide); no marking while the key is in front. Replaces the
    key letters lined up by the answers. The see-through key stays an overlay on the test.
32. **Messy key stack and burying** — keys on the desk lie in one messy stack and only the top
    sheet shows when flipping; leaf through it a sheet at a time (each takes a moment). The
    drawer is an unsorted stack too (the dividers find the right key at once). A key left on
    the graded pile gets buried under every test filed after it and must be dug out.
33. **The paper looks like paper** — an off-white ruled sheet with a shadow and slight tilt,
    printed questions, handwritten answers (bundled OFL fonts), a pen-drawn grade spot and a
    margin line for marks; the key sheet has its own printed look.
34. **Stamps bought one by one** — a stamp per grade letter (same price each), check and cross
    stamps, auto-stamp last once all letters are owned; a stamp rack on the desk fills up.
35. **More kinds of tests** — spelling, true/false quizzes (with keys), geography capitals and
    matching (lines between two columns), introduced gradually through the year. Done: unlocks at 10/25/40/60% of the
    pile, then unlocked kinds take turns; harder words and smaller countries later in the year.
36. **Knowledge upgrades** — per-subject helpers in a "Knowledge" shop section (flash →
    highlight → right answer) for spelling, geography, matching and true/false. Done: a Knowledge
    shop section; the dictionary and globe stand on the desk; shop prices retuned (last upgrade ~79%).
37. **E to use things** — an "interact" input action (E by default) uses everything in the
    world (piles, drawer, keys, mug, machine, pen stand, students, doors, shop, colleague,
    digging); left click only draws and stamps on the paper and presses menu buttons. Every
    hint and the controls list say "E: ...".
38. **Marking view fixes** — real multiple-choice questions with their four options (own data
    file, enough per subject); readable matching (columns further apart, lines that don't all
    cross at one point); one fixed answer column on every test; a bigger grade scale the
    resting pen never covers (the pen rests outside, bottom right); only the red grade circle
    (no "Grade: _"); spelling shows the dictated word.
39. **Main menu, settings and saving** — Continue / New game (asks before overwriting) /
    Settings / Quit; pause menu Resume / Settings / Save and quit to menu / Quit; settings in
    user:// (mouse sensitivity, invert Y, master/effects/music volume, fullscreen, key bindings,
    hints on/off); one versioned save slot, written at every bell and on quitting to the menu,
    restoring the whole game.
40. **Less on the screen** — no coffee, ink, graded or lesson-timer HUD (the eyelids, the pen's
    ink window, the shrinking pile and a wall clock in every room show them); points flash up
    when they change; hints only the first few times; nothing covers the paper but the pen.
41. **The bell and a living school** — a proper bell; students stand up and walk out into the
    hallway, wander in groups for the break (config), then walk into their classrooms. Other
    classrooms have an NPC teacher; the player's next room has students but no teacher, and is
    marked by its door sign/clock, not the HUD.
42. **Sound and music** — better sounds (CC0 recordings where possible, licences in assets/)
    and quiet looping lofi music (lowered during the bell) with its own volume.
43. **A new coffee mug** — a white mug with a handle and darker rim, visible coffee whose level
    drops a share per drink (MUG_CUPS), animated; an empty mug looks empty; the thermos shows
    its level too.
44. **Bribes you can see and use** — each bribe is a small 3D object (the $5 bill, chocolate
    bar, cupcake, apple, coupon, drawing, tickets, bracelet) that appears on the desk when the
    test with it is picked up. E picks it up; food can be eaten (it's gone, with a little
    sound), anything can be put down somewhere (the desk, a shelf) or put in the drawer as
    before. Still no gameplay effect. Saved with the game.

## Polish and release (from POLISH_PLAN.md)

Same workflow as before: one milestone at a time, GUT tests for the logic, the code-reviewer
loop, screenshots of what changed, one commit each. Balance numbers go in config.gd, text in
strings.gd. The plan is no big refactor: change only what each milestone needs.

45. **Bug fixes** — three bugs found in review, each with a GUT regression test.
    - *The automatic spare pen while drawing:* `DeskState.can_draw()` and `draw_ink()` don't
      look at `upgrades.has_auto_spare_pen()` (only the mark/grade ink check near
      `desk_state.gd:611` does), so a hand-drawn stroke still stops when the pen runs dry. With
      the upgrade, a fresh pen swaps in mid-stroke, the line goes on without a gap, and
      `pens_used` goes up by one. Without the upgrade nothing changes.
    - *Points stuck over the ending:* `_points_label.visible` (`main.gd`, `_update_hud`) doesn't
      check the screen, so a points flash that was showing freezes over the ending scene and the
      stats. Hide it (and the "+x" floating up) on the ENDING and YEAR_OVER screens; the shop
      and pause menu keep showing it, as before.
    - *Coffee blur over the ending:* `_blur.visible` is only `blur > 0.0`; hide it on the ENDING
      and YEAR_OVER screens too (like the points), so a tired teacher's blur
      doesn't smear the ending and the stats.
    Done when: all three have tests (logic test for the pen; main-scene tests for the HUD on the
    ENDING and YEAR_OVER screens) and pass.

46. **Saving in the browser** — `SaveGame.write` writes `save.json.tmp` and then renames it over
    the save; if the rename fails it gives up and returns false. That has never been tried in a
    Web export (browser storage, IndexedDB). Make a Web export, serve it locally, open it in the
    built-in browser, play to the first bell (it saves), reload the page and Continue.
    If the rename fails there: fall back to writing the save straight to `save.json` (copy the
    temp file's text, then remove the temp), only when the rename failed, so desktop keeps the
    safe way. A GUT test covers the fallback path (a write helper that is told the rename
    failed). Also check that the settings file saves on the web.
    Done when: a save survives a page reload in the Web build, and the desktop save is unchanged.
    Done: tested in a debug Web export (Godot 4.8, no threads) in Chromium. The first save, a
    save replacing an older one, and settings.json all reach browser storage (IndexedDB
    "/userfs") within about half a second, survive a reload, and Continue loads them; no
    `.tmp` file is left over. The rename works there, so no fallback was added. Inside the
    Claude app's browser pane the mouse can't be captured (pointer lock refused), so the game
    pauses itself there; check pointer lock on itch.io in M55.

47. **Length of the year** — 500 tests (`Config.PILE_SIZE`) is about 1.5–2 hours, long for one
    sitting in a browser. New game asks: **Short term (150 tests)** or **Full year (500)**
    (sizes in config; the default choice highlighted is Short term). The choice is kept in the
    save (an optional key; old saves are Full year) and shown on the stats screen.
    Everything that hangs on the pile size must still fit a short year:
    - Kind unlocks, difficulty tiers and the colleague's visits already use progress (0–1), so
      they scale; check `COLLEAGUE_MIN_PILE_SIZE` and anything else counted in tests.
    - Upgrade prices are absolute points. A short year earns about a third of the points, so
      scale prices by the year length (one factor in config, applied in Upgrades/Economy), so
      the last upgrade is still bought around 70–80% through either year.
    - Lessons and bells: the number of lessons per year follows the pile, so the short year has
      fewer bells; check the lesson report and the ending still make sense.
    Tests: both lengths generate the right number of tests, unlocks happen at the same share of
    the year, scaled prices, old saves load as Full year. Simulated year (perfect grading) can
    afford the last upgrade at 70–80% in both lengths.
    Done: New game → (with a save: "Start over?") → "How long a school year?" (Short term
    first, then Full year, Cancel keeps the save). `DeskState.for_year()`, `year_length` saved
    as an optional key. Prices x0.28 in a short term (`Config.YEAR_PRICE_SCALES`; the simulated
    last upgrade comes at 74%, full year 79%). The colleague's stack is 3 tests in a short term
    (`YEAR_ADVANCED_STACK_SIZES`), the same share of the year as 10 in a full one. The stats
    start with "Year: Short term (150 tests)"; long menu cards use smaller lines so the stats
    and their buttons fit a 720 px window.

48. **A faster first few minutes** — the first upgrade (15 points) is already two perfect tests
    away, but the shop only opens at the first bell, after a whole 6-minute lesson
    (`LESSON_SECONDS`). Make the loop show itself in the first 2–3 minutes:
    - The first lesson of the year is shorter (e.g. 120–150 s, `FIRST_LESSON_SECONDS` in config);
      later lessons stay as they are.
    - Spelling unlocks at ~5% of the year instead of 10% (`KIND_UNLOCK_PROGRESS`), so a second
      kind of test turns up early.
    - At the first bell, a one-time hint points the way to the shop in the cabinet if the player
      can afford something.
    Tests: the first lesson's length, the new unlock point, the hint shows once and only then.
    Done: `Config.FIRST_LESSON_SECONDS` = 135 (`LessonClock.length_of()`; the wall clock still
    runs 45 minutes through it), spelling at 5%. `DeskState.take_shop_note()`: once, at the
    first bell with an affordable upgrade, unless the catalog was opened already; the note
    (`Strings.BELL_SHOP_NOTE`) stays 8 s, the note line holds 3 lines. Saved as the optional
    key "shop_note_done" (old saves: already done).

49. **The year in the room** — with no "Graded x / 500" on screen, show how far the year is in
    the room itself:
    - The light through the windows changes with the season as the pile shrinks: autumn
      (warm, low, orange) → winter (cold, pale blue, dimmer) → spring (fresh, bright) → summer
      (strong, warm). Change the sun/window light colour and angle smoothly, not in jumps.
    - A wall calendar or banner in every classroom and the cabinet shows the season / term:
      "Fall", "Winter", "Spring", "Finals week" (the last ~5% of the year).
    - Pure logic for which season and how far into it (progress → season + blend) in
      `scripts/logic/`, with tests; the boundaries in config; the words in strings.gd.
    Screenshots: the same desk view in each season.
    Done: `Seasons` (scripts/logic/seasons.gd): terms at `Config.TERM_STARTS` (Fall 0, Winter
    30%, Spring 60%, Finals week 95%), the light blends (smoothstep) between autumn, winter,
    spring and summer peaks (`SEASON_LIGHT_PEAKS`): a light tint of the Sun's colour, energy and
    height and the ambient colour. Every window has a frame, cross bars and a sill, and shows a
    pixel-art view painted by `WindowView` in three layers (sky and clouds, hills and ground,
    trees: orange leaves in autumn, bare trees and snow in winter, green in spring and summer)
    that shaders/window_view.gdshader sets at different depths behind the glass, so the view
    shifts as the teacher moves (parallax); clouds drift. Each window shows half the view. A
    `WallCalendar` under every classroom clock and beside the cabinet's shows the term and
    "Week n of 36" (`SCHOOL_WEEKS`); "Finals week" wraps onto two lines.

50. **Students with a personality** — a few recurring students the player gets to know:
    - 2–3 named students (names in strings.gd) who turn up through the year with their own
      running gag: one draws doodles in the margin, one gives absurd wrong answers
      ("2 + 2 = fish", "Capital of France: Eiffel Tower", in a data list per test kind), one is
      the serial briber whose bribes and notes get sillier as the year goes on.
    - Their gags never change how a test is graded: an absurd answer is simply wrong, a doodle
      is not an answer. The answer column and marking still work the same.
    - Every bribe already has a note (`Strings.BRIBE_NOTES`); the serial briber's notes are
      signed and form a little story across the year.
    - Generated from the seed like everything else, so a year is repeatable and saves stay valid.
    Tests: the recurring students appear a set number of times, their wrong answers are marked
    wrong, generation is repeatable.
    Done: `TestGenerator.Recurring` (Vincent doodles, Gus gives absurd answers, Archie bribes),
    each round(total x `Config.RECURRING_SHARE`) times (12 a full year, 4 a short term, none in
    a tiny pile), one in each stretch of the pile; their gag is added after the paper is built
    from its own RNG (`_add_running_gag`), so the questions are unchanged. Gus never gets a
    matching test and always has at least one absurd answer (`Strings.ABSURD_ANSWERS` by kind).
    Archie's notes (`Strings.BRIBER_NOTES`, his items `BRIBER_ITEMS`) tell a story; a short year
    skips through it (`briber_note_index`). Doodles: `Doodles` line data, `DoodleSpot` draws
    them in the paper header. Nothing new saved (a held paper is regenerated by index).

51. **Clearer mistake feedback** — when a filed test had a wrong mark or a wrong grade, the
    result note says which: "Q3 was wrong" / "Q2 and Q5 were wrong" / "the grade should have
    been B", so the player learns what they missed (most useful on spelling and capitals).
    Short, one line, the same note that shows the points; nothing extra on a perfect test.
    The text comes from a pure function (TextFormat) with tests for one, several and grade-only
    mistakes.
    Done: `Scoring.Result.wrong_questions` / `right_grade`; `TextFormat.wrong_questions_text`
    says "wrong mark on Q3" / "wrong marks on Q2 and Q5" (the mark, not the answer, was wrong)
    and "the grade should have been B". Not saved (last_result never is).

52. **Desk and stamp juice** — make the actions feel good:
    - Filing a test: the paper flies in a short arc onto the graded pile and lands with a slap
      (a sound and a tiny bounce of the pile).
    - Stamps: a small shake of the paper on each stamp, a ring of ink that pops out and fades,
      and a punchier thud once the perfect streak is high (threshold in config).
    - All timings and sizes in config; keep it short so it never slows grading down (the next
      test can be picked up while the paper is still flying).
    Tests: the logic that picks the stamp sound by streak; the rest is checked in screenshots /
    a short frame sequence.
    Done: `DeskJuice` (pure curves: stamp_sound, flight_point, bounce_scale, shake_offset,
    ring_size/alpha); `FlyingPaper` (main.`_file_paper`), `PaperPile.bounce()`/`top()`,
    `PaperPanel.show_stamp()` with `InkRing`; sounds STAMP_BIG (the thump louder, at
    `SoundBank.PITCHES` 0.8) and SLAP (synth).

53. **Annual review** — the stats screen at the end of the year gives the teacher a playful
    title from how they played, e.g. *Caffeinated Hawk* (many coffees, many cheaters caught),
    *Bribe Connoisseur* (most bribes eaten or kept), *Red-Pen Perfectionist* (very high
    accuracy), *Speed Grader*, *Sleepy Saint*, with a one-line reason. A pure function picks the
    title from the year stats (rules and thresholds in config, titles in strings.gd), with a
    fallback title so there is always one. Tests for each title and the fallback.
    Done: `AnnualReview` (Stats from the desk, `RULE_ORDER`: habits before accuracy, Config
    REVIEW_*), shown in the YEAR_OVER menu's subtitle; Dedicated Educator is the fallback.

54. **Art pass and the students' looks** — improve what fills most screenshots, still simple
    shapes in the pixel-art style:
    - A desk lamp with a warm light pool on the desk; chalk scribbles and a chalk tray on the
      blackboard; a recognizable coffee machine (body, spout, cup slot, a light); posters and a
      plant on the walls.
    - Students: more variety in hair and shirt colours (from the seed), and simple expressive
      eyes/eyebrows: sly when peeking, wide-eyed when caught cheating.
    - Keep it cheap to render; take before/after screenshots from the chair and of the cabinet.
    Done: `StudentLooks` (shirt/skin/hair/style from the seed, faces CALM/SLY/WIDE),
    `Student.wear/set_face/show_caught`, `School.dress_students` from main.use_desk_state;
    `SchoolProps` (blackboard frame, tray, chalk; posters; plants), `CoffeeMachine` (the
    cabinet's Machine node), `DeskLamp` (spot light, no shadows) on the desk.

55. **Release packaging** — get the build ready to share:
    - Smaller Web download: re-encode the three music tracks (~7.6 MB now) to ~96–128 kbps
      `.ogg` (ask the user before installing an encoder such as ffmpeg); update the imports and
      assets/LICENSES.md. Check the Web export's size before and after.
    - The game's name: the user picks it (ideas: *Red Pen*, *Bell to Bell*, *Grade & Sip*,
      *Passed / Failed*); then put it in the title screen, project.godot, the window title and
      the export presets.
    - A 5-second store GIF of the hook: a shaky red-pen mark → stamp slam → catching a cheater
      → a sip of coffee. Render the frames with `--write-movie`; turn them into a GIF if a tool
      is available, otherwise hand the user the frames.
    - Final check: Web and Windows exports build and start, a full Short term year plays to
      the stats screen.
    Done: named **Teachers Duty** (Strings.GAME_TITLE, project.godot, Windows preset, exe
    TeachersDuty.exe); music re-encoded to ~112 kbps .ogg (Web index.pck 9.1 -> 5.4 MB);
    build/store/ holds teachers_duty.gif and the Web/Windows zips (not in git);
    tests/test_release.gd plays a whole Short term from the title to the stats screen.

56. **Little joys** — the user's fixes and a free hand: F drinks from the mug in hand; Mr. Novak's
    tests no longer run off the sheet in hand; steam, sips, streak celebrations, paper planes.
    Done: `DeskState.drink_in_hand`, `HeldPaper._cut` (every line fitted, the title's class on its
    own line), `CoffeeSteam`, `StarBurst`, `StreakBanner`, `PaperPlanes` (logic) and `PaperPlane`;
    curves in `DeskJuice`; tests in tests/test_sauce.gd.
