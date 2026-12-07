# Decisions

What the team has decided about the design and the process, and what is still
open. When a pull request or a group-chat discussion settles a question, add an
entry: what was decided, the alternatives, why, and who agreed. D1–D16 come from
section 4 of [the MS2 plan](MS2_PLAN.md); where the two differ, this file is
the current record.

- **DECIDED**: fixed unless the team agrees otherwise.
- **PROVISIONAL**: in force as the default until the team discusses it.
- **OPEN**: not decided yet; owner and date in "Still open" below.
- **PROPOSED**: drafted with a recommended answer; becomes DECIDED once every
  owner named in the entry has said yes.
- **CHANGED by Dn**: was decided, and the later decision Dn changed part of it.
  The entry stays as the record of what was agreed then; Dn says what holds now.
- **DECIDED by Dn**: was open or proposed, and the later decision Dn settled it.

## Register

| # | Decision | Status |
|---|---|---|
| D1 | Beams travel in eight directions in the shared type, as promised in MS1. The MS2 level only needs straight beams. | DECIDED |
| D2 | A color is three on/off channels: red, green, blue. White is all three on. | DECIDED |
| D3 | MS2 pieces: source, wall, target, mirror, splitter. Prism, filter and combiner wait for MS3 and appear in the report as proposed. | CHANGED by D32 |
| D4 | The board hides its representation and is never changed in place. Every move returns a new board. | DECIDED |
| D5 | Rules: a target lights only on an exact color match; a target absorbs the beam; a beam ends at the board edge. | CHANGED by D21 (targets no longer absorb) |
| D6 | Level files are a plain-text grid written by hand, with no library. A bad file returns an error value, not an exception. | DECIDED |
| D7 | Alex owns game state (current board, pieces left, move count, win check), as part of "game shell." It is testable without the screen. This is an addition to the MS1 responsibility table and is recorded as such in report section 03. | DECIDED |
| D8 | The MS2 slice is exactly the MS1 "Where we'll start" text (section 6 of the plan). | DECIDED |
| D9 | Sohan's generator in MS2: backwards construction plus a test over many seeds. Playing a generated level with `--seed` is a stretch goal. | DECIDED |
| D10 | Screen for MS2: plain colored text and typed commands, no library. Whether `notty` or `minttea` is needed at all is open (O2). | CHANGED by D31 (O2 resolved) |
| D11 | Akshay creates the dune project as the first handoff on Wednesday, with Victor reviewing. Each owner then adds their own `.mli` with a stub so everything compiles. | DECIDED |
| D12 | OUnit only. One test file per module. | DECIDED |
| D13 | AI-written tests: the human works out expected answers by hand from the level drawing; solver answers are verified by running the tracer; agents never get expected values by running the code. | DECIDED (confirmed at the Nov 17 kickoff; addition in D23) |
| D14 | The two-reviewer rule starts Wed Nov 18; the backup owner is always one of the two; reviews happen the same day; Victor protects `main`; agent rules go in `AGENTS.md`. | DECIDED |
| D15 | No AI attribution on commits or pull requests. Agents raise this with their human before the first commit. AI use is disclosed in `AUTHORS.md`, `docs/AI-LOG.md` and the report. | DECIDED |
| D16 | The eight existing co-author lines on Victor's Nov 2–4 commits: whether to remove them. Rewriting shared history is risky while MS1, which checks commit attribution, is ungraded (plan section 11). | DECIDED by D33 (O4 resolved) |
| D17 | The game is called Lumen; the library is `lumen`. | DECIDED |
| D18 | Pull requests are merged with an ordinary merge commit. | DECIDED |
| D19 | The shared contract (plan section 5) is ratified with no edits and frozen for MS2. | DECIDED |
| D20 | MS2 is submitted on Gradescope by Mon Nov 23, 9:00 pm. | DECIDED |
| D21 | Beams pass through targets; a target lights when the mix of every beam through it exactly equals its color. | DECIDED |
| D22 | Tracer rules for paths, mirrors, sources, crossings and splitters. | DECIDED |
| D23 | An agent may cross-check hand-worked expected answers after the human has written theirs. | DECIDED |
| D24 | The terminal uses zero-based, row-first coordinates and counts each successful board edit as one move. | DECIDED |
| D25 | A looping beam stops before it repeats a cell and direction, and ends as a loop. | CHANGED by D37 (loop check by color) |
| D26 | A splitter hit edge-on sends one beam; a splitter hit square-on sends one on and one back. | DECIDED |
| D27 | A board with no targets counts as all lit. | DECIDED |
| D28 | The shape of the trace result, and tracing a grid without a board. | CHANGED by D35, D36 (two more stop reasons) |
| D29 | The terminal uses a glyph per board cell and ANSI color, with a plain-text render option. | DECIDED |
| D30 | The terminal takes a level path and ends the session on a win, quit, or end of input. | DECIDED |
| D31 | MS3 front-end: the browser, through `js_of_ocaml`, with the terminal as a fallback. | DECIDED |
| D32 | MS3 pieces: filter and one-sided mirror. Prism and combiner are cut. | DECIDED |
| D33 | The Nov 2–4 commit history stays as it is. | DECIDED |
| D34 | `gallery.yaml` sets `publish: true`. | DECIDED |
| D35 | Tracer rules for filters: keep the shared channels; stop with `Filtered_out` if none are left. | DECIDED |
| D36 | Tracer rules for one-sided mirrors: the shiny face acts like a mirror; the back stops a beam with `Hit_mirror_back`. | DECIDED |
| D37 | The loop check holds cell, direction and color (changes D25; resolves the splitter loop question). | DECIDED |
| D38 | Filter and one-sided mirror: constructor shapes, level characters, rotation, and no turning a filter. | PROPOSED |
| D39 | Saved progress is plain text: a version line, then one line per solved level with its fewest moves and hints. | DECIDED (both front ends built on it in #39) |
| D40 | Generator difficulty presets (Easy, Medium, Hard), decoy walls off every beam, and `generate` reading its own text through `Level.of_string`. | DECIDED |
| D41 | Pruning is complete only because of the exhaustive fallback, not because of piece order. Choosing the next piece by kind is cut. | DECIDED |

## Decisions since Nov 17

### D17 — The game is called Lumen (resolves O3)

- **What:** the game's name is Lumen. The Dune library is `lumen` (AKS-1,
  pull request #1); the program stays `bin/main.exe`.
- **Alternatives:** none recorded.
- **Why:** it had been the working name since MS1; the team confirmed it.
- **Who agreed:** the team, at the Tue Nov 17 kickoff.

### D18 — Ordinary merge commits (resolves O8)

- **What:** pull requests are merged with a regular merge commit, not squashed
  or rebased.
- **Alternatives:** squash merge; rebase merge.
- **Why:** each member's own commits stay on `main` under their own name, which
  is how course staff see who did what.
- **Who agreed:** Victor, as git lead and owner of O8.

### D19 — Shared contract ratified (resolves O11)

- **What:** the project layout, the `Types` module, the module table and the
  cross-module rules in section 5 of the plan are frozen for MS2 as written.
  A change needs a post in the group chat and a yes from every owner whose
  module uses the thing being changed.
- **Alternatives:** none; no edits were proposed.
- **Who agreed:** the team, at the Tue Nov 17 kickoff.

### D20 — Submission time (resolves O7)

- **What:** `MS2Report.pdf` and the ZIP are due on Gradescope by Mon Nov 23,
  9:00 pm. The team target stays Sat Nov 21 for the working slice.
- **Who confirmed:** Anvi.

### D21 — Targets let beams pass; exact-mix lighting (changes D5)

- **What:** a beam passes through a target and keeps going. A target lights when
  the colors of every beam passing through it, OR-ed channel by channel, exactly
  equal the target's color (red + green = yellow lights a yellow target; a stray
  green beam through a red target makes yellow, so it stays dark). The rest of
  D5 stands: a beam ends at the board edge.
