# Team contract

**Team 64 LaserTracer** · CS 3110, Fall 2026

This is the contract the team agreed and submitted in the MS1 report on
**2026-11-04**. The headings are in the same order as the MS1 report template,
so the report and this file stay in step. We revisit it before each milestone —
see [Revisiting the contract](#revisiting-the-contract) — and any change is made
here, together, rather than only in a report.

## What we hope to get out of the project

- **Anvi Savant (as3568):** project-management experience — keeping the team on
  track and making sure every deliverable and requirement is met.
- **Alex Fisher (aif39):** better collaboration skills.
- **Akshay Joshi (amj222):** experience working like a developer, including
  learning git. Akshay brings a different perspective, coming from ILR.
- **Victor Zhu (vlz3):** to learn OCaml deeply, both by using AI and by reading
  the code himself.
- **Sohan Madishetty (skm254):** building a generator that guarantees every
  puzzle is solvable, and writing the tests that prove it.

## Communication and meetings

- **Channel:** our iMessage group chat, used like a team Slack.
- **Expected updates:** everyone posts at least once a week — what they did and
  where they are.
- **Meetings:** in person before major deliverables, scheduled with LettuceMeet.
- **If you cannot attend**, or you are short on time, say so in the group chat.

## Decisions

- **How we decide:** we talk through why we would do something, what we will do,
  and how, so everyone is heard.
- **If we are split:** majority vote. With five members there are no ties.
- We expect most conflicts to be about scheduling rather than direction, so
  everyone reports their availability and progress in the group chat.

## Commitments and problems

- **Where work is tracked:** the PM keeps the task tracker of who is doing what.
- **Visibility:** we announce in the group chat whenever we push to GitHub, and
  we use the commit history to check that work is spread fairly.
- **How to say you are stuck:** say so in the group chat early, explain your
  reasoning, and ask for help.
- **If a commitment is missed:** the person is expected to own it. If that does
  not resolve it, the rest of the team talks with them and agrees on next steps.
- **If it continues:** we ask the professor or TAs for help right away.

## Review and integration

- **Review process:** every change goes through a pull request with two
  reviewers. If the change affects code that someone else owns or uses, that
  person must be one of the reviewers; the second is whoever has time.
- **Backup owners** stay familiar with a component by reviewing its interface
  and tests.
- Victor, as git lead, keeps this workflow running.
- We aim for everyone to push and review a similar amount of code.

## AI use

The course permits AI while holding each student responsible for explaining and
justifying every part of what they submit. These agreements respect that.

- **How each of us expects to use it:** we all plan to use AI to augment our
  work, within the course's AI and academic-integrity rules.
- **How we disclose AI-assisted work:** everyone discloses it, and we keep a
  running log in the repository so everyone stays on the same page.
- **Who reviews it:** the author is responsible for reviewing the code they
  push. With every push, the author explains to the team their understanding of
  the code and what its main parts do.
- **If we disagree about its use:** it goes through our normal decision process.

Source acknowledgements required by course policy go in
[`AUTHORS.md`](../AUTHORS.md), which also carries the per-component AI table the
MS2 and MS3 reports draw on.

## Revisiting the contract

- **We review this before each milestone**, including an anonymous form so
  everyone can say whether it is working and propose specific changes.
- **To change it:** agree the change together, then edit this file.

## Initial responsibilities

As submitted at MS1, and kept as the record of what we promised; what we delivered is in the next section. Every area has a primary owner who gets it built and
connected, and a different backup owner who knows it well enough to help or take
a handoff. Update this table at MS2 and MS3 with what was actually delivered —
both milestones grade it, and MS3 asks for a clear account of what every member
delivered.

| Area | Primary owner | Backup owner | What the owner will deliver |
|---|---|---|---|
| Board, pieces, and level files | Akshay | Anvi | Board and piece types; placing, rotating, and undo; a level file format with parser, writer, and validation; 5–8 hand-made tutorial levels; saving player progress and stats; the dune project setup. |
| Beam tracer | Anvi | Victor | Tracing beams for every piece type; color mixing; loop detection; an ordered list of beam segments for the UI to animate; unit tests for each piece's behavior. |
| Solver and hints | Victor | Sohan | Search with pruning to lit cells; solving and counting solutions; three levels of hints; dead-end detection; a timing benchmark across board sizes; tests that every returned solution lights all targets. |
| Generator, difficulty, and test harness | Sohan | Alex | Seeded generator using backwards construction; decoy walls; uniqueness and difficulty checks using the solver; difficulty settings; a property test across hundreds of seeds; the shared test harness and Bisect coverage. |
| Terminal UI and game shell | Alex | Akshay | Colored board, cursor movement, and piece placement; beam animation; menus (difficulty, seed entry, tutorial); hint and dead-end display; win screen and stats; README and install instructions; leads the MS3 video. |
| Project management | Anvi | Sohan | Tracks deliverables and requirements against the handouts and rubric; runs meetings; keeps the task tracker; assembles and checks each milestone report. |
| Git workflow | Victor | Akshay | Sets up the repository and the branch and pull-request workflow; makes sure every change is reviewed before merging; helps teammates with git. |

## What each of us delivered (MS3)

The table above is what we promised at MS1. This one is what we actually
delivered, checked against the repository at the MS3 release. Each row points to
the code, tests and documents, says what the backup owner actively did, and says
plainly what changed or did not get finished. Pull requests are on GitHub; every
one also has a row in [AI-LOG.md](AI-LOG.md).

| Area | Primary | Backup | What was delivered | What the backup did | What changed or was not finished |
|---|---|---|---|---|---|
| Board, pieces and level files | Akshay | Anvi | The shared `Types`; `Board` with place, rotate and remove (`lib/board.mli`); the level format with parser, writer and validation (`lib/level.mli`, [LEVEL-FORMAT.md](LEVEL-FORMAT.md)); five tutorials (`levels/tutorial01.lvl`–`05`, built in by `lib/tutorials.ml`); the filter and one-sided mirror in Types, Board and Level (D38); the `Progress` module for saved bests; the dune set-up. Tests: `test/test_board.ml`, `test/test_level.ml`, `test/test_progress.ml`. PRs #1, #4, #13, #14, #27, #29, #30. | Approved six of Akshay's seven merged PRs (#1, #13, #14, #27, #29, #30) and did the MS2 manual play-through of tutorial 1 (#22). | No undo: `Remove` returns a piece to the inventory, but there is no move history. Five tutorials, the low end of the five to eight planned. `Progress` is Akshay's; Alex wired it into both front ends (#39). |
| Beam tracer | Anvi | Victor | Tracing for every piece type, colour mixing, loop detection by cell, direction and colour (D37), and the ordered segments the browser draws (`lib/tracer.mli`); the filter and one-sided mirror rules (D35, D36); 34 boards worked by hand (`docs/tracer-cases/`) and the tests built from them (`test/test_tracer.ml`). PRs #8, #11, #12, #26, #32. | Wrote the first tracer when it had not started and the solver was blocked on it, as an agreed trade for Anvi covering a git task (#6); approved twelve of Anvi's fourteen merged PRs; hand-checked MS3 boards 19 and 26 against D35–D37 (comment on #26). | Nothing promised is missing. |
| Solver and hints | Victor | Sohan | Search pruned to lit cells, made complete by an every-cell fallback (D41); `solve`, `apply`, `hint`, `count_solutions` and `is_dead_end`, with rotations for all four placeable pieces (`lib/solver.mli`); tests that every returned solution lights every target, including all five tutorials end to end (`test/test_solver.ml`); a timing study, native and in the browser ([solver-timing.md](investigations/solver-timing.md)). PRs #5, #16, #17, #35, #36, #37, #48, #50, #54. | Approved every solver pull request of Victor's (thirteen of his sixteen merged; #49, #52 and #53, on `INSTALL.md` and the terminal, went to Alex and Akshay as those files' owners) and ran the timing harness on a second laptop, which became the study's second table. | One level of hint, not three: `hint` gives the next placement of a solution. Dead-end detection is built and tested, but the game does not use it: #39 added a warning and then removed it, because it read `Dead_end` as "you have lost" and fired on boards one rotation from a win. Victor's MS2 recommendation that piece order made pruning complete was wrong (D41). |
| Generator, difficulty and test harness | Sohan | Alex | Seeded backwards construction, decoy walls, Easy/Medium/Hard presets and `generate` (`lib/generator.mli`); a uniqueness check on Easy (`generate_unique`); property tests over seeds 1–200 and the shared test helpers (`test/test_generator.ml`, `test/test_util.ml`). PRs #3, #9, #24, #33, #38. | Approved five of Sohan's six merged PRs (#3, #9, #24, #33, #38) and built the browser's seed and difficulty controls on the generator (#39). | Bisect coverage was measured in a scratch copy rather than added to the build, so `dune build` does not need `bisect_ppx`: 88.7% (1 048 of 1 182 points) on `main` after #38, from Sohan's SOH-3 run; the method and per-module figures are in his section of the MS3 report. It showed `Generator.string_of_error` was never tested, and that now has tests. Uniqueness is checked on Easy only, because one Medium check takes 20–23 s. Difficulty comes from the presets rather than from a solver rating. Since #54 the browser's Easy levels come from `generate_unique`, so players get the uniqueness check at Easy; Medium and Hard are not checked. |
| Game, terminal and browser | Alex | Akshay | Game state and the command parser (`lib/game.mli`); the terminal renderer and loop (`lib/render.ml`, `bin/main.ml`); the browser game: board, tutorial picker, controls for all four pieces, seed and difficulty, hints and saved bests (`bin/web/main.ml`, `public/assets/`); [INSTALL.md](../INSTALL.md); leads the video. Tests: `test/test_game.ml`, `test/test_render.ml`. PRs #10, #18, #19, #21, #28, #39, #40, #47. | Approved `INSTALL.md` (#47), and the changes to Alex's files in Victor's #49, #52 and #53 (`INSTALL.md` and the terminal). Alex's other pull requests were reviewed by Anvi, Sohan and Victor instead, so this pairing did less than the others. | The browser became the main front end and the terminal a fallback (D31). The terminal places mirrors and splitters only, so tutorials 3–5 are browser-only. No beam animation. No dead-end display (see Solver). |
| Project management | Anvi | Sohan | The decision register ([DECISIONS.md](DECISIONS.md)), the agent rules ([AGENTS.md](../AGENTS.md)), the MS2 and MS3 plans and checklists, the AI log's upkeep, `gallery.yaml`, the README, and the MS3 report. Covered Victor's pull-request template (#2). PRs #2, #7, #22, #23, #31, #42, #43, #44, #56. | Approved thirteen of Anvi's fourteen merged PRs, across the tracer and the project documents. | The MS3 plan ([MS3_PLAN.md](MS3_PLAN.md)) stayed an outline, and the MS3 checklist was not ticked as tasks finished. |
| Git workflow and release | Victor | Akshay | The repository and branch protection (two approvals, no force-push, admins included); the pull-request workflow; the release checks for `source.zip` and `gallery.yaml` ([RELEASE-CHECKLIST.md](RELEASE-CHECKLIST.md)); the library audit behind `AUTHORS.md` (#41); the fresh-switch run of `INSTALL.md`, recorded at the end of that file (#49). PRs #41, #45, #46, #49. | No backup work on git is recorded. | Early in MS2, #2, #3, #4 and #6 merged with one approval and #15 with none. One pull request merged without its required first reviewer: #26 needed Victor and merged with two other approvals. Boards 19 and 26 were checked by hand afterwards. |

**Review, integration and testing.** Every change reached `main` through a pull
request. Every pull request from #7 on had two approvals except #15, which
merged with none; #2, #3, #4 and #6, early in MS2, had one each. Approvals
given, counted from GitHub's review record for the 51 pull requests merged as of
`main` at f7627f3: Sohan 33, Anvi 25, Victor 17, Alex 15, Akshay 7. The
fresh-clone, fresh-switch check of `INSTALL.md` is recorded at the end of that
file.

## Where we started

The first slice, as planned at MS1: **a playable single level** — load one
hand-written level file, draw it in the terminal, let the player place and rotate
pieces by typing commands, draw the resulting beams, and announce a win when
every target is lit. The solver solves the same level in an automated test. This
exercises the board, tracer, UI, and solver together and checks our shared types
early.

Two uncertainties we agreed to investigate first:

1. **Is the solver fast enough?** Time a brute-force solver on 6×6 and 8×8
   boards with two to four pieces to place. If it is too slow, cap the board size
   or add pruning before building the generator on top of it.
2. **Does the terminal library work for all five of us?** Check `notty` or
   `minttea` for color and cursor input with a tiny colored-grid and cursor demo
   that everyone runs on their own laptop.
