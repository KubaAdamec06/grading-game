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
2. Check each answer and mark it with a check or a cross.
3. Write the final grade at the top; it must match the number of correct answers.
4. Move the test to the right pile and collect points.

Upkeep (coffee, pen ink) and occasional events interrupt the loop to keep it varied.

## The class

The teacher's desk faces a class of students sitting at their own desks, writing a test while the teacher grades. Every now and then a student tries to cheat: peeking at a neighbour's paper, checking a phone under the desk, or passing a note. A faint whisper is the only cue.

- Look up from the paper, spot the cheater and click them to catch them (bonus points).
- A cheat that nobody catches costs some points; accusing an innocent student costs a little too.
- The class keeps going while you mark, so you have to look up now and then.

### Lessons and the bell

The year is split into lessons of a few minutes each. When the bell rings, a lesson report shows what you graded and who you caught, and the upgrade shop opens: upgrades can only be bought between lessons. The next lesson starts when you are ready. The year still ends when the pile is done.

## Test types

Two test types alternate in the pile, and each is checked differently.

| Type | How you check it | Progression |
| --- | --- | --- |
| Math test | Mental math, no key | Starts at 2+2, grows to multiplication, two-digit numbers and fractions |
| Multiple-choice quiz | Pull the key from the drawer and compare | Key upgrades make comparing faster |

Each test has about 5 questions with the student's handwritten answers.

## Upkeep

Two small needs pull the player away from grading now and then.

- **Coffee:** a meter drains over time. When low, grading gets slower and the view gets blurry. The player gets up and walks to the coffee machine to refill.
- **Pen ink:** every mark uses ink. When the pen runs dry, the player refills it or grabs a new one.

## Points and upgrades

Accurate grading earns points: a perfect test pays in full, each wrong mark costs some, and a wrong final grade costs a lot. Points buy upgrades in tiers, in the shop that opens after every lesson.

| Category | Upgrade path |
| --- | --- |
| Coffee | Slower drain, bigger mug, thermos, coffee machine on the desk (no more getting up) |
| Stamps | Check and cross stamps (faster, no ink), grade stamp, auto-stamp for the most common grade |
| Keys | Simpler key layout, mostly-A answers, see-through overlay key |
| Pens | More ink, faster writing, pen holder with spares within reach |
| Quick Maffs | Hint flashes on wrong answers, faint highlight on wrong answers, instant result at a glance |

## Events

### Colleague's advanced class

A colleague knocks 3 to 4 times throughout the game and asks for help with their advanced class.

- Accept or decline, with no penalty for declining, other than him being sad.
- Accepting puts a separate stack of about 10 hard tests on the desk: equations, percentages, powers, possibly derivatives in the last event.
- Big payout, but mistakes cost more than usual.
- Quick Maffs helps only at its lowest tier here.
- Each event is harder than the last; the colleague has funny lines and may leave a coffee as thanks.

### Bribes

Now and then a test arrives with something taped inside (cash, a candy bar) and a funny note. Bribes have no gameplay effect: anything pocketed goes into a desk drawer that slowly fills up.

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
- [ ] What the ending scene shows besides the stats
