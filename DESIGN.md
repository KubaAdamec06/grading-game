# Grading game design doc

Dec 12, 2026 · @Jakub Adamec

## Overview

A relaxed first-person incremental game: you are a teacher at a desk, grading a finite pile of student tests until you do them all.

- **Tone:** cozy and funny, no time limit, no fail state
- **Progression:** points from accurate grading buy upgrades that make grading faster and easier
- **Structure:** one continuous run, no prestige, with a clear finish line
- **Engine:** Godot 4, exported to web (itch.io) and Windows
- **Art style:** pixel art. The 3D room is rendered at a low resolution (about 360 rows) and scaled up with sharp pixels and a small colour palette; UI text stays smooth so it is easy to read

## Core loop

The player sits at a desk with the ungraded pile on the left and the graded pile on the right.

1. Take a test from the left pile.
2. Check each answer and draw a check or a cross by it with the mouse.
3. Draw the letter grade at the top: A for all right, then B, C, D, and F for one or none
   right (by share of right answers). Drawings that can't be read stay as smudges.
4. Move the test to the right pile and collect points.

Upkeep (coffee, pen ink) and occasional events interrupt the loop to keep it varied.

## The class

The teacher's desk faces a class of students sitting at their own desks, writing a test while the teacher grades. Every now and then a student tries to cheat: peeking at a neighbour's paper, checking a phone under the desk, or passing a note. A faint whisper is the only cue.

- Look up from the paper, spot the cheater and click them to catch them (bonus points).
- A cheat that nobody catches costs some points; accusing an innocent student costs a little too.
- The class keeps going while you mark, so you have to look up now and then.

### The school and the bell

The school has three classrooms along a corridor, and the teacher's cabinet (staff office) across from them. Each lesson is taught in the next classroom in turn, to a different class. The coffee machine and the upgrade shop are in the cabinet.

- **Coffee breaks:** the only coffee is in the cabinet, so a refill means leaving the class alone. Students cheat more often while the teacher is out of the room, and nobody catches them.
- **The bell:** the class goes out and a short lesson report shows on the HUD. The teacher scoops up the paper stacks (no grading while carrying them), can stop by the cabinet to refill coffee and buy upgrades, then carries the stacks to the next classroom. Putting them down on its desk starts the next lesson.

The year still ends when the pile is done.

## Test types

Two test types alternate in the pile, and each is checked differently.

| Type | How you check it | Progression |
| --- | --- | --- |
| Math test | Mental math, no key | Starts at 2+2, grows to multiplication, two-digit numbers and fractions |
| Multiple-choice quiz | Take the subject's key sheet out of the drawer, an unsorted stack you leaf through a sheet at a time (any sheet can be taken; a wrong key simply doesn't match). Keys put on the desk form one messy stack where only the top sheet shows; flipping to the key (Tab or the mouse wheel, no marking while it is in front) shows that top sheet, and Click or Space leafs to the next, each sheet taking a moment, so clutter costs time. A key left on the graded pile is buried by every test filed after it and has to be dug out (longer the deeper it is; a corner sticks out). Keys elsewhere stay exactly where they were left | Key upgrades make finding and keeping keys easier |
| Spelling test (from about 10% of the year) | No key: words the teacher read out, some misspelt (letters swapped, a double letter halved or doubled, a vowel changed, "ie" and "ei" mixed up) | Harder word lists unlock through the year. Knowledge: red-pen eye (flash), pocket dictionary (highlight), dictionary on the desk (right spelling) |
| True or false (from about 25%) | Printed statements with a T or F; checked with the subject's key from the drawer, under exactly the same key rules as multiple choice | The key-overlay upgrade helps here too; the T/F punch card highlights wrong answers, key or no key |
| Capital cities (from about 40%) | No key: "Capital of France:" and the student's city; wrong ones are often the big city students mistake for the capital (Sydney for Australia) | Well-known countries first, smaller ones later. Knowledge: pocket atlas (flash), wall map (highlight), globe on the desk (right capital) |
| Matching (from about 60%) | Words on the left, partners shuffled on the right, the student's pencil lines between them; mark each left word's line (a wrong line swaps two partners) | Matching help: ruler (wrong lines flash), highlighter (they stay red), partner list (a dashed line to the right partner) |

