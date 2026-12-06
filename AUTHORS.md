# Authors

**Lumen** · Team 64 LaserTracer · CS 3110, Cornell University, Fall 2026

## Contributing authors

| Name | NetID |
|---|---|
| Victor Zhu | vlz3 |
| Sohan Madishetty | skm254 |
| Alex Fisher | aif39 |
| Anvi Savant | as3568 |
| Akshay Joshi | amj222 |

*Each teammate adds their own row, in their own commit, alongside the row they
add to the README.*

## Sources and acknowledgements

The project handout requires us to acknowledge adapted examples and other
sources here, and to respect the licenses of any code or assets we use. Record
anything that came from outside the team as we go, rather than reconstructing it
before a milestone.

### Libraries

OPAM packages beyond the standard library, and why we chose each one.

| Package | Used for | License |
|---|---|---|
| `ounit2` | The automated test suite run by `dune test`. The course uses OUnit, and the team agreed on OUnit only (decision D12). | MIT |
| `js_of_ocaml` | The browser front end (decision D31). The `(subdir web ...)` stanza in `bin/dune` lists it as a library; `bin/web/main.ml` uses it to export an OCaml API to JavaScript, which `public/assets/ui.js` then drives; the DOM work is all in `ui.js`. | GPL-2.0-or-later OR LGPL-2.1-or-later WITH OCaml-LGPL-linking-exception |
| `js_of_ocaml-compiler` | What `(modes js)` in `bin/dune` invokes to turn the bytecode into `main.bc.js`. A build tool rather than a library anything opens. `js_of_ocaml` depends on it at the same version, so installing `js_of_ocaml` brings it; it is named here because without it plain `dune build` fails, since `public`'s default alias depends on `main.bc.js`. | GPL-2.0-or-later OR LGPL-2.1-or-later WITH OCaml-LGPL-linking-exception |

Two notes for anyone installing from scratch. `js_of_ocaml-ppx` is a third,
separate OPAM package; nothing in `lib/`, `bin/` or `test/` needs it, and it is
required only to rebuild the browser benchmark under
`docs/investigations/solver-timing/jsoo/`. And the `cs3110-2026fa` switch also
carries `batteries`, `csv`, `lwt` and `js_of_ocaml-lwt`, none of which this
project uses — they are deliberately left out of the table above so a grader
does not install them for nothing. `bisect_ppx` is a
separate case: it is needed only to reproduce our coverage figures, not to build
or test, and it appears in no `dune` file, so `dune build` and `dune test` work
without it. The one coverage finding on record is the AI-log row for SOH-3,
where Bisect showed no test called `Generator.string_of_error`.

### Adapted code and examples

Anything taken or adapted from a tutorial, textbook, lecture demo, Stack
Overflow answer, or library documentation. Give the source and say what was
adapted.

- *(none yet)*

### Assets

Images, sounds, fonts, or data files that the team did not create, with their
source and license.

- *(none yet)*

### AI assistance

The course permits AI assistance and asks us to describe our use of it in the
milestone reports. Each of us remains responsible for the correctness of what we
submit and must be able to explain how it works. Our team contract records how
we disclose assisted work and who reviews it.

Summarize AI use per component here, from your rows in
[docs/AI-LOG.md](docs/AI-LOG.md). **Fill in your own rows before Sat Nov 21.**
Write "none" if you did not use AI for that component. "Who reviewed it" names
the two pull-request reviewers.

| Component | Member | How AI was used | Who reviewed it |
|---|---|---|---|
| Board and level files | Akshay Joshi |  |  |
| Beam tracer | Anvi Savant | **MS2.** Claude Code drafted the tracer changes for color mixing and edge-on stops, the write-up and pictures of the 17 hand-worked boards, and the tests built from them. Anvi decided every rule and worked every answer by hand first; the agent then worked them by reasoning, not by running code, and all 17 matched. Rows for #6, #8 and #12 in the AI log **MS3.** Claude Code drew boards 14–27, drafted D35–D37, and wrote the filter, one-sided mirror and loop-check changes and their tests. Anvi decided every rule and worked all 17 MS3 boards by hand first; the agent's answers, worked by reasoning, all matched, and the tests copy Anvi's answers. Rows for #26 and #32 in the AI log | Sohan Madishetty, Victor Zhu; Alex Fisher (#26) |
| Solver | Victor Zhu | **MS2.** Claude Code drafted `apply`, `solve`, their interface comments and eight level tests, and proposed the expected answers by reasoning from the drawings; Victor checked all eight against the drawings before the tests were run. It also drafted the timing harness and write-up, which Victor read, checking the four-mirror argument against the drawings. **MS3.** Claude Code wrote on-beam pruning as the default with the every-cell fallback, `hint`, `count_solutions` and `is_dead_end`, `rotations` for the filter and the one-sided mirror, the tutorial end-to-end test, and the browser benchmark under `docs/investigations/solver-timing/jsoo/`. Further agents were then set on the result to break it rather than approve it, and found six defects in the implementation, two timing figures quoted as measured that appear nowhere in the repository, and that recommendation 2 of Victor's own MS2 investigation was wrong — he worked its counterexample through by hand before accepting it and cutting the change (D41). Victor derived every expected value by hand from `tracer.mli` and `board.mli` before any test ran (D13) and ran the browser measurements himself in Chrome. Rows for #16, #17, #34, #35, #36 and #37 in the AI log | Sohan Madishetty, Anvi Savant |
| Generator and test harness | Sohan Madishetty | Claude Code wrote the generator, its seed tests and the shared test helpers, and drafted the pull request descriptions. Sohan read the code and ran `dune test`; the tests check properties from `generator.mli` over seeds 1 to 200 (D13). Rows for #3 and #9 in the AI log | Alex Fisher, Akshay Joshi |
| Game state and terminal UI | Alex Fisher | Codex drafted the game and render interfaces, the game state and command parser, the renderer, the terminal loop, their tests and the README instructions, and worked out the tests' expected results from the level drawing. Alex chose the command syntax, error wording, display glyphs and exit behavior. Rows for #10, #18, #19 and #21 in the AI log | Sohan Madishetty, Anvi Savant |
| Project documents and planning | Anvi Savant | **MS2.** Claude drafted the MS2 plan, the pull-request template, the decision record, the agent rules, the MS2 checklist and the AI log's introduction from decisions already made. Anvi made each decision and reviewed and edited every file before it was committed. Rows for the plan, #2, #7 and #11 in the AI log **MS3.** Claude Code drafted D31–D34, the outlines of the MS3 plan and checklist, and the sign-off changes. Anvi made each decision, all five owners agreed to D31–D34 in the group chat, and Anvi read every change before it was committed. Rows for #23 and #31 in the AI log | Sohan Madishetty, Victor Zhu; Alex Fisher (#23) |
| Repository and MS1 set-up | Victor Zhu | Claude drafted the README, team contract, `AUTHORS.md`, MS1 checklist and their commit messages in eight commits (Nov 2–4). Rows in the AI log | none (before the pull-request rule) |
