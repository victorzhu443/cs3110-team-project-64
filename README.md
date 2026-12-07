# Lumen

A light-beam puzzle game for the browser, by **Team 64 LaserTracer**.
CS 3110, Cornell University, Fall 2026.

## What this is

Lumen is a light-beam puzzle game you play in the browser, with a terminal
version as a fallback. Each level is a grid with light sources, walls and
colored targets. You get a small set of pieces — mirrors to turn a beam,
splitters to send it two ways, filters that take colors out of a beam, and
one-sided mirrors that reflect from their shiny side and block from the back —
and you place them, turning the mirrors and splitters, until every target is
lit in the right color. Beams that reach the same target mix: red and blue make
magenta.

Five tutorials teach the pieces. After that, levels are **generated** from a
seed at Easy, Medium or Hard. Each one is built backwards from a solution, so it
can always be solved, and a solver can give you a hint. Filters and one-sided
mirrors are placed in the browser; the terminal version handles mirrors and
splitters.

## Team members

Each member adds **their own row** in **their own commit**. See the instructions
below.

| Name | NetID | GitHub |
|---|---|---|
| Victor Zhu | vlz3 | [@victorzhu443](https://github.com/victorzhu443) |
| Akshay Joshi | amj222 | [@akshay-joshi23](https://github.com/akshay-joshi23) |
| Anvi Savant | as3568 | [@anvisavant](https://github.com/anvisavant) |
| Sohan Madishetty | skm254 | [@SohanMads](https://github.com/SohanMads) |
| Alex Fisher | aif39 | [@alex-fishr](https://github.com/alex-fishr) |

## How to add yourself (every teammate does this once)

The MS1 handout requires a separate, correctly attributed commit from each
member, and course staff check the commit history. Do not let one person add
everybody.

First, make sure git will attribute the commit to you:

```
git config --global user.name  "Your Name"
git config --global user.email "the email on your GitHub account"
```

The email matters. If it is not an email GitHub knows about, the commit will not
be linked to your account and the attribution check can fail. You can add or
confirm addresses at https://github.com/settings/emails

Then add your row and push:

```
git clone https://github.com/victorzhu443/cs3110-team-project-64.git
cd cs3110-team-project-64
# edit README.md: add one row to the Team members table
git add README.md
git commit -m "Add <Your Name> (<netid>) to team members"
git push
```

Finally, confirm your commit shows your name and avatar at
https://github.com/victorzhu443/cs3110-team-project-64/commits/main

If two people edit the table at once, git will report a conflict in README.md.
Keep both rows, then `git add README.md` and `git commit`.

## Repository layout

The game modules are in `lib/`. The browser version is `bin/web/main.ml`, with
its page in `public/`, and the terminal version is `bin/main.ml`. The tutorial
levels are `levels/tutorial01.lvl` to `levels/tutorial05.lvl`; the `Tutorials`
module builds them into the program.

## Running the tests

The tests use OUnit. If `dune test` reports that `ounit2` is missing, run
`opam install ounit2`.

From the repository root:

```
dune build            # compile everything
dune test             # run every test file in test/
dune test --force     # run them again even if nothing changed
```

Each test file prints one dot per passing test, then a line such as
`Ran: 5 tests in: 0.10 seconds.` followed by `OK`. A failure prints `FAILED`,
the name of the failing test, and its message. To run a single file, for
example the generator's tests:

```
dune exec test/test_generator.exe
```

There is one test file per module, `test/test_<module>.ml`. Helpers shared by
several files are in `test/test_util.ml`. Expected answers are worked out by
hand from a drawing of the board, or are properties that must hold for every
input. They are never copied from what the code printed.

## Build and play

See [INSTALL.md](INSTALL.md) for a clean OPAM setup and a Tutorial 1 walkthrough
for the browser game and terminal fallback.

From the repository root, activate your course OPAM switch and run:

```sh
opam install ounit2 js_of_ocaml js_of_ocaml-compiler
dune build
```

Open `_build/default/public/index.html` in your browser and choose one of the
five embedded levels from **Tutorial**. Choose a piece and its orientation,
color, or shiny face, then select a cell to place it. Filters are colored
squares, and the bright line on a one-sided mirror marks its reflective side.
**Rotate** turns mirrors and splitters. **Remove** returns any placed piece to
your inventory. Light every target to win.

To generate a puzzle in the browser, enter a whole-number seed, select **Easy**,
**Medium**, or **Hard**, and click **Generate**. **Restart** resets the
current puzzle. Choose a level from **Tutorial** to leave the generated puzzle.

Use **Hint** in the browser or type `hint` in the terminal to ask for a
suggested placement. A displayed hint counts once and leaves the board and move
count alone. Tutorials 3–5 use filters or one-sided mirrors and are playable in
the browser. Terminal placement and hints support mirrors and splitters.

The browser keeps the fewest moves and fewest hints for each solved puzzle in
local storage. The terminal stores its own results in `~/.lumen-progress`.
Set `LUMEN_PROGRESS_FILE` to use a different file.

For the terminal version, run:

```sh
dune exec ./bin/main.exe -- levels/tutorial01.lvl
```

Set `NO_COLOR=1` before `dune exec` for plain-text output. The grid uses `@`
for the source, `o` for a dark target, and `*` for a lit target. To solve the
tutorial, direct the white light to both targets using the splitter and
mirror in your inventory. The game prints `You solved the level!` when both
targets are lit. See the [tutorial play-through](docs/TUTORIAL-PLAYTHROUGH.md)
for a recorded solution.

Type one command per line. Use zero-based coordinates,
with the row first. The top-left cell is row 0, column 0.

| Command | Action |
|---|---|
| `place ROW COL PIECE ORIENTATION` | Place a `mirror` or `splitter` in an empty cell. |
| `rotate ROW COL` | Turn a placed piece 45 degrees clockwise. |
| `remove ROW COL` | Take a placed piece off the board and return it to your inventory. |
| `hint` | Ask for a suggested placement using the pieces left. |
| `help` | Show the available commands. |
| `quit` | Exit the game. |

Use `-` for horizontal, `/` for slash, `|` for vertical, and `\` for
backslash. For example, `place 1 2 mirror /` places a slash mirror in the
second row and third column. Each successful placement, rotation, or removal
counts as one move.

## Documents

- [Team contract](docs/TEAM-CONTRACT.md) — how we work together, plus the
  responsibility table. The project handout asks us to keep that table shared
  and up to date, so it explains what each member actually delivered by the end.
- [MS1 checklist](docs/MS1-CHECKLIST.md) — what the report must contain, from
  the official template, and what is still outstanding.
- [AUTHORS.md](AUTHORS.md) — contributing authors, libraries, adapted sources,
  assets, and AI use. Required by the project handout and included in the MS2
  and MS3 submission ZIPs.
- [Rules for coding agents](AGENTS.md) — what every teammate's coding agent
  must follow: attribution, who decides what, pull requests, tests.
- [MS2 plan](docs/MS2_PLAN.md) — scope, tasks, handoffs and reviewers for MS2.
- [MS2 checklist](docs/MS2-CHECKLIST.md) — the 16 handoffs.
- [MS3 checklist](docs/MS3-CHECKLIST.md) — the MS3 handoffs.
- [Level format](docs/LEVEL-FORMAT.md) — how level files are written, and the
  tutorial solutions.
- [Decisions](docs/DECISIONS.md) — what we decided, the alternatives, and why.
- [AI log](docs/AI-LOG.md) — one row per pull request on how AI was used and
  checked.

## Milestones

| Milestone | Due | Weight | Deliverable |
|---|---|---|---|
| MS1 Startup | Wed Nov 4, 9:00 pm | 2% | `MS1Report.pdf` on Gradescope, 3-4 pages |
| MS2 Work in Progress | Mon Nov 23, 9:00 pm | 4% | `source.zip` + `MS2Report.pdf`, about 6 pages |
| MS3 Release | Mon Dec 7, 9:00 pm | 8% | `source.zip` + `MS3Report.pdf` + `INSTALL.md` + video + `gallery.yaml` |

Peer evaluations are a further 4%. Every report must begin with the team name,
members and NetIDs, project title, and a clickable URL for this repository.

MS2 and MS3 are graded from the uploaded ZIP rather than from this repository,
so the repo can keep moving while a milestone is under review. The ZIP must
leave out build output, local OPAM switches and git metadata, which is what the
`.gitignore` here is for.

## Requirements to keep in mind as we build

- A **new** OCaml project. Not a continuation of a course assignment, and not
  work submitted for another course.
- Target scope comparable to **A1 and A2 combined**, independent of team size.
- One application whose parts work together, requiring the team to agree on how
  the pieces fit. A menu over separate programs does not qualify.
- An `.mli` with OCamldoc specifications for every implementation module, except
  the main driver and test modules.
- An automated suite runnable with `dune test`, using OUnit and/or Cram.
- Important behavior testable separately from the interface.
- `AUTHORS.md` kept current.

## Course requirements this repository satisfies

- Public on github.com, so course staff can read it without individual
  invitations. MS2 and MS3 both say to keep the access arrangement set up for
  MS1, so this host is fixed for the whole project.
- A README naming the team and its members.
- One separate, correctly attributed commit per member.
- `AUTHORS.md` identifying contributing authors and acknowledging sources.
