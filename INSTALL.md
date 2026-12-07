# Install and play Lumen

## Requirements

- macOS or Linux with OPAM and the standard native build tools (`cc`, `make`,
  and `patch`). This guide was checked on Apple silicon macOS 15.7.3 with
  OCaml 5.3.0 and Chrome. Linux still needs an independent check.
- A modern browser for the graphical game. The terminal version works with the
  same build.
- Internet access for the initial OPAM install. The game runs locally after it
  is built.
- Git, to clone the repository. If you start from a source ZIP instead, you do
  not need it.

On macOS, run `xcode-select --install` if the command-line build tools are
missing. On Linux, install OPAM, a C toolchain, `make`, and `patch` through
your distribution's package manager.

## Build from a fresh switch

From a source ZIP, extract it and change into the directory containing this
file and `dune-project`. For a fresh checkout, run:

```sh
git clone https://github.com/victorzhu443/cs3110-team-project-64.git
cd cs3110-team-project-64
```

Run the following commands from that directory. If this is your first time
using OPAM, run `opam init --bare -y` first.

```sh
opam switch create lumen-ms3 ocaml-base-compiler.5.3.0 -y
opam install --switch=lumen-ms3 -y dune ounit2 js_of_ocaml js_of_ocaml-compiler
opam exec --switch=lumen-ms3 -- dune build
opam exec --switch=lumen-ms3 -- dune test
```

The tests should finish with `OK` for each suite. Dune builds the game,
OUnit runs the tests, and js_of_ocaml compiles the browser runner to JavaScript.

Dune remembers test results, so running `dune test` again with nothing changed
prints nothing and still succeeds. To run every suite again and see each `OK`,
use `opam exec --switch=lumen-ms3 -- dune test --force`.

`opam switch create` also makes `lumen-ms3` your current switch: plain `opam`
commands, and new shells that load OPAM's environment, use it from now on. The
commands above name the switch, so they do not rely on this. To go back to the
switch you had before, run `opam switch <name>`; `opam switch list` shows the
names.

Two more OPAM packages are optional, and you need neither to build, test or
play: `bisect_ppx`, only to reproduce our test coverage figures, and
`js_of_ocaml-ppx`, only to rebuild the solver benchmark in
`docs/investigations/solver-timing/jsoo/`. No `dune` file in this repository
names either one.

## Play in the browser

Open `_build/default/public/index.html` directly as a local file in your
browser. On macOS, run `open _build/default/public/index.html` from the project
root. You can also use your browser's **Open File** command. The HTML uses the
other files in that directory, so open it in place.

The game opens on Tutorial 1. Coordinates start at zero, with row before
column and the top-left cell at `(0, 0)`.

1. In **Place** mode, choose **Splitter** and **Backslash**, then select row 1,
   column 3. The splitter lights one target and lets the beam continue.
2. Choose **Mirror** and keep **Backslash**, then select row 1, column 5.
   The second target lights and the game reports **You solved the level!** in
   two moves.
3. Use **Restart** to replay the tutorial. **Rotate** turns a placed piece and
   **Remove** returns it to your inventory.

## Play in the terminal

From the same directory:

```sh
opam exec --switch=lumen-ms3 -- dune exec ./bin/main.exe -- levels/tutorial01.lvl
```

Type the following two lines at the `lumen>` prompts. The ending backslash
on each line is the piece orientation.

```text
place 1 3 splitter \
place 1 5 mirror \
```

The terminal should report two moves and print `You solved the level!`.
Type `help` to see available commands, or `quit` to exit an unfinished game.
Set `NO_COLOR=1` before the launch command if you want plain output.

The terminal can place only mirrors and splitters, so Tutorials 3 to 5, which
need a filter or a one-sided mirror, can be solved only in the browser.

After a win, the terminal saves your best move and hint counts for that level
in `~/.lumen-progress`, or in the file named by `LUMEN_PROGRESS_FILE` if you set
it. The next time you open the same level, it prints `Best moves:` and
`Best hints:` before the board.

## Independent fresh-switch check (AKS-5)

Akshay Joshi should follow this guide from a fresh clone with a fresh OPAM
switch, then record the results here.

| Tester | OS and architecture | OCaml version | Build, tests, and browser play-through |
|---|---|---|---|
| Victor Zhu | macOS 26.6.2, Apple silicon (arm64) | 5.3.0 (`ocaml-base-compiler`), with dune 3.24.2, ounit2 2.2.7, js_of_ocaml 6.4.1 | Fresh clone of `main` at 5808ffc and a new `lumen-ms3` switch, every command above exactly as written. `dune build` exit 0; `dune test` 8 suites OK, 384 tests; terminal walkthrough won in 2 moves; browser walkthrough won Tutorial 1 in 2 moves in Chrome. Also opened `_build/default/public/index.html` directly as a local file: the board draws. |