Kinds that have unlocked take turns through the pile, math twice per round (so it stays common all year). On a matching test the mark for each line sits before its left-hand word.
Each test has about 5 questions with the student's handwritten answers.

## Upkeep

Two small needs pull the player away from grading now and then.

- **Coffee:** a meter drains over time. When low, the pen line gets shaky, the view blurs and the teacher starts nodding off (marking never stops responding). Coffee is drunk at the desk from the mug; an empty mug is carried to the coffee machine in the cabinet to be filled (leaving the class unwatched), or filled between lessons. Tests are graded only sitting at the desk.
- **Pen ink:** drawing uses ink by the length of line drawn; a stroke stops where the pen runs dry. Fresh pens are on a stand in the corner of the classroom, so the teacher has to get up for one. When the pen runs dry, the player refills it or grabs a new one.

## Points and upgrades

Accurate grading earns points: a perfect test pays in full, each wrong mark costs some, and a wrong final grade costs a lot. Points buy upgrades in tiers, in the cabinet (usually between lessons).

| Category | Upgrade path |
| --- | --- |
| Coffee | Slower drain, bigger mug (2 cups), thermos (4 cups), coffee machine on the desk (no more getting up) |
| Stamps | Bought one by one: a grade stamp per letter A, B, C, D, F (any letter costs the same, but each letter stamp owned makes the next one 50% of the base price dearer, so the first pick matters; B and C come up a little more than the others: which ones are worth it is for the player to find out), a check stamp and a cross stamp (a click in an answer's mark spot stamps it, no ink), and the auto-stamp last (the grade stamps itself; only once every letter is owned, the most expensive). A click in the grade circle stamps the grade only if that letter's stamp is owned. A stamp rack on the desk fills up as they are bought. Drawing by hand always still works |
| Keys | Labelled dividers (the drawer is sorted: the right key lights up and is taken at once), key ring (keys left away from the desk snap back to the drawer, never lost; the desk stack and the graded pile keep theirs), see-through key (shows which answers don't match). ("Mostly A" answers: maybe later) |
| Pens | More ink, a smooth nib (a steady line even when tired), pen holder with spares within reach |
| Quick Maffs | Hint flashes on wrong answers, faint highlight on wrong answers, instant result at a glance |
| Bonuses | Gold stars (a few extra points per perfect test), streak chart (perfect tests in a row multiply points, up to double; the streak shows in the HUD), stopwatch (extra points for a perfect test filed quickly) |

Prices: the first tier of every category is cheap (15 to 30 points), and each step up costs more than the last. A good year (a mistake every few tests, half the tests filed quickly) buys the last upgrade around 70 to 80 percent of the way through the pile. A test checks this by simulating that year (Economy).

## Events

### Colleague's advanced class

A colleague knocks 3 to 4 times throughout the game and asks for help with their advanced class.

- Accept or decline, with no penalty for declining, other than him being sad.
- Accepting puts a separate stack of about 10 hard tests on the desk: equations, percentages, powers, possibly derivatives in the last event.
- Big payout, but mistakes cost more than usual.
- Quick Maffs helps only at its lowest tier here.
- Each event is harder than the last; the colleague has funny lines and may leave a coffee as thanks.

### Bribes

Now and then a test arrives with something taped inside (cash, a candy bar) and a funny note. Bribes have no gameplay effect: anything pocketed goes into a desk drawer that slowly fills up. (Milestone 44: each bribe is a real object on the desk: pick it up with E, eat it if it's food, put it down anywhere or keep it in the drawer.)

Every bribe hopes for an A, and the grade decides (playtest, after milestone 55):
- **The deal**: write the A and the bribe is yours (no wrong-grade penalty: that's the deal). Food tops up the coffee meter when eaten (chocolate, cupcake, apple); cash and the rest are only trophies for the drawer (cash gives no points).
- **Honest**: write the grade the paper deserves and the bribe goes back with it, for a small honesty bonus. Any other wrong grade sends it back too, without the bonus.
- **A gift**: on a paper that earns its A anyway, the bribe is simply yours.
- Until the test is filed the bribe is on hold: it can be picked up and moved, not eaten or put in the drawer.
- **The principal**: at every bell, that lesson's bribed papers might be re-checked: the chance grows with each (20% each, up to 80%). Found out, each costs 40 points; not found, they are safe for good. One deal a lesson is a small gamble, a greedy lesson is asking for it.

### The snack machine (teachers' room)

Everything costs **cash**, a currency apart from points (which only grading earns). Cash comes from:
- **Catching cheaters**: $1 each (catching earns no points; a cheater who gets away still costs points).
- **Bribes taken**: 40% of bribes are a $5 bill; taken (the deal, or a gift) it goes straight into the wallet. Handing a bribe back earns points instead.

Snacks top up the coffee meter (candy bar, crisps, an iced coffee can). Boosts last a while: an energy drink (coffee doesn't run down), mint gum (no pen shake), a fortune cookie (nobody starts cheating), a lucky pretzel (+50% points per test). Buying a boost again while it lasts adds its time, up to twice its length. The cash and running boosts show on the points sticky note.

### Cheaters (playtest tuning)

Fewer of them (one every 45-90 s). One that gets away costs 25 points; catching one pays $1 for the snack machine. The innocent noises were slowed to match, so a noise is still as likely to be a false alarm.

### Little joys (milestone 56)

- **Coffee anywhere**: F drinks from the mug in hand, wherever the teacher is (food in the other hand is eaten first). Every cup comes with a sip animation and a remark.
- **Perfect streaks**: each perfect test pops gold stars off the graded pile; milestones (3, 5, 10, 15... in a row) get a banner and a fanfare, and from 10 on the class hops along. No points in it: that's the streak chart's job.
- **Paper planes**: every minute or two of class someone throws a plane at the desk with a note on it. Caught in mid-air it pays 8 points, picked up off the desk 3; left alone it is swept away.

## Ending

The pile is finite (around 500 tests for the school year), and the left pile visibly shrinks as the player works. Grading the last test ends the year with a short scene and a stats screen:

- Tests graded and overall accuracy
- Cups of coffee drunk and pens used up
- Advanced tests graded for the colleague
- Bribes collected in the drawer

## Technology

Godot 4 fits best because the game is first-person 3D with a small physical space.

- Built-in 3D, first-person camera and physics (sliding papers, wobbling pile)
- Exports to web for itch.io and to Windows
- GDScript is quick to learn coming from Java; C# is an option
- Three.js was the web-first alternative, but needs more built by hand

## Open questions

- [ ] Exact size of the pile (500 tests is a placeholder)
- [ ] Point values for perfect tests, wrong marks and wrong final grades
- [ ] Upgrade prices and how many tiers each category has
- [x] What the ending scene shows besides the stats (captions, a last bell, the class cheering under flying papers)

## Round of fixes after the marking-view screenshots (milestones 37–43)
- **Controls:** E (the "interact" action, rebindable) uses things in the world; left click only
  draws and stamps on the paper and presses buttons.
- **Marking view:** multiple-choice quizzes print real questions with options A–D; matching
  lines are easy to follow; every test has one answer column; the grade scale is readable and
  never under the pen; one grade spot (the red circle); spelling shows the dictated word.
- **Menus and saving:** a main menu (Continue, New game, Settings, Quit), settings saved in
  user://, and one versioned autosave at every bell and on quitting to the menu.
- **A quiet screen:** the world shows coffee (eyelids, mug), ink (the pen's window), progress
  (the pile) and time (wall clocks); points flash up only when they change; hints fade out.
- **A living school:** a real bell, students walking out to the hallway and back, NPC teachers
  in the other rooms; the player's next room has no teacher.
- **Sound:** better effects and quiet lofi music, each with its own volume.
- **The mug:** a proper white mug whose coffee level shows what's left.
