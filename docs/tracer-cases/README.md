# Hand-worked tracer cases (ANV-6)

Seventeen small boards, each with the answer worked out by hand before any
tracer test used it (decision D13). They cover every rule the tracer follows for
MS2: the board edge, walls, all four mirror orientations from every straight
direction, edge-on and square-on mirrors, targets of the right and wrong color,
beams passing through targets and mixing, two sources, a splitter, a loop and a
diagonal beam. The rules themselves are D21 and D22 in
[docs/DECISIONS.md](../DECISIONS.md).

- **Who worked them out:** Anvi, by hand. An AI agent then worked the same
  answers independently, by reasoning rather than by running code (D23), and
  the two sets matched.
- **Independent check:** Victor works boards 5 and 9 on his own from the blank
  versions in [victor-check.md](victor-check.md), before reading their answers
  here.
- **Pictures:** drawn by [draw_boards.py](draw_boards.py) from the answers
  below, not by the tracer. Run `python3 docs/tracer-cases/draw_boards.py` from
  the repository root to redraw them.
- **Tests:** these boards become tests in `test/test_tracer.ml`.

## How to read a board

Row 0 is the top and column 0 the left; N is up. One character per cell:

| Character | Meaning |
|---|---|
| `.` | empty |
| `#` | wall |
| `/` `\` `-` `\|` | mirror lying along that line |
| `s` | splitter (the legend gives its line) |
| `A`, `B` | source (the legend gives its direction and color) |
| `1`, `2` | target (the legend gives its color) |

Each answer gives:

1. **Path:** every cell of each beam in order, as (row, col), with the direction
   it travels. Where a mirror or splitter turns it, the cell shows the way in
   and the way out, e.g. `E→N`.
2. **Stops:** where and why the beam ends (board edge, wall, mirror edge, loop).
3. **Targets:** the color reaching each target, which is the mix of every beam
   through it.
4. **All lit:** whether every target is lit. A board with no targets counts as
   lit.

---

## Board 1: an empty board

Tests: a beam leaving the board, and the path starting in the source's own cell.

```
      0 1 2 3 4
  0   . . . . .
  1   . . . . .
  2   . A . . .
  3   . . . . .
```
A: source facing E, red.

![Board 1](svg/board-01.svg)

- **Path:** (2,1) E, (2,2) E, (2,3) E, (2,4) E; red.
- **Stops:** at the board edge, from (2,4).
- **Targets:** none. **All lit:** yes.

## Board 2: a wall

Tests: a wall stops the beam, and the wall's cell is the last cell of the path.

```
      0 1 2 3 4
  0   . . . . .
  1   A . . # .
  2   . . . . .
```
A: source facing E, green.

![Board 2](svg/board-02.svg)

- **Path:** (1,0) E, (1,1) E, (1,2) E, (1,3) E; green.
- **Stops:** at the wall in (1,3). Cell (1,4) gets no light.
- **Targets:** none. **All lit:** yes.

## Boards 3a–3d: a `/` mirror from each straight direction

Tests: the four turns a `/` mirror makes. The same 3×3 board each time, with
the mirror at (1,1); only the source changes.

```
      0 1 2
  0   . . .
  1   . / .
  2   . . .
