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
