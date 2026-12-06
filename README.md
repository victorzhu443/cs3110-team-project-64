# Lumen

A light-beam puzzle game for the terminal, by **Team 64 LaserTracer**.
CS 3110, Cornell University, Fall 2026.

## What this is

Lumen is a light-beam puzzle game for the terminal. Each level is a grid with light
sources, walls, and colored targets. You get a small set of pieces — mirrors to
turn a beam, splitters to send it two ways, prisms to split white light into red,
green, and blue, filters to pass one color, combiners to mix them — and you place
and rotate them until every target is lit in the right color.

What makes it worth building: the levels are **generated and proven solvable**,
not hand-designed. A generator works backwards from a seed, and a solver checks
the result, counts its solutions, and rates its difficulty. The same solver
powers progressive hints and a warning when your current placement can no longer
lead to any solution.

The backup idea, if the solver turns out to be too slow, is a terminal Texas
Hold'em game against computer opponents.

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

The terminal game is in `bin/main.ml`, the game modules are in `lib/`,
and the tutorial level is in `levels/tutorial01.lvl`.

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
dune build @test/runtest-test_generator --force
```

Replace `test_generator` with the file's name, without `.ml`. This works on
every dune version our switches use. (`dune test test/test_generator.ml` needs a
newer dune than some of us have.) Don't use `dune exec` for this. The level and
solver tests read `levels/tutorial01.lvl` relative to the build folder that dune
runs tests in. So `dune exec test/test_level.exe` or
`dune exec test/test_solver.exe` from the repository root fails tests that pass
under `dune test`.

There is one test file per module, `test/test_<module>.ml`. Helpers shared by
several files are in `test/test_util.ml`. Expected answers are worked out by
hand from a drawing of the board, or are properties that must hold for every
input. They are never copied from what the code printed.

## Build and play

From the repository root, activate your course OPAM switch and run:

```sh
opam install ounit2 js_of_ocaml js_of_ocaml-compiler
dune build
```

Open `_build/default/public/index.html` in your browser. The tutorial is
embedded in the build and works from a local file. Choose a piece and
orientation, then select a cell to place it. Switch to **Rotate** or
**Remove** to change a placed piece. Light both targets to win.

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
- [Decisions](docs/DECISIONS.md) — what we decided, the alternatives, and why.
- [AI log](docs/AI-LOG.md) — one row per pull request on how AI was used and
  checked.

## Milestones

| Milestone | Due | Weight | Deliverable |
|---|---|---|---|
| MS1 Startup | Wed Nov 4, 9:00 pm | 2% | `MS1Report.pdf` on Gradescope, 3-4 pages |
| MS2 Work in Progress | Mon Nov 23, 9:00 pm | 4% | `source.zip` + `MS2Report.pdf`, about 6 pages |
| MS3 Release | see Canvas | 8% | `source.zip` + `MS3Report.pdf` + `INSTALL.md` + video + `gallery.yaml` |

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