```

| Board | Source | Path | Stops |
|---|---|---|---|
| 3a | (1,0), facing E, red | (1,0) E, (1,1) E→N, (0,1) N | board edge |
| 3b | (1,2), facing W, green | (1,2) W, (1,1) W→S, (2,1) S | board edge |
| 3c | (0,1), facing S, blue | (0,1) S, (1,1) S→W, (1,0) W | board edge |
| 3d | (2,1), facing N, red | (2,1) N, (1,1) N→E, (1,2) E | board edge |

No targets on any of them, so all lit: yes.

![Board 3a](svg/board-03a.svg) ![Board 3b](svg/board-03b.svg)
![Board 3c](svg/board-03c.svg) ![Board 3d](svg/board-03d.svg)

## Boards 4a–4b: a `\` mirror

Tests: the `\` mirror's turns. The same 3×3 board, with `\` at (1,1).

| Board | Source | Path | Stops |
|---|---|---|---|
| 4a | (1,0), facing E, blue | (1,0) E, (1,1) E→S, (2,1) S | board edge |
| 4b | (0,1), facing S, green | (0,1) S, (1,1) S→E, (1,2) E | board edge |

No targets, so all lit: yes.

![Board 4a](svg/board-04a.svg) ![Board 4b](svg/board-04b.svg)

## Board 5: a mirror edge-on, and a mirror square-on

Tests: a beam running along a mirror's line stops in the mirror's cell; a beam
hitting a mirror at right angles comes straight back, through its own source.
Victor works this board independently.

```
      0 1 2 3 4
  0   . . . . .
  1   A . - . .
  2   . . . . .
  3   . B . | .
  4   . . . . .
```
A: source facing E, red. B: source facing E, green.

![Board 5](svg/board-05.svg)

- **Path A:** (1,0) E, (1,1) E, (1,2) E; red.
- **Stops A:** edge-on at the `-` mirror in (1,2). Cell (1,3) gets no light.
- **Path B:** (3,1) E, (3,2) E, (3,3) E→W, (3,2) W, (3,1) W, (3,0) W; green.
  Its own source's cell (3,1) appears twice.
- **Stops B:** at the board edge, from (3,0).
- **Targets:** none. **All lit:** yes.

## Board 6: a target of the right color

Tests: a target lights on its own color, and the beam carries on through it.

```
      0 1 2 3
  0   . . . .
  1   A . 1 .
  2   . . . .
```
A: source facing E, blue. 1: target, blue.

![Board 6](svg/board-06.svg)

- **Path:** (1,0) E, (1,1) E, (1,2) E, (1,3) E; blue.
- **Stops:** at the board edge, from (1,3).
- **Targets:** 1 gets blue, which equals blue, so it is lit. **All lit:** yes.

## Board 7: a target of the wrong color

Tests: a single beam of another color leaves a target dark.

The same board as 6, except A is **red** and target 1 is **green**.

![Board 7](svg/board-07.svg)

- **Path:** (1,0) E, (1,1) E, (1,2) E, (1,3) E; red.
- **Stops:** at the board edge, from (1,3).
- **Targets:** 1 gets red, which is not green, so it is dark. **All lit:** no.

## Board 8: through one target to a second

Tests: a target does not stop a beam, so a second target behind it is lit too.

```
      0 1 2 3 4
  0   . . . . .
  1   A . 1 . 2
  2   . . . . .
```
A: source facing E, green. 1 and 2: targets, green.

![Board 8](svg/board-08.svg)

- **Path:** (1,0) E, (1,1) E, (1,2) E, (1,3) E, (1,4) E; green.
- **Stops:** at the board edge, from (1,4).
- **Targets:** 1 gets green, lit; 2 gets green, lit. **All lit:** yes.

## Board 9: two beams mixing in a target

Tests: the color reaching a target is the mix of every beam through it. Neither
beam alone would light this target. Victor works this board independently.

```
      0 1 2 3
  0   . . A .
  1   . . . .
  2   B . 1 .
  3   . . . .
```
A: source facing S, red. B: source facing E, green. 1: target, yellow.

![Board 9](svg/board-09.svg)

- **Path A:** (0,2) S, (1,2) S, (2,2) S, (3,2) S; red. **Stops:** board edge.
- **Path B:** (2,0) E, (2,1) E, (2,2) E, (2,3) E; green. **Stops:** board edge.
- **Targets:** 1 gets red and green, which mix to yellow, its own color, so it is
  lit. **All lit:** yes.

## Board 10: two sources

Tests: one source's beam passes through another source's cell, and each beam is
traced on its own.

```
      0 1 2 3
  0   . . . .
  1   . . . .
  2   B . A .
  3   . . 1 .
