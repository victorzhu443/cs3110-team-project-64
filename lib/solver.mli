(** Searching for a way to light every target.

    The solver's job is to decide where the player's pieces go. Given the cells
    a piece may occupy and the pieces available, it looks for an assignment that
    solves the level, and reports one if it finds it.

    {1 How the pieces fit}

    The shared contract (plan section 5.3) says [Solver] publishes "[solve] from
    a board and the pieces available to an optional list of placements". That is
    {!solve}: it puts the pieces on the board with {!apply} and asks
    {!Tracer.trace} whether every target is lit.

    The search underneath is published on its own as {!search}. It takes the two
    things it needs from [Board] and [Tracer] as arguments, the cells it may use
    and a predicate saying whether a set of placements solves the level, and
    knows nothing about boards or light. That split is kept because the search
    can then be tested without a board or a tracer, as the first half of
    [test/test_solver.ml] does; the second half tests {!solve} on real levels.

    {1 What the search guarantees}

    - Every piece given is placed, each in a cell of its own.
    - Only cells from [slots] are used.
    - A piece that can be rotated is tried in each of its orientations.
    - The search is exhaustive {i over the cells it is offered}: with the
      default [?candidates], [None] means no assignment of those pieces to those
      cells satisfies [solved]. With a [?candidates] that drops cells, [None]
      means only that no assignment among the cells it offered does. *)

type placement = {
  piece : Types.piece;  (** The piece, in the orientation it is placed in. *)
  at : Types.pos;  (** Where it goes. *)
}
(** One piece, placed on one cell. *)

val rotations : Types.piece -> Types.piece list
(** [rotations p] is every form the player can rotate [p] into, [p] included and
    first.

    A mirror or a splitter has four, one per {!Types.orientation}. Every other
    piece has one: a source, a wall and a target are part of the level, not
    pieces the player turns.

    The order is {!Board.rotate}'s cycle — [Horizontal], [Backslash],
    [Vertical], [Slash] — begun at the piece's own orientation, so trying the
    forms in order is the same as pressing rotate repeatedly, and a search over
    them is deterministic. *)

val search :
  ?candidates:(placement list -> Types.pos list -> Types.pos list) ->
  slots:Types.pos list ->
  pieces:Types.piece list ->
  solved:(placement list -> bool) ->
  unit ->
  placement list option
(** [search ~slots ~pieces ~solved ()] is [Some ps] where [ps] places every
    piece of [pieces] on a distinct cell of [slots] and [solved ps] holds, or
    [None] if no such placement exists.

    The placements come back in the order the pieces were given, so the [n]th
    placement is where the [n]th piece went.

    [solved] is applied to complete placements only — every piece is down before
    it is asked. It must be a pure function of its argument: the search calls it
    many times and assumes the same answer each time.

    [?candidates] is the pruning hook.
    [candidates placed_so_far remaining_slots] is the cells worth trying next,
    and it must return a subset of [remaining_slots]; returning fewer is what
    makes the search fast, and returning cells outside that list is a
    programming error that is silently ignored. The default tries every
    remaining cell, which is correct but slow. Once [Tracer] exists this is
    where "only the cells a beam actually passes through" goes, which is the
    pruning the MS1 proposal promised.

    Placing [k] pieces among [n] cells is {m O(n^k)} in the worst case, times
    the cost of [solved]. Pieces are placed in the order given and are not
    compared, so [k] identical pieces are tried in all [k!] orders and the same
    arrangement is handed to [solved] that many times. Two mirrors therefore
    cost twice what they need to, three cost six times. Harmless for MS2, but
    the counts in [docs/investigations/solver-timing.md] carry that factor, and
    skipping repeats is the cheapest speed-up available after pruning. See
    [docs/investigations/solver-timing.md] (VIC-6) for what that means in
    practice on 6x6 and 8x8 boards.

    @raise Invalid_argument if [slots] holds a repeated position. *)

val apply : Board.t -> placement list -> (Board.t, Board.error) result
(** [apply b ps] is [b] with every placement of [ps] made, in order, with
    {!Board.place}. [b] itself is unchanged. Errors are {!Board.place}'s, for
    the first placement that fails: [Out_of_bounds]; [Occupied] if the cell
    holds a piece or an earlier placement already took it; [Not_placeable] if
    the piece is not a mirror or a splitter. *)

val solve : Board.t -> Types.piece list -> placement list option
(** [solve b pieces] is [Some ps] where [apply b ps] succeeds and every target
    of the resulting board is lit, as {!Tracer.trace} reports it, or [None] if
    no way of placing [pieces] on the empty cells of [b] does that.

    It is {!search} over [Board.empty_cells b] with the default [?candidates],
    so it is exhaustive, deterministic, and returns the placements in the order
    of [pieces], each in the orientation it must be placed in. A board whose
    targets are all lit before anything is placed is solved by [pieces = []],
    giving [Some []]. A piece that {!Board.place} refuses (a source, a wall or a
    target) can never be placed, so the answer is then [None].

    Cost is {!search}'s: the tutorial level, with 36 empty cells and a splitter
    and a mirror to place, is at most 36 × 35 × 16 traces, about 20 000. *)

