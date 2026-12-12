# How to start

1. Install Godot 4 (standard version, not .NET) from godotengine.org and note where `Godot.exe` is.
2. Open this folder in a terminal and run `claude` (Claude Code).
3. Check the reviewer is loaded: type `/agents`.
4. Paste this as your first prompt:

> Read CLAUDE.md and DESIGN.md. Godot is at <PATH TO Godot.exe>. Set up the Godot project
> (project.godot, GUT addon, git repo), then plan the MVP as a list of small milestones and
> build milestone 1 (the desk scene with the two piles and a first-person camera you can look
> around with) following the workflow in CLAUDE.md, including the code-reviewer loop.
> Stop after milestone 1 and tell me how to open it.

5. After each milestone, open the project in Godot, press F5 to play, then say
   "continue with the next milestone".