- **Alternatives:** targets absorb (the old D5); a target lights if any one beam
  matches (no mixing); a target lights if the mix contains its color.
- **Why:** it is the look the team wants for the game, colored targets become
  real puzzles, and it keeps D5's exact match. "Contains" was rejected because a
  white beam would light every target and MS3's prism and filter would lose their
  purpose. Mixing at targets overlaps with the MS3 combiner; revisit in the MS3 plan.
- **Who agreed:** the team, in the group chat, Nov 18.
- **What follows:** lighting is not one-way. Adding a beam can turn a lit
  target dark (a red target lit by red goes dark when a blue beam also crosses
  it). So the win check is made after every move, not once a target lights;
  backwards construction must make a target the mix of every beam through its
  cell; and the solver cannot stop early because a target is lit. Raised by
  Victor on #6.

### D22 — Tracer rules

Decided by Anvi as tracer owner (plan section 5.4) and shared with the team on
Nov 18. They go into the `tracer.mli` comments.

- A beam's path starts in its source's own cell and ends in the cell that stopped
  it (a wall, a mirror edge); at the board edge it ends in the last cell on the
  board.
- A mirror hit edge-on (the beam moves along the mirror's line) stops the beam,
  like a wall. *Alternative:* pass through.
- A mirror hit square-on bounces the beam straight back. *Alternative:* stop.
- Mirrors reflect from both faces in MS2. One-sided mirrors are proposed for MS3;
  they change `Types`, so they need every owner's yes then.
- A beam entering any source's cell, its own included, passes through.
  *Alternative:* the source blocks it.
- Beams that cross outside a target pass through each other untouched.
- A splitter sends one beam straight on and turns a second beam exactly as a
  mirror of the same orientation would; both keep the incoming color.

### D23 — Agents may cross-check expected answers (adds to D13)

- **What:** after the human has written their own expected answers, the agent
  may work them out independently, by reasoning and never by running code, for
  comparison. The human settles any difference. The pull request's AI-log row
  says the answers were cross-checked.
- **Why:** a second, independent check of hand-worked answers, without the
  implementation deciding what is "right".
- **Who agreed:** the team, Nov 18.

### D24 — Terminal commands (ALX-1)

- **What:** `place ROW COL PIECE ORIENTATION`, `rotate ROW COL`,
  `remove ROW COL`, `help`, and `quit`. Coordinates are zero-based and
  row-first. Piece names are `mirror` and `splitter`. Orientations use the
  symbols shown in the README. Every successful board edit counts as one
  move. The executable handles help and quit.
- **Alternative considered:** one-based player coordinates.
- **Why:** zero-based, row-first coordinates match `Types.pos` and the level
  file coordinates. The orientation symbols match the level format.
- **Who agreed:** Alex, the game and terminal UI owner, on Nov 20.

ALX-2 clarifications from Alex on Nov 21:

- Coordinates use nonnegative decimal integers.
- Placement checks the board before checking inventory. Removing a piece
  returns it in the orientation it had in the starting inventory.
- Invalid commands prompt the player to type `help`. An empty inventory
  names the unavailable piece kind. Board errors keep the Board wording.

Since then:

- D32 added the filter and the one-sided mirror. The terminal still parses
  only `mirror` and `splitter` (`Game.parse_command`), so those two pieces can
  be placed only in the browser.
- #39 added a `hint` command. `bin/main.ml` handles it before
  `Game.parse_command`: it asks `Solver.hint`, shows the hint only when it
  names a mirror or a splitter, and does not count as a move.

### D25 — Loops (resolves L1)

- **What:** a beam whose next cell is one it already entered travelling the
  same way stops where it is. That cell is not listed again; the ending's
  reason is `Looped` and its `last` is the last cell of the path.
- **Alternatives:** list the repeated cell once more; record no separate
  reason.
- **Why:** every cell in the path is one the beam really lit, and a loop is
  visible in the result without comparing cells.
- **Who agreed:** Anvi as tracer owner, accepting Victor's version in #6
  (Nov 20).

### D26 — Splitters edge-on and square-on (resolves S2/S3)

- **What:** these follow from D22's splitter rule (the turned beam goes where a
  mirror would send it). Edge-on, the turned beam and the straight beam are the
  same way, so one beam leaves. Square-on, one beam goes straight on and one
  comes straight back.