(** {1 Questions a board can be asked}

    {!solve} answers "how does this come out?". The three values below answer
    the three questions the UI and the generator ask instead: what should the
    player do next, how many ways are there, and is this board already lost.
    Each is a search over exactly the placements {!solve} considers, so each
    inherits the guarantees above.

    {b None of the three is implemented yet (VIC-2a).} The signatures are
    published ahead of the search work, so the unique-solution generator and the
    hint and dead-end warnings in the UI can be written against them; calling
    any of them today raises [Failure]. Nothing in [lib/] calls them. *)

val hint : Board.t -> Types.piece list -> placement option
(** [hint b pieces] is [Some p], where [p] is the first placement of some
    solution to [b] with [pieces] — the placement of the first piece of [pieces]
    in a list {!solve} could have returned — or [None] if there is no such
    solution.

    A hint is part of a real solution, never merely a plausible-looking move:
    the whole assignment is found before its first placement is handed back, so
    following a hint cannot leave the player on a board that no longer solves.
    Which solution is drawn from is {!search}'s order, so the hint for a board
    and a list of pieces is the same every time it is asked for.

    A board whose targets are already lit is solved by [pieces = []] and so
    gives [None] too: there is a solution, but it has no first placement.

    [None] is not proof that the board is lost. The search is capped, so [None]
    means only that no solution was found inside that budget; on a hard board a
    solution may exist and go unfound. Ask {!is_dead_end} whether a board is
    actually lost — that is the value whose whole purpose is to tell the
    difference, and it says [`Unknown] rather than guessing.

    @raise Failure until VIC-2a implements it. *)

val count_solutions : ?limit:int -> Board.t -> Types.piece list -> int
(** [count_solutions b pieces] is how many distinct solutions [b] has with
    [pieces] — how many of the placement lists {!solve} would accept there are,
    each putting every piece on an empty cell of its own with every target lit.

    Two solutions are distinct when some cell holds a different piece, or holds
    the same piece turned a different way. Order is not a difference: two
    identical mirrors swapped between the same pair of cells are one solution,
    not two, even though {!search} as written reaches that arrangement twice.
    Counting the permutations would mean a board with two mirrors could never
    come out unique, which would make the whole function useless to the
    generator. Orientation, on the other hand, is a difference even when it
    changes nothing: a mirror that lights the same targets in two of its forms
    yields two distinct solutions.

    [?limit] stops the search early. The result is never greater than [limit],
    and a result equal to [limit] means "at least [limit]", with the rest of the
    search abandoned; below [limit] the number is exact and not an estimate.
    [~limit:2] is therefore the cheap way to ask whether a solution is unique —
    [0], [1] and [2] read as none, exactly one, and more than one — and it is
    the only affordable way to ask it on an 8x8 board. The default is no limit,
    which counts every solution and costs the full {!search}.

    @raise Failure until VIC-2a implements it. *)

val is_dead_end :
  ?max_steps:int ->
  Board.t ->
  Types.piece list ->
  [ `Dead_end | `Solvable | `Unknown ]
(** [is_dead_end b pieces] is [`Dead_end] if no placement of [pieces] on [b]
    lights every target, [`Solvable] if some placement does, and [`Unknown] if
    the search spent [max_steps] before it could tell which. A board whose
    targets are already lit is [`Solvable] with [pieces = []].

    [`Unknown] is not evidence either way. It says only that the question went
    unanswered inside the budget: the board may well be solvable and it may well
    be lost. It must not be shown to the player as a warning and must not be
    read as reassurance; the honest reading is "ask again with a larger
    [max_steps]". That is why the answer is a three-way variant and not a
    [bool]: there is no boolean that could tell the truth here.

    [max_steps] counts traces — the number of times a complete placement is
    handed to the tracer to be judged — and not seconds. That is the unit every
    figure in [docs/investigations/solver-timing.md] is measured in, so a budget
    can be chosen from those tables rather than guessed. The answer is then
    fixed by [b], [pieces] and the budget alone: two runs of the same call
    agree, a slow machine and a fast one agree, and a test may assert that a
    particular board and budget give [`Unknown]. A wall-clock budget would have
    none of those properties, and nothing in [lib/] may read the clock. The
    default is meant to be large enough for the boards the game ships and small
    enough to stay interactive in a browser, where the whole page waits on it;
    it is chosen in the implementation (VIC-2a) and recorded here then.

    @raise Failure until VIC-2a implements it. *)
