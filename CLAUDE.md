# Tallowwood

A co-op Australian truck-stop game for the owner and their friends to get lost in. Solo play is supported. The folder is still called Plan Ahead, its first working name.

The design lives in `docs/game-plan.md`. Read it before proposing or building anything. Part 1 holds the owner's decisions; don't change them without asking. Part 2 is what's in the game now. Part 3 is where it's going, and changes with what testing teaches us. If something you're planning would explain the story behind the town, the mine or their people, ask the owner first.

`docs/README.md` lists every design and whether it's built. `docs/code-map.md` explains the code. Agents' early notes in `docs/brainstorm/`, `docs/critique/` and `docs/professions/` are history, not the current plan.

**Keep them true.** When a piece is merged, update `docs/README.md`, the code map, and Parts 2 and 3 of the game plan if it changes them. When something is released, also update the website (`website/README.md`) and check the Steam page (`docs/steam-page.md`).

## Everything gets reviewed

The owner's rule: everything is run by critics and reviewers before it counts as done. That covers ideas, plan changes, game content, numbers and code.

Reviewers check whether it is:

- **Out of scope:** does it belong in the chapter being worked on, and can a small project finish it?
- **Unbalanced:** does one strategy, job or recipe win every time? Recompute the numbers.
- **A bad idea:** would it make friends lose track of time together? Who ends up bored or left behind?
- **Too close to another game:** name the games it resembles and what makes ours different. Shared genre ideas are fine; copying a game's specific expression is not.
- **Costly in multiplayer:** does it work for four to six players, up to ten, with a different line-up each time? What about joining midway, and old saves?
- **Broken:** for code, is it correct and tested, and has it been seen working in the game?

### How to run a review

- Use fresh agents that did not make the thing being reviewed. Give them the work and the brief, not your own opinion of it.
- Match the review to the change. A small change gets one reviewer covering the checks that apply. A new system, a milestone or a change of direction gets several reviewers with different viewpoints.
- Criticism must be concrete: a situation where it fails, plus a suggested fix or cut. Reviewers also say what is worth protecting.
- Check a reviewer's claims before acting on them. Reviewers can be wrong.
- Fix real problems, then have the fixes checked.
- Tell the owner what the reviewers found, including disagreements and anything left unfixed.
- Reviewers advise and the owner decides. A reviewer's approval is never the owner's approval.
- If you are a subagent, do your assigned task and don't start further reviews. The main session arranges them.
