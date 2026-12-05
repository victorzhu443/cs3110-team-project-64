# Level file format

Owner: Akshay (AKS-2). Read by `Level.of_string` and `Level.load`.

A level file is plain text with three parts, in this order: a header, the grid,
and a legend. Blank lines between parts are ignored.

## Example

```
name: Tutorial 1
pieces: mirror mirror splitter

#######
#A...a#
#.....#
#..#..#
#....b#
#######

A = source E white
a = target white
b = target white
```

## Header

Two lines, in either order, before the grid. Each appears exactly once; a
repeated `name:` or `pieces:` line is an error.

- `name: <text>` is the level's name. Everything after `name:` is kept, with
  spaces at the ends trimmed.
- `pieces: <word> <word> ...` lists the pieces the player is given. A word may
  repeat. An empty list is allowed. The words are:
  - `mirror` and `splitter`, which start as `-`;
  - `one-sided`, a one-sided mirror whose shiny face starts pointing `N`;
  - `filter-<color>`, a filter of that color, for example `filter-red`.

## Grid

One line per row, top row first. Every row must be the same width. Row 0 is the
top and column 0 is the left, matching `Types.pos`.

| Character | Meaning |
|---|---|
| `.` | Empty cell |
| `#` | Wall |
| `/` | Fixed mirror, `Slash` |
| `\` | Fixed mirror, `Backslash` |
| `-` | Fixed mirror, `Horizontal` |
| `\|` | Fixed mirror, `Vertical` |
| `A` to `Z` | A source, defined in the legend |
| `a` to `z` | A target, defined in the legend |
| `0` to `9` | A filter or one-sided mirror, defined in the legend |

A grid must contain at least one source and one target.

## Legend

The legend starts at the first line containing `=` (no grid character is `=`),
and every line after that must be a legend line. One line for each letter used
in the grid:

- `<Uppercase letter> = source <direction> <color>`, for example `A = source E white`
- `<lowercase letter> = target <color>`, for example `a = target red`
- `<digit> = filter <color>`, for example `1 = filter cyan`
- `<digit> = one-sided <direction>`, for example `2 = one-sided NE`. The
  direction is the way the mirror's shiny face points, and the mirror lies
  across it: a face pointing `N` or `S` lies along `-`, `NE` or `SW` along `\`,
  `E` or `W` along `|`, and `SE` or `NW` along `/`.

Directions are `N`, `NE`, `E`, `SE`, `S`, `SW`, `W`, `NW`. Colors are `black`,
`red`, `green`, `blue`, `yellow`, `magenta`, `cyan`, `white` (the names
`Types.string_of_color` prints). A letter or digit may be used in more than one
cell, and each cell gets the same piece.

## Rules for player pieces

Decided with AKS-2 (plan section 5.4):

- Players place only mirrors, splitters, filters and one-sided mirrors, on any
  empty cell, including the cell right in front of a source.
- Rotating turns a player piece 45 degrees clockwise: `-` to `\` to `|` to `/`
  and back to `-`. A one-sided mirror's shiny face turns `N` to `NE` to `E` and
  on round to `NW`, then back to `N`, so the line it lies along turns the same
  way. A filter has no direction, so rotating it is an error
  (`Board.Cannot_rotate`). Fixed pieces never rotate.

## Errors

Each problem gives its own `Level.error` value instead of crashing:

| Problem | Error |
|---|---|
| The file can't be read | `File_error` |
| No `name:` line | `Missing_name` |
| No `pieces:` line | `Missing_pieces` |
| A second `name:` or `pieces:` line | `Duplicate_header` (the line number) |
| A word on the `pieces:` line that is not one of the four forms above | `Unknown_piece_name` |
| No grid | `Empty_grid` |
| A row of a different width | `Ragged_grid` (the line number) |
| A character not in the table above | `Unknown_char` |
| A letter or digit with no legend line | `Undefined_letter` |
| A legend line that doesn't match the forms above | `Bad_legend_line` (the line number) |
| No source, or no target | `No_source`, `No_target` |

## Tutorial 1 and its solution

`levels/tutorial01.lvl` is the MS2 level (AKS-4). Other tests may rely on this
solution:

```
      col 0123456
    row 0 ......#      A = source E white
    row 1 A......      a, b = target white
    row 2 .......      pieces: splitter mirror
    row 3 .#.....
    row 4 ...a..#
    row 5 .....b.
```

- Place a **splitter `\` at (1,3)** and a **mirror `\` at (1,5)**.
- The beam runs east along row 1. The splitter sends it on east and turns a copy
  south down column 3, through `a` at (4,3). The mirror turns the east beam
  south down column 5, through `b` at (5,5). Both targets get white light.
- With no pieces placed, the beam runs straight along row 1 and off the board,
  so neither target is lit.

## The other tutorials (MS3 AKS-4)

`levels/tutorial02.lvl` to `levels/tutorial05.lvl` each teach one idea. The
dune rule in `lib/dune` compiles all five files into the `Tutorials` module, so
the browser build reads them without opening files. Rows and columns count from
0.

| Level | Teaches | Solution |
|---|---|---|
| Tutorial 2 | Mixing colors: a red and a blue beam meet at a magenta target | mirror `\` at (0,3) turns the red beam south onto the target |
| Tutorial 3 | Filters: a fixed green filter, and a red filter to place | filter red anywhere on row 2 between `B` and `b`, for example (2,1) |
| Tutorial 4 | One-sided mirrors: the shiny face turns a beam, the back stops one | one-sided mirror facing SW at (1,2) turns red south and stops blue on its back |
| Tutorial 5 | All of these together | filter red at (0,1) and one-sided mirror facing SW at (0,3) |

Tutorials 3 to 5 need the tracer rules D35 and D36 (ANV-3) to be solvable in
the game.

## Writing a level

`Level.to_string` writes a level back in this format: the `name:` and `pieces:`
lines, a blank line, the grid, a blank line and the legend. Fixed pieces of the
same kind and color share one character, given out in reading order: sources
from `A`, targets from `a`, filters and one-sided mirrors from `1`. So the text
can differ from the file the level was read from, but reading it back gives the
same level.