```
A: source facing S, red. B: source facing E, green. 1: target, red.

![Board 10](svg/board-10.svg)

- **Path A:** (2,2) S, (3,2) S; red. **Stops:** board edge, from (3,2).
- **Path B:** (2,0) E, (2,1) E, (2,2) E, (2,3) E; green. It passes through A's
  cell. **Stops:** board edge, from (2,3).
- **Targets:** 1 gets red only, so it is lit. **All lit:** yes.

## Board 11: a splitter

Tests: a splitter sends one beam straight on and turns a second the way a
mirror on the same line would; both keep the color.

```
      0 1 2 3 4
  0   . . . . .
  1   A . s . .
  2   . . . . .
```
A: source facing E, red. s: splitter lying along `/`.

![Board 11](svg/board-11.svg)

- **Before the split:** (1,0) E, (1,1) E, (1,2) E; red.
- **Straight branch:** (1,3) E, (1,4) E. **Stops:** board edge.
- **Turned branch:** (0,2) N. **Stops:** board edge.
- **Targets:** none. **All lit:** yes.

## Board 12: a loop

Tests: a beam that would go round forever stops when its next cell is one it
already entered travelling the same way.

```
      0 1 2 3 4
  0   . . . . .
  1   . / A \ .
  2   . . . . .
  3   . \ . / .
  4   . . . . .
```
A: source facing E, blue.

![Board 12](svg/board-12.svg)

- **Path:** (1,2) E, (1,3) E→S, (2,3) S, (3,3) S→W, (3,2) W, (3,1) W→N,
  (2,1) N, (1,1) N→E; blue.
- **Stops:** loop. Its next cell would be (1,2) heading E, where it started, so
  the path ends in (1,1).
- **Targets:** none. **All lit:** yes.

## Board 13: a diagonal beam

Tests: a diagonal beam, and a `-` mirror turning it.

```
      0 1 2 3 4
  0   A . . . .
  1   . . . . .
  2   . . - . .
  3   . . . . .
```
A: source facing SE, blue.

![Board 13](svg/board-13.svg)

- **Path:** (0,0) SE, (1,1) SE, (2,2) SE→NE, (1,3) NE, (0,4) NE; blue.
- **Stops:** at the board edge, from (0,4).
- **Targets:** none. **All lit:** yes.

## MS3 boards (ANV-2): filter, one-sided mirror, color mixing, splitter loops

Boards 14–27 cover the MS3 rules in D35–D37 of
[docs/DECISIONS.md](../DECISIONS.md): filters, one-sided mirrors, three-beam
color mixing, and the splitter loop question left open in MS2.

- **Who worked them out:** Anvi, by hand, before any tracer code for the new
  pieces. An AI agent then worked the same answers out by reasoning, without
  running code (D23), and the two sets matched.
- **Independent check:** Victor works boards 19 and 26 on his own from the
  blank versions in [victor-check.md](victor-check.md).
- **Tests:** these boards become tests in `test/test_tracer.ml` (ANV-3).

New characters, added to the table above:

| Character | Meaning |
|---|---|
| `f`, `g` | filter (the legend gives its color) |
| `m`, `n` | one-sided mirror (the legend gives the way its shiny face points) |

In the pictures, a filter is a tinted square. A one-sided mirror's silver side
is the shiny face, its dark side is the back, and a small arrow shows the way
the shiny face points. A dot ends a beam that stopped in that cell; a dashed
ring ends a beam that stopped as a loop. A dark outer ring marks a lit target.

## Board 14: a filter of the beam's color

Tests: a filter passes the channels it shares with the beam.

```
      0 1 2 3 4
  0   . . . . .
  1   A . f . 1
  2   . . . . .