- **Who agreed:** Anvi, Nov 18, as part of D22.

### D27 — No targets means all lit

- **What:** `all_lit` is true on a board with no targets.
- **Alternatives:** false, so that a board must have a target to be solved.
- **Why:** "every target is lit" is true when there are none. If a level must
  have a target, that check belongs in level validation (Akshay), not in the
  tracer.
- **Who agreed:** Anvi, accepting Victor's version in #6 (Nov 20).

### D28 — The trace result (resolves the result-shape question; SOH-2)

- **What:** `Tracer.trace : Board.t -> result` wraps
  `Tracer.trace_grid ~rows ~cols ~cell_at`, so tests and the generator can
  trace a grid without a board. A `result` holds `segments` (each cell of each
  beam, with `at`, `entered`, `dir` and `color`; a cell appears once per beam
  through it), `endings` (one per beam, each splitter branch its own, with
  `last`, `heading`, `beam_color` and a `reason`: `Left_board`, `Hit_wall`,
  `Hit_mirror_edge` or `Looped`), `targets` (in reading order, each with the
  mix that reached it, or `None`) and `all_lit`.
- **Alternatives:** trace only a `Board.t`; hold a split beam as a tree.
- **Why:** the rules can be tested on a grid written as text before the board
  works, and a flat list is simple for Alex to draw and for Sohan to read
  endings from.
