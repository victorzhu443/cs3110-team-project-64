# Solver timing: brute force against beam pruning (VIC-6)

**Question.** How long does `Solver.solve` take on the board sizes and piece
counts we expect, and how much does the pruning hook (`?candidates`) buy?

**Answer in one line.** Brute force is fine up to 6×6 with three pieces (under
five seconds), slow at 8×8 with three (up to half a minute) and does not finish
8×8 with four mirrors within a minute. Offering only the cells a beam passes
through cuts the traces by a factor of about 200 to over 20 000 on nine of the
ten levels and solves every level here in under 0.03 s; on the tenth, 6×6 seed
1, it costs 124 traces where brute force needed 16. Pruning should be the
default in MS3.

## Set-up

- Branch `victor/solver-timing` on top of `victor/solver-solve` (#16), commit
  `c3dbca1`: `Solver.solve` as merged, `Tracer.trace`, `Board`, `Level`,
  `Generator`.
- Apple M5 Pro, 24 GB, macOS 26.6.2, OCaml 5.3.0, dune 3.24.2, native build.
- Times are CPU seconds (`Sys.time`); each run gives up after 60 s.
- Harness: [`solver-timing/bench.ml`](solver-timing/bench.ml) and
  [`solver-timing/levels.ml`](solver-timing/levels.ml). See "Reproducing"
  below.

`bench.ml` also prints the cost of one trace of the tutorial board (6×7, three
walls, two targets) before its table; that single-trace line is not reproduced
here. A search step, which applies the placements and then traces, costs
4.6–4.8 µs on the 6×6 levels and 7.5–8.4 µs on the 8×8 ones: CPU seconds
divided by traces on the every-cell rows of the first table below, leaving out
6×6 seed 1, which reads 0.000 s.

## Method

Each level is searched twice with `Solver.search` over `Board.empty_cells`,
using the same goal predicate as `Solver.solve` (apply the placements, trace,
read `all_lit`):

- **every cell** – the default `?candidates`: every remaining empty cell is
  tried. This is what `solve` did when these numbers were taken, and what its
  second pass still does once VIC-1b lands.
- **on a beam** – `?candidates` returns only the remaining cells that some beam
  passes through on the board with the pieces placed so far. A piece anywhere
  else cannot change the light.

The harness counts **traces** (calls of the goal predicate) and CPU seconds.
Every solution the search returns is applied and traced again before it is
counted as found, so the numbers never rest on the search's own word.

### Levels

- **2 and 3 pieces: generated.** `Generator.construct ~seed ~rows ~cols`, the
  first seeds from 1 upward whose level has that many pieces: 6×6 seeds 1, 2
  (two pieces) and 3, 5 (three); 8×8 seeds 4, 5 (two) and 1, 2 (three). The
  same seed gives the same level on the same OCaml version; `levels.ml` prints
  them. Most mix a splitter with mirrors.
- **4 pieces: hand-drawn**, because the generator stops at three. Walls close
  every shorter route, so all four mirrors are needed: the beam can only reach
  the target travelling west out of the bottom-right corner, and getting there
  from a source firing east along the top row takes four turns (south, east,
  south, west). Intended solutions: 6×6 `\` (0,2), `\` (2,2), `\` (2,5),
  `/` (5,5); 8×8 `\` (0,4), `\` (3,4), `\` (3,7), `/` (7,7).

```
6×6                 8×8
A..#..              A....#..
......              ........
......              ........
......              ........
....#.              ........
...#a.              ........
                    ......#.
A = source E red    .....#a.
a = target red
```

## Results

| level | pieces | search | traces | CPU s | result |
|---|---|---|---|---|---|
| 6×6 seed 1 | 2 | every cell | 16 | 0.000 | found |
| 6×6 seed 1 | 2 | on a beam | 124 | 0.001 | found |
| 6×6 seed 2 | 2 | every cell | 6 048 | 0.028 | found |
| 6×6 seed 2 | 2 | on a beam | 4 | 0.000 | found |
| 6×6 seed 3 | 3 | every cell | 1 035 088 | 4.750 | found |
| 6×6 seed 3 | 3 | on a beam | 170 | 0.001 | found |
| 6×6 seed 5 | 3 | every cell | 353 418 | 1.665 | found |
| 6×6 seed 5 | 3 | on a beam | 1 710 | 0.009 | found |
| 6×6 hand-drawn | 4 | every cell | 1 783 264 | 8.502 | found |
| 6×6 hand-drawn | 4 | on a beam | 132 | 0.001 | found |
| 8×8 seed 4 | 2 | every cell | 16 272 | 0.125 | found |
| 8×8 seed 4 | 2 | on a beam | 28 | 0.000 | found |
| 8×8 seed 5 | 2 | every cell | 17 920 | 0.137 | found |
| 8×8 seed 5 | 2 | on a beam | 30 | 0.000 | found |
| 8×8 seed 1 | 3 | every cell | 88 454 | 0.716 | found |
| 8×8 seed 1 | 3 | on a beam | 140 | 0.002 | found |
| 8×8 seed 2 | 3 | every cell | 3 724 998 | 31.328 | found |
| 8×8 seed 2 | 3 | on a beam | 2 720 | 0.029 | found |
| 8×8 hand-drawn | 4 | every cell | 7 992 750 | 60.000 | **not finished** |
| 8×8 hand-drawn | 4 | on a beam | 348 | 0.003 | found |

### A second laptop (MS2 SOH-5, re-checked for MS3 SOH-1)

Sohan re-ran the harness unchanged on Nov 22, at commit `cc4538a` (#17): Apple
M4, 16 GB, macOS 27.0.1, OCaml 5.3.0, dune 3.24.2. The harness's single-trace
line from that run is not reproduced here either.

| level | pieces | search | traces | CPU s | result |
|---|---|---|---|---|---|
| 6×6 seed 1 | 2 | every cell | 16 | 0.000 | found |
| 6×6 seed 1 | 2 | on a beam | 124 | 0.001 | found |
| 6×6 seed 2 | 2 | every cell | 6 048 | 0.023 | found |
| 6×6 seed 2 | 2 | on a beam | 4 | 0.000 | found |
| 6×6 seed 3 | 3 | every cell | 1 035 088 | 3.558 | found |
| 6×6 seed 3 | 3 | on a beam | 170 | 0.001 | found |
| 6×6 seed 5 | 3 | every cell | 353 418 | 1.234 | found |
| 6×6 seed 5 | 3 | on a beam | 1 710 | 0.007 | found |
| 6×6 hand-drawn | 4 | every cell | 1 783 264 | 6.380 | found |
| 6×6 hand-drawn | 4 | on a beam | 132 | 0.001 | found |
| 8×8 seed 4 | 2 | every cell | 16 272 | 0.098 | found |
| 8×8 seed 4 | 2 | on a beam | 28 | 0.000 | found |
| 8×8 seed 5 | 2 | every cell | 17 920 | 0.104 | found |
| 8×8 seed 5 | 2 | on a beam | 30 | 0.000 | found |
| 8×8 seed 1 | 3 | every cell | 88 454 | 0.537 | found |
| 8×8 seed 1 | 3 | on a beam | 140 | 0.001 | found |
| 8×8 seed 2 | 3 | every cell | 3 724 998 | 23.747 | found |
| 8×8 seed 2 | 3 | on a beam | 2 720 | 0.022 | found |
| 8×8 hand-drawn | 4 | every cell | 10 121 155 | 60.000 | **not finished** |
| 8×8 hand-drawn | 4 | on a beam | 348 | 0.003 | found |

- **The traces match.** On the 19 searches that finished, the trace counts are
  the same as in the first table and every answer is the same, as they should
  be: the search is deterministic and the same seed gives the same level. The
  search that hit the cap got further (10.1 million traces against 8.0 million)
  because each trace is faster here.
- **The times are 22 to 26 % lower** on every brute-force search that finished
  and took 0.1 s or more. An earlier run on the same laptop, with other builds
  running, gave times within 16 % of these.
- **The conclusion does not change.** Brute force is fine on 6×6, takes 24 s on
  8×8 seed 2 and does not finish 8×8 with four mirrors; on-beam pruning solves
  every level in under 0.03 s.
- **Re-checked on Nov 30 at `59613bf`**, the start of MS3, on the same laptop
  with the commands under "Reproducing". `Solver`, `Tracer`, `Board` and
  `Generator` had not changed since `cc4538a`. The trace counts match on all 19
  searches that finished, every brute-force time is within 3 % of this table,
  and the four-mirror 8×8 search hit the cap again. That run's own figures are
  not tabulated here. Its single-trace line is one short measurement taken
  just after the build, so the search times, which average over millions of
  traces, are the numbers to rely on.

## What the numbers say

**Board size.** The brute-force search space is about n × (n−1) × … over the
empty cells, times 4 orientations per piece. Going from 6×6 (about 32 empty
cells) to 8×8 (about 58) multiplies the space by roughly 1.8 per piece: ×3 for
two pieces, ×6 for three, ×11 for four. The measured worst cases follow that
shape: 1.0 M traces at 6×6 with three pieces, 3.7 M at 8×8.

**Pieces.** Each extra piece multiplies the space by about 4n. The 8×8
four-mirror level has an upper bound of 58 × 57 × 56 × 55 × 4⁴ ≈ 2.6 billion
traces, which is five and a half to six hours at the 7.5–8.4 µs an 8×8 step
costs (see Set-up); the run was stopped at 60 s and 8 million traces. Three
pieces on 8×8 is already the edge of what a player would wait for.

**Where the solution sits matters more than the size.** Brute force on 6×6
seed 1 found its answer after 16 traces and on seed 2 after 6 048: the search
tries cells in reading order, so a solution near the top-left is found at once
and one near the bottom-right only after almost everything else. The table's
brute-force times are therefore samples, not bounds. The pruned search barely
depends on this, because it has so few cells to try.

**Pruning.** Offering only on-beam cells cut the traces by a factor of about 200
to over 20 000 on nine of the ten levels (6×6 seed 5: 353 418 against 1 710;
the 8×8 four-mirror level: more than 7 992 750 against 348), and every level,
including the one brute force could not finish, was solved in under 0.03 s. It
is not a saving everywhere: on 6×6 seed 1 brute force found the answer after 16
traces and the pruned search took 124, 7.75 times as many. The hook itself
costs one extra trace per call, which the table does not count; with hundreds
of calls at about the cost of a search step (4.6–8.4 µs, see Set-up) that is a
few milliseconds.

**When pruning is complete.** The pruned search only considers a piece on a
cell a beam already reaches, so it finds a solution only if the pieces can be
put down in the order the beam meets them. That holds whenever the pieces are
interchangeable (all mirrors, as in the hand-drawn levels) or the `pieces` list
is already in beam order, which the generator guarantees because it places
pieces along the beam. A hand-written level that lists a mirror before the
splitter the beam meets first could make the pruned search return `None` for a
solvable level. The fix is to let the search choose which remaining piece to
place next rather than taking them in list order. Until that is done, pruning
is an optimisation to try first, with brute force as the fallback, not a
replacement for it.

**Repeated work.** `search` places pieces in list order without noticing that
two mirrors are the same piece, so k identical pieces are tried in all k!
orders (noted in `solver.mli`). The four-mirror brute-force counts carry a
factor of up to 24; skipping those repeats is the cheapest speed-up after
pruning.

## Recommendation for MS3

1. Make on-beam pruning the default `?candidates` in `solve`, with the
   every-cell search as a fallback when the pruned search returns `None`.
2. Let the search pick the next piece by kind, so pruning is complete for any
   piece order and identical pieces are not permuted.
3. Keep the 60 s cap idea in the game: a hint request should time out, not
   hang.

### What became of them (MS3, Dec 5)

1. **Adopted, landing in VIC-1b.** On-beam pruning becomes the default
   `?candidates` in `solve`, and the every-cell search runs whenever the pruned
   one returns `None`.
2. **Cut, and the reasoning above was wrong.** Choosing the next piece by kind
   does not make pruning complete. The gap is not piece order: it is a piece
   that lies on no beam in the finished solution and has to be parked somewhere
   harmless. `solver.mli` promises every piece given is placed, so such a piece
   exists, and an on-beam hook never offers it a cell in any order. The
   smallest case needs one piece: a source firing straight into a target that
   is already lit, where the only solution parks the mirror off the beam
   entirely. So completeness comes from the unconditional fallback in item 1,
   not from the piece order. Choosing by kind would also have cost us speed on
   every level with pieces of different kinds, since each arrangement then
   becomes reachable by every order; the saving from not permuting identical
   pieces, which "Repeated work" above bounds at 4! = 24 for four mirrors and
   never measured, applies only to levels whose pieces are all identical.
3. **Adopted in a different unit, landing in VIC-2a.** The cap counts traces
   rather than seconds, so the answer depends only on the board, the pieces and
   the budget. A test can then assert that a given board and budget give up,
   which no wall-clock budget allows, and nothing in `lib/` may read the clock
   anyway. `is_dead_end` allows 20 000 traces and `hint` was given 50 000.
   Both were first justified from the worst pruned case in the tables above,
   2 720 traces, which is the wrong column: a budget that may answer
   `` `Dead_end `` has to cover the every-cell pass. VIC-3 below gives the
   measured reason for 20 000 — 10 262 traces for the worst solvable board
   measured, 16 896 for the 6x6 two-piece exhaustive pass, and 20 000 the
   smallest round number above both — and lowered `hint` to 20 000 as well:
   the extra traces could only be spent on a board with no answer, and cost
   0.8 s of frozen page to return the same `None`.
   `count_solutions` is deliberately left uncapped — it returns an `int`, which
   has no way to say "I ran out", so a budget there would mean quietly
   returning a number lower than the truth. Its `?limit` is the only bound.

The numbers in this note were all measured with the every-cell default, which
is what `solve` did when they were taken. They stand as measured, but once
item 1 lands "solve" means something different, so they are not comparable with
anything measured after it.

## The budgets in a browser (VIC-3)

**Question.** The budgets item 3 above settled on were read off the native
tables in this file: `is_dead_end` allows 20 000 traces, and `hint` was given
50 000. D31 then moved the game into the browser, where the solver runs on the
same single thread that draws the board, and no `js_of_ocaml` figure existed
anywhere in this repository. What do those budgets cost there, and should they
change?

**Answer in one line.** A trace costs 3.3 times as much in the browser as it
does natively, so 20 000 traces is a third of a second of frozen page on an 8x8
board and 50 000 is five sixths of a second; `is_dead_end`'s 20 000 is the right
number and stays, `hint`'s 50 000 bought nothing and has been lowered to 20 000,
and `count_solutions ~limit:2` — which has no budget at all, by design — freezes
the page for six seconds on a 7x7 board and must not be called from the UI
thread.

### Set-up

- Measured on `origin/main` plus the VIC-1b and VIC-2a work, so `Solver`'s
  budgeted questions were in place. That work is PR #37; the measurements were
  taken at the commit before `eaf85f9`, which is the commit that then acted on
  them. OCaml 5.3.0, dune 3.24.2, js_of_ocaml 6.2.0, switch `cs3110-2026fa`.
  `dune build` and every test suite passed in that tree.
- Apple silicon Mac, macOS 26.6.2. Browser: **Google Chrome 156**, a real
  browser and not `node`, with the page served over `http://127.0.0.1`. The
  constraint being measured is a blocked UI thread, which only a browser has.
- Times are **wall-clock milliseconds** on both sides — `Unix.gettimeofday`
  natively, `performance.now ()` in the page — not the CPU seconds the tables
  above use. A player waits on a wall clock, and the browser half can read
  nothing else. The two halves of this note are therefore not comparable with
  the CPU-second tables above, only with each other.
- Budgets stay in traces and timings stay in milliseconds. No figure below is
  one converted into the other.
- Levels are the three difficulty presets built by `Generator.generate`
  (Easy 6x6/2, Medium 7x7/3, Hard 8x8/4), seed 1 unless a row says otherwise —
  the boards the game actually deals, rather than the hand-drawn levels above.
- Harness: [`solver-timing/jsoo/`](solver-timing/jsoo/). `lib/` is untouched and
  still has no clock, no I/O and no `js_of_ocaml`; the clock is passed into the
  shared half as an argument and the two mains supply it.
- A call that takes under 200 ms is run again until the total passes 200 ms, and
  the mean of those runs is what the table reports; the functions are pure and
  deterministic, so every repeat does the same work. A call over 200 ms is
  reported as the one run it took. The first call in a fresh page is dearer than
  the mean, which matters because it is the one the player waits for. The
  harness prints both (`first call ms` and `mean ms`), but the tables below
  give one figure per call and the first-call times are not tabulated here.

### Results

Both halves, seed 1, same boards, same cases. "no solution" is a board whose
source fires into a wall one cell away, so no beam leaves it, the target is
never lit and no placement of any piece can change that — the board the budgets
exist for, since the budget is never approached on a board that has an answer.

| preset | board | call | answer | native ms | browser ms | JS / native |
|---|---|---|---|---|---|---|
| Easy | fresh | `hint` | `Some mirror \ (1,4)` | 0.067 | 0.240 | 3.6 |
| Easy | fresh | `is_dead_end` | `` `Solvable `` | 0.063 | 0.234 | 3.7 |
| Easy | one piece left | `is_dead_end` | `` `Solvable `` | 0.066 | 0.200 | 3.0 |
| Easy | no solution | `is_dead_end` | `` `Dead_end `` | 49.98 | 158.6 | 3.2 |
| Easy | no solution | `hint` | `None` | 50.73 | 162.5 | 3.2 |
| Easy | no solution, 1 piece in hand | `is_dead_end` | `` `Dead_end `` | 0.336 | 1.11 | 3.3 |
| Easy | no solution, 2 pieces in hand | `is_dead_end` | `` `Dead_end `` | 49.40 | 161.6 | 3.3 |
| Easy | fresh | `count_solutions ~limit:2` | `2` | 10.05 | 33.6 | 3.3 |
| Medium | fresh | `hint` | `Some mirror / (3,5)` | 2.616 | 7.74 | 3.0 |
| Medium | fresh | `is_dead_end` | `` `Solvable `` | 2.351 | 7.81 | 3.3 |
| Medium | one piece left | `is_dead_end` | `` `Solvable `` | 0.043 | 0.143 | 3.3 |
| Medium | no solution | `is_dead_end` | **`` `Unknown ``** | 75.71 | 254.7 | 3.4 |
| Medium | no solution | `hint` | `None` | 181.4 | 629.9 | 3.5 |
| Medium | no solution, 1 piece in hand | `is_dead_end` | `` `Dead_end `` | 0.590 | 1.96 | 3.3 |
| Medium | no solution, 2 pieces in hand | `is_dead_end` | **`` `Unknown ``** | 76.12 | 241.7 | 3.2 |
| Medium | fresh | `count_solutions ~limit:2` | `2` | 1 815.9 | **5 986.7** | 3.3 |
| Hard | fresh | `hint` | `Some mirror \ (7,2)` | 3.935 | 13.45 | 3.4 |
| Hard | fresh | `is_dead_end` | `` `Solvable `` | 3.868 | 13.31 | 3.4 |
| Hard | one piece left | `is_dead_end` | `` `Solvable `` | 0.203 | 0.719 | 3.5 |
| Hard | no solution | `is_dead_end` | **`` `Unknown ``** | 98.04 | 326.5 | 3.3 |
| Hard | no solution | `hint` | `None` | 241.8 | 844.8 | 3.5 |
| Hard | no solution, 1 piece in hand | `is_dead_end` | `` `Dead_end `` | 1.019 | 3.42 | 3.4 |
| Hard | no solution, 2 pieces in hand | `is_dead_end` | **`` `Unknown ``** | 101.5 | 343.4 | 3.4 |
| Hard | fresh | `count_solutions ~limit:2` | `2` | 400.0 | 1 359.1 | 3.4 |

**The ratio is 3.3, and it barely moves.** Over all 24 rows it is 3.0 to 3.7,
with no trend by board size, by call or by how long the call takes. The build
profile is not a detail: the release bundle is much smaller than the dev one
and cheaper on its first call, and the dev profile is slower on the search loop
as well (ladder below), so dev-build and release-build figures should not be
mixed. Bundle sizes and dev-profile rows are not tabulated here. A reader who
wants a browser figure for any row of the native tables above can multiply by
3.3, bearing in mind those rows are CPU seconds and these are wall clock.

The `` `Unknown `` rows are the point of the exercise. Every one of them is a
budget spent in full for an answer that `solver.mli` says must not be shown to
the player: a third of a second of frozen page, after a move, that reports
nothing.

### What a budget costs, measured as a budget

`is_dead_end` is the only budgeted call whose budget is an argument, so running
it at several budgets on a board it cannot settle prices a trace without the
harness having to count anything.

| preset | budget | native ms | browser ms | answer |
|---|---|---|---|---|
| Easy | 5 000 | 13.8 | 73.8 | `` `Unknown `` |
| Easy | 10 000 | 27.1 | 95.0 | `` `Unknown `` |
| Easy | 20 000 | 45.7 | 155.4 | `` `Dead_end `` |
| Easy | 50 000 | 45.7 | 151.8 | `` `Dead_end `` |
| Medium | 5 000 | 18.4 | 63.2 | `` `Unknown `` |
| Medium | 10 000 | 37.4 | 120.9 | `` `Unknown `` |
| Medium | 20 000 | 73.5 | 246.4 | `` `Unknown `` |
| Medium | 50 000 | 183.2 | 594.8 | `` `Unknown `` |
| Hard | 5 000 | 23.8 | 83.8 | `` `Unknown `` |
| Hard | 10 000 | 47.7 | 160.1 | `` `Unknown `` |
| Hard | 20 000 | 96.8 | 317.4 | `` `Unknown `` |
| Hard | 50 000 | 237.1 | 788.2 | `` `Unknown `` |

Easy settles inside 20 000 traces, so its last two rows measure the same work,
and its two small browser rows are inflated by warm-up. Taking the slope from
5 000 to 50 000, so the fixed cost of setting the search up drops out, one trace
costs **3.7 µs native and 11.8 µs in the browser** on a 7x7 board and **4.7 µs
native and 15.7 µs in the browser** on an 8x8 — a ratio of 3.2 and 3.3. (For
Medium in the browser: 594.8 − 63.2 = 531.6 ms over 45 000 traces.) The dev
profile is slower on the same ladder; its rows are not tabulated here, so no
dev figure is quoted.

Those are floors, not averages over real play. The board here has no live beam,
and the pruning hook traces a partial board on every call without that counting
as a trace. On the Hard fresh board the search answers `` `Solvable `` in 3.9 ms
native (3.868 in the results table). Its trace count for seed 1 is not
tabulated, but the median over seeds 1–8 in the table below is 461, and at that
count 3.9 ms would be 8.4 µs of wall clock per counted trace against the
ladder's 4.7. A budget bought on this ladder therefore buys at most the time
the ladder says, and on a board with light moving through it rather less.

### How big the questions actually are

On the no-solution board. Trace counts do not depend on the platform — that is
what `max_steps` was given a unit of traces for — so these were measured once,
by bisecting on the public `?max_steps` until the answer stops being
`` `Unknown ``. Nothing here is a combinatorial bound.

| preset | pieces in hand | traces both passes make when they run to the end |
|---|---|---|
| Easy (6x6, 33 empty cells) | 1 | 132 |
| Easy | 2 | 16 896 |
| Medium (7x7, 46 empty) | 1 | 184 |
| Medium | 2 | 33 120 |
| Medium | 3 | 5 829 120 |
| Hard (8x8, 61 empty) | 1 | 244 |
| Hard | 2 | 58 560 |

And, on the generated boards, the budget a *successful* search needs — the
smallest `max_steps` at which the answer is `` `Solvable ``, which is also the
budget `hint` needs to return something:

| | Easy fresh | Medium fresh | Hard fresh | any preset, one piece left |
|---|---|---|---|---|
| seeds 1–8, worst | 50 | 4 196 | **10 262** | 37 |
| seeds 1–8, median | 10 | 605 | 461 | 8 |

### What the numbers say

**Neither budget is reached on a board that has an answer.** Every generated
level is solvable by construction, and on a solvable board the pruned pass finds
a solution in tens to thousands of traces: 13.5 ms in the browser for `hint` on
the hardest fresh board, 0.7 ms once the player is down to their last piece. The
budgets are spent only on a board with no solution — that is, only after the
player has broken the level, which is exactly when a dead-end warning is wanted.

**`is_dead_end` at 20 000 traces cannot say `` `Dead_end `` above 6x6 unless one
piece is left.** `solver.mli` said `` `Dead_end `` was reachable "on a small
board, and on any board once the player is down to their last piece or two". The
first two thirds of that were right; **"or two" was wrong**. Two pieces in hand
needs 33 120 traces on 7x7 and 58 560 on 8x8, both over the budget, and both
measured rows come back `` `Unknown ``. Only 6x6 with two pieces fits, at 16 896.

**The boards above are not the boards the game deals.** The tables earlier in
this file were built with `Generator.construct`, which stops at three pieces, so
nothing in them is a four-piece generated level and nothing in them is a preset
with decoy walls. `hint`'s budget was justified by "the worst case measured … is
2 720 traces", which is the 8x8 three-piece pruned row, "so this leaves room for
boards harder than any in the repository". A plain
`Generator.generate ~seed:8 ~difficulty:Hard` needs 10 262 traces to yield a
hint — 3.8 times that figure. 50 000 still covered it, so the budget was not
wrong, but the margin was a quarter of what the comment claimed, and the preset
boards deserve a row of their own in the tables above.

**20 000 is the right number for `is_dead_end`, and it is a tighter fit than it
looks.** It has to cover two things. It has to cover finding a solution, whose
worst case over 24 generated boards was 10 262 traces (Hard, seed 8) — so
anything much under 20 000 would start returning `` `Unknown `` on boards that
have an answer. And it has to cover the exhaustive passes that can finish:
132/184/244 traces with one piece left, and 16 896 for the 6x6 two-piece case.
20 000 is the smallest round number above both. The next question up — 7x7 with
two pieces, 33 120 traces — sits between the measured 20 000 and 50 000 rows of
the ladder, so between 0.25 s and 0.59 s of frozen page. Raising the budget far
enough to settle a full Medium hand would need 5 829 120 traces; at the 11.8 µs
a trace costs there, that projects to **about 69 s** with the page frozen.

**`hint`'s 50 000 bought nothing and cost 0.79 s.** The extra 30 000 traces over
`is_dead_end`'s budget could only ever be spent on a board where the search was
going to come back empty-handed, because no solvable board measured here needed
more than 10 262 traces and none in the tables above needed more than 2 720. And
when it was spent, the answer was `None`, which `solver.mli` is explicit is not
a claim that the board is lost — so the player waited 0.79 to 0.84 s with the
page frozen to be told nothing. At 20 000 the same `None` costs 0.32 to 0.34 s.

**`count_solutions ~limit:2` is the real problem, and it is not a budget
problem.** It froze the page for **6.0 s** on the Medium board and 1.4 s on the
Hard one. It walks every cell with no pruning and has no trace budget, by
design: an `int` cannot say "I ran out", and giving it one without changing the
return type would make it silently under-report. `?limit` is the only brake, and
`~limit:2` was already the cheapest useful question. Six seconds on the UI thread
is not a hint budget to tune; it is a call that must not be made from the thread
that draws. The generator should ask it while building a level, not the page
while a player waits — and if the page ever needs it, the return type has to
grow a way to say it gave up before a budget can be added.

**The UI thread really is blocked.** The harness runs a `requestAnimationFrame`
spinner in plain JavaScript beside the OCaml. On every row that ran as a single
call, the longest frame is about as long as the call itself — around six
seconds for Medium `count_solutions` (5 986.7 ms in the results table), under a
second for Hard `hint` on the no-solution board (844.8 ms). The frame times
themselves are not tabulated here. Nothing is drawn for that whole time.

### What came of these (VIC-3, Dec 5)

1. **`Solver.is_dead_end` keeps 20 000 traces.** Unchanged, now for a reason
   that is measured rather than borrowed from the pruned column: 10 262 traces
   is the worst solvable board measured, 16 896 is the 6x6 two-piece exhaustive
   pass, and 20 000 is the smallest round number above both. It costs 0.32 to
   0.34 s of frozen page on 8x8 in the worst case.
2. **`Solver.hint`: 50 000 → 20 000. Landed** in `eaf85f9` on PR #37. Nothing
   measured needs more, and the difference was 0.8 s of frozen page against
   0.33 s for the same `None`. The two budgets are now one number, which is also
   one fewer thing to justify.
3. **`solver.mli`'s "last piece or two" corrected to "last piece", and "a
   fraction of a second" replaced by the measured figures. Landed** in the same
   commit. Two pieces in hand is 33 120 traces on 7x7 and 58 560 on 8x8, both
   over any budget worth paying for.
4. **Open, and it belongs to whoever wires the UI: do not call
   `count_solutions` from the page.** Six seconds frozen on a 7x7 board. SOH-2
   calls it from the generator, which is the right place — while a level is
   being built, not while a player waits. If it ever has to move to the page, it
   needs a return type that can admit exhaustion before it can be given a
   budget. **Since #54, one bounded exception:** the browser's Easy button
   calls `generate_unique`, so `count_solutions ~limit:2` now runs on the page,
   but only on 6x6 Easy levels and on at most `max_unique_tries` candidates per
   click. In Chrome on Dec 7, Easy clicks on seeds 1 to 60 took a median of
   178 ms and at most 531 ms (seed 56); Medium and Hard never call it. The
   rule stands for every larger board.
5. **A caveat that does not expire.** These figures are one laptop and one
   browser. A phone or a low-end laptop will be slower, and the ratio, not the
   milliseconds, is the part to carry over.

One packaging note that falls out of this work. The project itself needs two
js_of_ocaml packages and no more: `js_of_ocaml`, which the `(subdir web ...)`
stanza in `bin/dune` lists as a library, and `js_of_ocaml-compiler`, which is
what `(modes js)` invokes to turn the bytecode into JavaScript — a build tool
rather than a library anything opens. The browser half of this harness
additionally uses the `##` method-call syntax, so reproducing it needs
`js_of_ocaml-ppx`, a third separate OPAM package; nothing in `lib/`, `bin/` or
`test/` needs it. All three are in the `cs3110-2026fa` switch, so nothing here
fails to build, but a grader starting from a fresh switch needs the first two
named — they belong in `AUTHORS.md`'s library table and in `INSTALL.md`.
`js_of_ocaml-lwt` is not used anywhere in this project, and neither are
`batteries`, `csv` or `lwt`; naming a package we do not use would cost a grader
an install for nothing. `bisect_ppx` is a separate case: it appears in no
`dune` file and is needed only to reproduce our coverage figures, not to build
or test.

## Reproducing

From the repository root, on a branch that has `Solver.solve`:

```
mkdir -p bench
cp docs/investigations/solver-timing/*.ml bench/
printf '(executables\n (names bench levels)\n (libraries lumen))\n' > bench/dune
dune exec bench/bench.exe      # the table; a few minutes, one run hits the cap
dune exec bench/levels.exe     # the generated levels used
rm -r bench
```

`bench/` is deliberately not committed: adding a build target is a dune change
the team decides together. The harness never prints from `lib/`; it is its own
executable.

### The browser half (VIC-3)

On a branch that has the VIC-2a budgets. On today's `main` the no-solution
`hint` rows will not reproduce: they were measured with `hint`'s budget at
50 000 traces, and it is now 20 000 (`hint_traces` in `lib/solver.ml`), so the
Medium and Hard rows come out cheaper than the table; Easy's search ends inside
either budget, at 16 896 traces. The dune files are written by the recipe
rather than kept beside the sources: a dune file under `docs/` would itself be
a build target, which is the thing this harness is arranged to avoid.

```
mkdir -p bench/native bench/js
cp docs/investigations/solver-timing/jsoo/bench_core.ml \
   docs/investigations/solver-timing/jsoo/run_bench.py bench/
cp docs/investigations/solver-timing/jsoo/bench_native.ml bench/native/
cp docs/investigations/solver-timing/jsoo/bench_js.ml \
   docs/investigations/solver-timing/jsoo/index.html bench/js/
printf '(library\n (name bench_core)\n (modules bench_core)\n (libraries lumen))\n' \
  > bench/dune
printf '(executable\n (name bench_native)\n (modules bench_native)\n (libraries lumen bench_core unix))\n' \
  > bench/native/dune
printf '(executable\n (name bench_js)\n (modes js)\n (modules bench_js)\n (preprocess (pps js_of_ocaml-ppx))\n (libraries lumen bench_core js_of_ocaml))\n' \
  > bench/js/dune

dune build bench/native/bench_native.exe bench/js/bench_js.bc.js
python3 bench/run_bench.py
dune exec bench/native/bench_native.exe -- trace-cost
dune exec bench/native/bench_native.exe -- thresholds
dune exec bench/native/bench_native.exe -- hint-cost
```

The four commands give, in order: the native column of the results table, the
budget ladder, the exhaustive-pass trace counts, and the traces a hint needs.
`run_bench.py` runs one case per process so it can put a wall-clock cap on
`count_solutions`, which has no budget and cannot be interrupted from inside
OCaml. `run_bench.py --seed N` changes its seed: it sets `BENCH_SEED` for every
process it starts, over any value already in the environment. Run by hand,
`bench_native.exe` reads `BENCH_SEED=N` for a single case and for `hint-cost`;
`trace-cost` and `thresholds` use the no-solution board and take no seed.

For the browser half, build both profiles and serve the page:

```
mkdir -p /tmp/lumen-bench
cp bench/js/index.html /tmp/lumen-bench/
cp _build/default/bench/js/bench_js.bc.js /tmp/lumen-bench/bench_js.dev.js
dune build --profile release bench/js/bench_js.bc.js
cp _build/default/bench/js/bench_js.bc.js /tmp/lumen-bench/bench_js.release.js
chmod u+w /tmp/lumen-bench/*.js
python3 -m http.server 8799 --directory /tmp/lumen-bench
```

Then open `http://127.0.0.1:8799/index.html?build=release` in a browser.
`?cases=easy/hint,hard/count2` runs a subset, `?seed=N` changes the seed, and
`#trace-cost` runs the ladder. Rows appear in the page and on the console as
they finish, and the spinner beside them stops for about as long as each call
holds the thread.

Finish with `rm -r bench /tmp/lumen-bench`. `lib/` is unchanged throughout, with
no clock, no I/O and no `js_of_ocaml` in it — the harness takes its clock as an
argument and the library never learns which one it got.