```
A: source facing E, red. f: filter, red. 1: target, red.

![Board 14](svg/board-14.svg)

- **Path:** (1,0) E, (1,1) E, (1,2) E, (1,3) E, (1,4) E; red. In the filter,
  red and red share red.
- **Stops:** at the board edge, from (1,4).
- **Targets:** 1 gets red, lit. **All lit:** yes.

## Board 15: a filter with no channel in common

Tests: a beam that shares no channel with a filter stops in the filter's cell.

The same board as 14, except A is **green** and target 1 is **green**.

![Board 15](svg/board-15.svg)

- **Path:** (1,0) E, (1,1) E, (1,2) E; green.
- **Stops:** `Filtered_out` in the filter's cell, (1,2). Cells (1,3) and (1,4)
  get no light.
- **Targets:** 1 gets nothing, dark. **All lit:** no.

## Board 16: a filter on a mixed beam

Tests: a filter keeps a subset of a mixed beam's channels; the filter's cell
shows the color that arrived and the new color starts in the next cell.

```
      0 1 2 3 4 5
  0   . . . . . .
  1   A 1 . f 2 .
  2   . . . . . .
```
A: source facing E, white. 1: target, white. f: filter, yellow. 2: target,
yellow.

![Board 16](svg/board-16.svg)

- **Path:** (1,0) E, (1,1) E, (1,2) E, (1,3) E, all white; then (1,4) E,
  (1,5) E, yellow.
- **Stops:** at the board edge, from (1,5), yellow.
- **Targets:** 1 gets white, lit; 2 gets yellow, lit. **All lit:** yes.

## Board 17: two beams through one filter

Tests: a filter acts the same from any direction, and two beams crossing in a
filter are filtered separately.

```
      0 1 2 3
  0   . . B .
  1   . . . .
  2   A . f 1
  3   . . 2 .
```
A: source facing E, cyan. B: source facing S, red. f: filter, magenta. 1:
target, blue. 2: target, red.

![Board 17](svg/board-17.svg)

B comes first in reading order, so it is traced first.

- **Path B:** (0,2) S, (1,2) S, (2,2) S, (3,2) S; red (red and magenta share
  red). **Stops:** board edge, from (3,2).
- **Path A:** (2,0) E, (2,1) E, (2,2) E, cyan; then (2,3) E, blue (cyan and
  magenta share blue). **Stops:** board edge, from (2,3), blue.
- **Targets:** 1 gets blue, lit; 2 gets red, lit. **All lit:** yes.

## Boards 18a–18d: a one-sided mirror from each straight direction

Tests: which face a beam meets, the shiny face's turns, and the back face
stopping a beam. The same 3×3 board each time, with m at (1,1), its shiny face
pointing SE (so it lies along `/`).

```
      0 1 2
  0   . . .
  1   . m .
  2   . . .
```

| Board | Source | Path | Stops |
|---|---|---|---|
| 18a | (1,0), facing E, red | (1,0) E, (1,1) E | `Hit_mirror_back` in (1,1) |
| 18b | (0,1), facing S, green | (0,1) S, (1,1) S | `Hit_mirror_back` in (1,1) |
| 18c | (1,2), facing W, blue | (1,2) W, (1,1) W→S, (2,1) S | board edge |
| 18d | (2,1), facing N, red | (2,1) N, (1,1) N→E, (1,2) E | board edge |

No targets on any of them, so all lit: yes.

![Board 18a](svg/board-18a.svg) ![Board 18b](svg/board-18b.svg)
![Board 18c](svg/board-18c.svg) ![Board 18d](svg/board-18d.svg)

## Board 19: square-on to each face

Tests: square-on to the shiny face, a beam comes straight back; square-on to
the back, it stops.

```
      0 1 2 3 4
  0   A . m . .
  1   . . . . .
  2   B . n . .