- **Who agreed:** Anvi as tracer owner and Victor, who wrote it (#6). Sohan
  approved #6 and builds the generator on `trace_grid` (#9).
- **Changed since:** D35 and D36 added two stop reasons, `Filtered_out` and
  `Hit_mirror_back`. `lib/tracer.mli` lists all six.

### D29 — Board rendering (ALX-3)

- **What:** The grid shows empty cells as dots, walls as hashes, sources as
  `@`, dark targets as `o`, and lit targets as `*`. Mirrors use their
  orientation symbols and splitters use distinct line glyphs. Beams follow
  their axis and use `+` where different axes cross in an empty cell. A
  piece stays visible when a beam passes through it. The inventory and
  move count appear below the grid.
- **Alternative considered:** Always include color escapes in the renderer.
- **Why:** Plain output is readable in transcripts and can be compared by
  tests. Color shows the light and target colors in the terminal.
- **Who agreed:** Alex, the terminal UI owner, on Nov 21.

Review follow-up on PR #19: Alex approved dashed beam glyphs
(`┄`, `┆`, `⋰`, `⋱`) so they remain distinct from pieces in plain text.
The renderer uses the basic eight ANSI colors for terminal compatibility.

### D30 — Terminal session (ALX-4)

- **What:** The terminal takes a level file path and redraws the board as the
  player enters commands. Invalid commands and rejected moves display the
  existing Game error messages and leave the session running. The session
  ends on `quit`, end of input, or a win. The win message is
  `You solved the level!`. Set `NO_COLOR=1` for plain output.
- **Alternative considered:** Keep accepting moves after a win.
- **Why:** Ending at the win gives the tutorial a clear finish. Plain output
  makes the play-through easy to capture and read.
- **Who agreed:** Alex, the terminal UI owner, on Nov 21.

Review follow-up on PR #21: When the inventory is empty and a placed piece
can be removed, an unsolved game tells the player how to recover.

## MS3 kickoff (ANV-1, Mon Nov 30)

Anvi proposed D31–D34 on Nov 30. All five owners said yes in the group chat,
so they are DECIDED.

### D31 — Browser front-end with `js_of_ocaml` (resolves O2; changes D10)

- **What:** in MS3, Lumen runs in the browser, compiled with `js_of_ocaml` (the
  A4 pattern). `bin/` builds the web runner with `(modes js)`. `public/dune`
  copies `main.bc.js` to `main.js` next to `public/index.html` and
  `public/style.css`. The game opens from `_build/default/public/index.html`
  with no server. The terminal program stays as a fallback. `lib/` stays pure
  OCaml and does not depend on `js_of_ocaml`. Alex lists the exact new OPAM
  packages in ALX-1, and the team agrees to them before they are added
  (`AGENTS.md`).
- **Alternatives:** keep plain terminal text (D10); `notty` or `minttea` in the
  terminal (O2); a small OCaml web server.
- **Why:** the game logic stays in OCaml and unchanged; a browser board shows
  colored beams clearly, which the terminal did not do for white; the team has
  used the A4 set-up before.
- **Who agreed:** all five owners (Akshay, Alex, Anvi, Sohan, Victor), in the
  group chat by Dec 5. Sohan also said yes in review of #23.
- **Follow-up:** Alex writes the `notty`/`minttea` close-out note for the
  report (ALX-1).

ALX-1 close-out note: The browser shell uses `js_of_ocaml` and
`js_of_ocaml-compiler` to show RGB beams on a dark board with mouse and
keyboard cell selection. The existing terminal game remains available.
This approach leaves the terminal-library investigation deferred and
adds no terminal UI library. The D31 register entry tracks formal sign-off.

### D32 — MS3 pieces: filter and one-sided mirror (changes D3)

- **What:** `Types` gains a filter and a one-sided mirror. Prism and combiner
  are not part of MS3. The exact constructors and level-file characters are in
  AKS-1 and need every owner's yes (D19). The new pieces appear first in
  hand-made tutorial levels. Generator support is optional.
- **Alternatives:** all four pieces; one piece only.
- **Why:** each piece needs a `Types` change, board and level-format work,
  hand-worked boards, tracer code and display work, and two fit the sprint. D21
  already mixes colors at targets, which covers much of what a combiner would
  add.
- **Who agreed:** all five owners (Akshay, Alex, Anvi, Sohan, Victor), in the
  group chat by Dec 5. Sohan also said yes in review of #23.

### D33 — Leave the Nov 2–4 history as it is (resolves O4 and D16)

- **What:** the eight co-author lines on the Nov 2–4 commits stay. Nobody
  rewrites `main`. AI use is disclosed in `AUTHORS.md`, `docs/AI-LOG.md` and
  the MS3 report.
- **Alternatives:** rewrite the history to remove the lines.
- **Why:** a rewrite needs a force-push to the protected `main` and breaks
  every clone and open branch.
- **Who agreed:** all five owners (Akshay, Alex, Anvi, Sohan, Victor), in the
  group chat by Dec 5, Victor as owner of O4. Sohan also said yes in review of
  #23.

### D34 — Gallery listing

- **What:** `gallery.yaml` sets `publish: true`; all five owners agreed. The
  flag's meaning is checked against the MS3 handout before the file is drafted
  (ANV-4).
- **Alternatives:** `publish: false` without asking.
- **Why:** the entry lists everyone's names, so every owner has a say.
- **Who agreed:** all five owners (Akshay, Alex, Anvi, Sohan, Victor), in the
  group chat by Dec 5. Sohan also said yes in review of #23.

## MS3 tracer rules (ANV-2, Mon Nov 30)

Decided by Anvi as tracer owner, with the hand-worked boards 14–27 in
[tracer-cases/README.md](tracer-cases/README.md). The filter's and one-sided
mirror's shapes in `Types` are part of AKS-1 and need every owner's yes (D19).

### D35 — Filter rules in the tracer

- **What:** a beam entering a filter's cell leaves in the same direction,
  keeping only the channels it shares with the filter. If no channel is left,
  the beam stops in that cell, with the reason `Filtered_out`. A filter acts
  the same on beams from every direction. The filter's own cell records the
  color that arrived; the new color starts in the next cell.
- **Alternatives:** the beam carries on as black; the stop is reported as
  `Hit_wall`; the filter's cell records the color that leaves.
- **Why:** a black beam lights nothing and only clutters the result. A
  separate reason lets the UI and the tests tell a filter from a wall.
  Recording the arriving color matches a beam that stops, whose last cell shows
  what arrived.
- **Who decided:** Anvi, as tracer owner, Nov 30. The filter's shape (any
  color, no orientation, fixed and player piece) is part of AKS-1 and needs
  every owner's yes (D19).

