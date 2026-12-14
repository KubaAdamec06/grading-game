# MVP milestones

Each milestone is small, tested, reviewed and committed on its own (see CLAUDE.md workflow).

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