```
A: source facing E, red. m: shiny face W. B: source facing E, green. n: shiny
face E.

![Board 19](svg/board-19.svg)

- **Path A:** (0,0) E, (0,1) E, (0,2) E→W, (0,1) W, (0,0) W; red. It passes
  back through its own source.
- **Stops A:** at the board edge, from (0,0).
- **Path B:** (2,0) E, (2,1) E, (2,2) E; green.
- **Stops B:** `Hit_mirror_back` in (2,2).
- **Targets:** none. **All lit:** yes.

## Board 20: a one-sided mirror edge-on

Tests: a beam running along a one-sided mirror's line stops in its cell, as
for a two-sided mirror.

```
      0 1 2 3
  0   . . . .
  1   A . m 1
  2   . . . .
```
A: source facing E, blue. m: shiny face N. 1: target, blue.

![Board 20](svg/board-20.svg)

- **Path:** (1,0) E, (1,1) E, (1,2) E; blue.
- **Stops:** edge-on (`Hit_mirror_edge`) in (1,2). Cell (1,3) gets no light.
- **Targets:** 1 gets nothing, dark. **All lit:** no.

## Board 21: diagonal beams on a one-sided mirror

Tests: a diagonal beam meets the face on the side it comes from.

```
      0 1 2 3 4
  0   A . . . .
  1   . . . . .
  2   . . m . .
  3   . . . . .
  4   B . . . .
```
A: source facing SE, red. B: source facing NE, blue. m: shiny face N.

![Board 21](svg/board-21.svg)

- **Path A:** (0,0) SE, (1,1) SE, (2,2) SE→NE, (1,3) NE, (0,4) NE; red.
  **Stops:** board edge, from (0,4).
- **Path B:** (4,0) NE, (3,1) NE, (2,2) NE; blue. **Stops:**
  `Hit_mirror_back` in (2,2).
- **Targets:** none. **All lit:** yes.

## Board 22: three colors make white

Tests: three beams mix to white in one target; beams pass through other
sources' cells.

```
      0 1 2 3 4
  0   . . A . .
  1   . . . . .
  2   B . 1 . .
  3   . . . . .
  4   . . C . .
```
A: source facing S, red. B: source facing E, green. C: source facing N, blue.
1: target, white.

![Board 22](svg/board-22.svg)

- **Path A:** (0,2) S, (1,2) S, (2,2) S, (3,2) S, (4,2) S; red. **Stops:**
  board edge, from (4,2).
- **Path B:** (2,0) E, (2,1) E, (2,2) E, (2,3) E, (2,4) E; green. **Stops:**
  board edge, from (2,4).
- **Path C:** (4,2) N, (3,2) N, (2,2) N, (1,2) N, (0,2) N; blue. **Stops:**
  board edge, from (0,2).
- **Targets:** 1 gets red, green and blue, which mix to white, lit.
  **All lit:** yes.

## Board 23: an extra channel spoils a target

Tests: a third beam adds a channel the target does not want, so it goes dark.

```
      0 1 2 3
  0   . A . .
  1   B 1 . 2
  2   . . . .
  3   . C . .
```
A: source facing S, red. B: source facing E, green. C: source facing N, blue.
1: target, yellow. 2: target, green.

![Board 23](svg/board-23.svg)

- **Path A:** (0,1) S, (1,1) S, (2,1) S, (3,1) S; red. **Stops:** board edge,
  from (3,1).
- **Path B:** (1,0) E, (1,1) E, (1,2) E, (1,3) E; green. **Stops:** board edge,
  from (1,3).
- **Path C:** (3,1) N, (2,1) N, (1,1) N, (0,1) N; blue. **Stops:** board edge,
  from (0,1).
- **Targets:** 1 gets white, not yellow, dark; 2 gets green, lit.
  **All lit:** no.

## Board 24: a splitter and a filter

Tests: a filter on one branch of a split beam changes that branch only.

```
      0 1 2 3 4
  0   . . 1 . .
  1   . . f . .
  2   A . s . 2