### D36 — One-sided mirror rules in the tracer

- **What:** a beam meets the face on the side it comes from, diagonals
  included: heading against the way the shiny face points, it hits the shiny
  face; heading with it, it hits the back; running along the line, it meets the
  mirror edge-on. The shiny face acts exactly like a two-sided mirror on that
  line (D22): it turns the beam, sends it straight back when hit square-on, and
  stops it edge-on (`Hit_mirror_edge`). A beam that hits the back stops in the
  mirror's cell, with the reason `Hit_mirror_back`.
- **Alternatives:** a beam hitting the shiny face square-on stops; the back
  lets beams through; the back stop is reported as `Hit_wall`; any diagonal hit
  stops.
- **Why:** one rule covers both kinds of mirror. The plan already says the back
  stops a beam. A separate reason lets the UI and the tests tell the back from
  a wall.
- **Who decided:** Anvi, Nov 30.

### D37 — Loop check by color (changes D25; resolves the splitter loop question)

- **What:** all branches of one source still share one loop record, but it now
  holds cell, direction and color. A beam stops as `Looped` when its next cell
  is one that a beam from the same source already entered going the same way,
  in the same color. A branch that joins a path already traced in its own color
  also ends as `Looped`.
- **Alternatives:** keep the record as cell and direction only (D25 as it is);
  keep one record per branch.
