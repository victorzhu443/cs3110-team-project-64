# Independent check: boards 5 and 9 (for Victor)

Victor: please work these two boards out by hand **before** opening their
answers in [README.md](README.md). This is the independent check of the
hand-worked tracer answers (ANV-6). Write your answers in a comment on the pull
request, or in the group chat; then compare with README.md and say whether they
match.

The rules are D21 and D22 in [docs/DECISIONS.md](../DECISIONS.md). In short:

- A beam's path starts in its source's cell. A beam passes straight through
  any source's cell.
- Mirrors reflect from both faces. Square-on (at right angles to the mirror's
  line), a beam comes straight back. Edge-on (along the mirror's line), it
  stops in the mirror's cell.
- A beam passes through a target. The color reaching a target is the mix of
  every beam through it, and the target is lit only if that mix equals its
  color exactly.
- A beam that stops (at a wall or a mirror edge) ends in that cell. At the
  board edge, it ends in the last cell on the board.

For each board, give:

1. **Path:** each beam's cells in order, as (row, col), with the direction it
   travels (write a turn as `E→N`).
2. **Stops:** where and why each beam ends.
3. **Targets:** the color reaching each target.
4. **All lit:** yes or no.

Row 0 is the top and column 0 the left; N is up.

## Board 5

```
      0 1 2 3 4
  0   . . . . .
  1   A . - . .
  2   . . . . .
  3   . B . | .
  4   . . . . .
```
A: source facing E, red. B: source facing E, green. `-` and `|` are mirrors.

![Board 5, blank](svg/board-05-blank.svg)

## Board 9

```
      0 1 2 3
  0   . . A .
  1   . . . .
  2   B . 1 .
  3   . . . .
```
A: source facing S, red. B: source facing E, green. 1: target, yellow.

![Board 9, blank](svg/board-09-blank.svg)

## MS3 boards 19 and 26 (ANV-2)

Victor: please work these two out by hand **before** opening their answers in
[README.md](README.md), the same way as boards 5 and 9. The new rules are D35–D37
in [docs/DECISIONS.md](../DECISIONS.md). In short:

- A one-sided mirror is given by the way its shiny face points. A beam meets
  the face on the side it comes from. The shiny face acts like a two-sided
  mirror on that line (square-on: straight back; edge-on: stops). The back
  face stops the beam in the mirror's cell (`Hit_mirror_back`).
- A filter keeps only the channels a beam shares with it. If none are left,
  the beam stops in the filter's cell (`Filtered_out`). The filter's cell shows
  the color that arrived; the new color starts in the next cell.
- All branches of one source share one loop check, by cell, direction **and
  color**. A beam stops as a loop when its next cell is one a beam from that
  source already entered going the same way in the same color.
- At a splitter, trace the straight branch to its end before the turned one.

For each board, give the path of each beam (and each branch), where and why it
stops, the color reaching each target, and whether all are lit.

## Board 19

```
      0 1 2 3 4
  0   A . m . .
  1   . . . . .
  2   B . n . .
```
A: source facing E, red. m: one-sided mirror, shiny face W. B: source facing E,
green. n: one-sided mirror, shiny face E.

![Board 19, blank](svg/board-19-blank.svg)

## Board 26

```
      0 1 2 3 4
  0   . . 1 . .
  1   . . . . .
  2   A . s f \
  3   . . . . .
  4   . . \ . /
```
A: source facing E, white. s: splitter lying along `/`. f: filter, red. `\`
and `/` are mirrors. 1: target, white.

![Board 26, blank](svg/board-26-blank.svg)