```
A: source facing E, white. s: splitter lying along `/`. f: filter, cyan. 1:
target, cyan. 2: target, white.

![Board 24](svg/board-24.svg)

- **Before the split:** (2,0) E, (2,1) E, (2,2) E; white.
- **Straight branch:** (2,3) E, (2,4) E; white. **Stops:** board edge.
- **Turned branch:** (2,2) E→N, (1,2) N, white; then (0,2) N, cyan.
  **Stops:** board edge, from (0,2), cyan.
- **Targets:** 1 gets cyan, lit; 2 gets white, lit. **All lit:** yes.

## Board 25: a branch comes back into its own splitter

Tests: a branch that joins a path already traced in the same color ends as a
loop. MS2 pieces only, so every branch is white.

```
      0 1 2 3 4
  0   . . 1 . .
  1   . . . . .
  2   A . s . \
  3   . . . . .
  4   . . \ . /
```
A: source facing E, white. s: splitter lying along `/`. 1: target, white.

![Board 25](svg/board-25.svg)

- **Before the split:** (2,0) E, (2,1) E, (2,2) E; white.
- **Straight branch** (traced first): (2,3) E, (2,4) E→S, (3,4) S,
  (4,4) S→W, (4,3) W, (4,2) W→N, (3,2) N, back into the splitter at (2,2)
  heading N, where it splits again:
  - straight on: (2,2) N, (1,2) N, (0,2) N. **Stops:** board edge.
  - turned: (2,2) N→E. Its next cell, (2,3) heading E in white, was already
    entered. **Stops:** loop, in (2,2).
- **Turned branch of the first split:** (2,2) E→N. Its next cell, (1,2)
  heading N in white, was already entered. **Stops:** loop, in (2,2).
- **Targets:** 1 gets white, lit. **All lit:** yes.

## Board 26: the same, with a filter on the way round

Tests: the splitter loop question from MS2. A branch of a different color is
not cut off where another branch went first (D37).

Board 25 with **f at (2,3)**: filter, red.

![Board 26](svg/board-26.svg)

- **Before the split:** (2,0) E, (2,1) E, (2,2) E; white.
- **Straight branch** (traced first): (2,3) E, white; then red: (2,4) E→S,
  (3,4) S, (4,4) S→W, (4,3) W, (4,2) W→N, (3,2) N, back into the splitter at
  (2,2) heading N, where it splits again:
  - straight on: (2,2) N, (1,2) N, (0,2) N; red. **Stops:** board edge.
  - turned: (2,2) N→E, (2,3) E; red. (2,3) heading E was entered before only
    in white, so the beam goes on. Its next cell, (2,4) heading E in red, was
    already entered. **Stops:** loop, in (2,3).
- **Turned branch of the first split:** (2,2) E→N, (1,2) N, (0,2) N; white.
  (1,2) heading N was entered before only in red, so it is not a loop.
  **Stops:** board edge.
- **Targets:** 1 gets red and white, which mix to white, lit. **All lit:** yes.
- **Under the MS2 rule** (cell and direction only), the white branch would be
  cut off at (2,2) and 1 would get only red, so it would stay dark.

## Board 27: a real loop through a splitter

Tests: a beam that goes round through a splitter still ends.

```
      0 1 2 3 4
  0   . . . . .
  1   . / A s 1
  2   . . . . .
  3   . \ . / .
  4   . . . . .
```
A: source facing E, blue. s: splitter lying along `\`. 1: target, blue.

![Board 27](svg/board-27.svg)

- **Before the split:** (1,2) E, (1,3) E; blue.
- **Straight branch** (traced first): (1,4) E. **Stops:** board edge.
- **Turned branch:** (1,3) E→S, (2,3) S, (3,3) S→W, (3,2) W, (3,1) W→N,
  (2,1) N, (1,1) N→E. Its next cell, (1,2) heading E in blue, is where the
  beam started. **Stops:** loop, in (1,1).
- **Targets:** 1 gets blue, lit. **All lit:** yes.