- **Why:** with MS2 pieces, every branch of a source has one color, so the old
  check could change the endings but never which targets are lit. That is why
  no failing case could be built in MS2. With filters, a branch traced later
  with more channels can be cut off where a filtered branch went first, and a
  target past that point then stays dark (board 26). Keying by color fixes
  this, and every trace still ends, because there are only cells × 8 directions
  × 8 colors possible states. One record per branch would also be correct, but
  splitters inside a loop can multiply branches.
- **Who decided:** Anvi, Nov 30. Anvi worked board 26 by hand, and an AI agent
  matched it by reasoning (D23).

### D38 — Filter and one-sided mirror in Types, Board and Level (AKS-1, AKS-2)

- **What:** `Types.piece` gains `Filter of color`, the channels it lets
  through, and `One_sided_mirror of dir`, the way its shiny face points. The
  mirror line is across that direction: a face pointing N or S lies along `-`,
  NE or SW along `\`, E or W along `|`, SE or NW along `/`. Both can be fixed
  or player pieces. `Board.rotate` turns a one-sided mirror 45° clockwise
  (N, NE, E, … NW, N), and returns the new error `Cannot_rotate` for a filter,
  so trying costs no move. A level stocks one-sided mirrors facing N. In a
  level file, the `pieces:` line takes `one-sided` and `filter-<color>`, and
  fixed new pieces use the digits `0`–`9` in the grid, defined in the legend
  as `1 = filter cyan` or `2 = one-sided NE`.
- **Alternatives:** a filter that turns like a mirror and does nothing; a
  rotate on a filter that succeeds and counts as a move; lowercase letters for
  the new pieces; a one-sided mirror stored as a line plus a side.
- **Why:** a filter has no direction, so a turn that changes nothing would
  only waste a move. Lowercase letters are already targets, and digits leave
  every existing level file valid. Storing the facing makes the tracer's front
  and back test (D36) a direct comparison.
- **Who decided:** Akshay, as Types, Board and Level owner, Dec 5, in #27.
  Anvi said yes in review (D19); waiting on the other owners.
- **Status:** PROPOSED until Alex and Sohan say yes (D19). #27 merged with
  approvals from Anvi and Victor, and `Board`, `Level`, `Game`, `Tracer`,
  `Solver`, `Render`, `Generator` and the browser front end
  (`bin/web/main.ml`) all match on these constructors. Anvi is asking Alex and
  Sohan on Dec 7; their answers go under "Who decided", and then this becomes
  DECIDED.

### D39 — Saved progress format (AKS-3)

- **What:** `Progress.to_string` writes the line `lumen-progress 1`, then one
  line per solved level, sorted by key: the level's key, a tab, the fewest
  moves, a tab, the fewest hints. A level is solved when it has a line. The UI
  chooses the keys, for example `tutorial01` or `seed 42 hard`. The fewest
  moves and fewest hints are kept apart, so they can come from different wins.
  `Progress.of_string` returns an error value for a bad header, a bad line or
  a repeated level, and never raises.
- **Alternatives:** JSON, which needs a library or a hand-written parser; one
  line per win, which grows without limit; keeping only the bests from the
  single win with fewest moves.
- **Why:** plain text needs no library in the browser build, and the version
  line lets a later format be told apart. Sorting makes the text the same for
  the same progress, which keeps tests simple.
- **Who decided:** Akshay, as Progress owner, Dec 5. Alex, who stores it in
  `localStorage` (ALX-2), was to confirm; he built both front ends on it in
  #39.
- **Status:** DECIDED. #39 merged with approvals from Anvi and Victor. The
  browser keeps `Progress.to_string`'s text in `localStorage`
  (`public/assets/ui.js`); the terminal keeps it in `~/.lumen-progress`, or the
  file named by `LUMEN_PROGRESS_FILE` (`bin/main.ml`).

## Generator presets (SOH-1, merged Dec 5)

### D40 — Difficulty presets, decoy walls and `generate`

- **What:** `Generator` has three difficulties, each a fixed set of numbers
  (`Generator.preset`):
  - Easy: 6×6, 2 pieces, mirrors only, 2 decoy walls.
  - Medium: 7×7, 3 pieces, mirrors and splitters, 4 decoy walls.
  - Hard: 8×8, 4 pieces, mirrors and splitters, 6 decoy walls.

  Decoy walls are added on top of the usual `rows * cols / 10` walls, only on
  cells no beam of the solution passes through, so they never change the
  solution. `generate ~seed ~difficulty` returns a `Level.t` by reading the
  construction's own text with `Level.of_string`, so a generated level goes
  through the same parser as a hand-made one. Its name is
  `generated-<difficulty>-<seed>`. `construct ~seed ~rows ~cols` is unchanged:
  every old seed and size gives the same level as in MS2.
- **Alternatives:** 6×6 / 8×8 / 10×10 grids; letting the generator use any
  number of pieces per difficulty; building the `Level.t` directly instead of
  parsing the text; changing `construct`'s random draws when adding presets.
- **Why:** Hard's size comes from the solver timing (VIC-6, and the second
  laptop in SOH-1). The on-beam search solves 8×8 with four pieces in
  milliseconds, but brute force doesn't finish, so 10×10 would make hints
  unsafe in the browser. Decoys make a level less obvious without making it
  harder to prove solvable. Parsing the text means the generator can't drift
  from `docs/LEVEL-FORMAT.md`. Keeping `construct` fixed keeps the seeds named
  in `docs/investigations/solver-timing.md` correct.
- **Who decided:** Sohan, as generator owner, Nov 30 (PR #24). Reviewed and
  approved by Alex and Akshay; merged Dec 5.
- **Follow-up (updated Dec 6):** the solver now uses on-beam pruning by
  default, and `Solver.hint` exists (VIC-1b/VIC-2a, #37), so Hard levels can
  have hints: the browser and the terminal both offer them (#28, #39). The
  unique-solution check (SOH-2, #38)
  is merged: `generate_unique` checks Easy levels only, because proving a
  Medium or Hard level unique takes about 20 s or more. `generate` itself is
  unchanged.

## Still open

None of the questions in this table is open any more. The rows stay as the
record of what was asked.

| # | Question | Owner | Needed by | Status |
|---|---|---|---|---|
| O5 | Handout section 07, the rubric, the report template, the ZIP's required name | Anvi | Deferred while code gets started; before H6 (Sun Nov 22, 6pm) | CLOSED: MS2 was due Mon Nov 23 (D20) and is past. `README.md`'s Milestones table records the MS2 files as `source.zip` and `MS2Report.pdf` |
| O9 | Which OPAM switch everyone builds with | Akshay, with Victor | H1a | CLOSED without a decision entry: `README.md` says to build in your course OPAM switch, and `INSTALL.md` builds from a fresh switch, `lumen-ms3`, with OCaml 5.3.0 |
| — | A splitter's branches share one loop check. Could a second branch of the same beam be wrongly cut off as a loop? Victor could not build a case where it happens (#6). **Resolved by D37.** | Anvi | ANV-8 follow-up | CLOSED by D37 |

Rule details each owner proposes in their `.mli` and records here (plan
section 5.4): which pieces rotate and through how many orientations (Akshay);
placing a piece in a source's first cell (Akshay); the level file characters
(Akshay).

### D41 — Pruning completeness comes from the fallback, not the piece order (VIC-1b)

- **What:** `Solver.solve` prunes to the cells a beam passes through, and runs
  the every-cell search whenever the pruned search returns `None`. The planned
  change to choose the next piece by kind is cut.
- **Alternatives:** choose the next piece by kind, as
  `docs/investigations/solver-timing.md` recommended; or prune without a
  fallback.
- **Why:** on-beam pruning cannot see a piece that lies on no beam in the
  finished solution, and `solver.mli` promises every piece given is placed, so
  such a piece can exist. One piece is enough to show it: a source firing into
  a target that is already lit, where the only solution parks the mirror off
  the beam. No piece order fixes that, so the fallback is what makes `solve`
  exhaustive, and the piece-order change would have cost speed on any level
  whose pieces are not all identical.
- **Who agreed:** Victor, Dec 5, as solver owner. Raised for the record because
  it reverses a recommendation already committed in the timing investigation.
