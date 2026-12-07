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
    - A piece that can be rotated is tried in each of its forms: each of the
      four orientations of a mirror or a splitter, and each of the eight
      directions a one-sided mirror's shiny face can point in.
    - The search is exhaustive {i over the cells it is offered}: with the
      default [?candidates], [None] means no assignment of those pieces to those
      cells satisfies [solved]. With a [?candidates] that drops cells, [None]
      means only that no assignment among the cells it offered does.
    - {!solve} is exhaustive over {i cells} without that qualification. It
      prunes to the cells a beam reaches, but a pruned [None] is never its
      answer: the every-cell search runs as well, so [None] from {!solve} means
      that no placement on any empty cell of that board lights every target. *)

type placement = {
  piece : Types.piece;  (** The piece, in the orientation it is placed in. *)
  at : Types.pos;  (** Where it goes. *)
}
(** One piece, placed on one cell. *)

val rotations : Types.piece -> Types.piece list
(** [rotations p] is every form the player can rotate [p] into, [p] included and
    first.

    A mirror or a splitter has four, one per {!Types.orientation}. A one-sided
    mirror has eight, one per {!Types.dir} its shiny face can point in. Every
    other piece has one: a filter has no direction to turn, and a source, a wall
    and a target are part of the level, not pieces the player turns.

    The order is {!Board.rotate}'s cycle, begun at the form the piece is already
    in, so trying the forms in order is the same as pressing rotate repeatedly,
    and a search over them is deterministic. For a mirror or a splitter that
    cycle is [Horizontal], [Backslash], [Vertical], [Slash]; for a one-sided
    mirror it is {!Types.all_dirs}, the eight compass directions 45 degrees
    clockwise apart. *)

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
    remaining cell, which is correct but slow. "Only the cells a beam actually
    passes through" is the pruning the MS1 proposal promised, and it is what
    {!solve} passes here; because that hook can drop a cell a solution needs,
    {!solve} pairs it with the every-cell search rather than trusting it alone.

    Placing [k] pieces among [n] cells is {m O(n^k)} cell assignments in the
    worst case, each tried in every combination of the pieces' forms, times the
    cost of [solved]. The number of forms is not the same for every piece: four
    for a mirror or a splitter, eight for a one-sided mirror, one for a filter,
    so the form factor is the product of those, not a constant power of four.
    Pieces are placed in the order given and are not compared, so [k] identical
    pieces are tried in all [k!] orders and the same arrangement is handed to
    [solved] that many times. Two mirrors therefore cost twice what they need
    to, three cost six times. The counts in
    [docs/investigations/solver-timing.md] carry that factor. Pruning, the
    speed-up measured there, is now what {!solve} passes as [?candidates];
    skipping the repeated orders is the next one going spare, and the search
    still does not do it. See [docs/investigations/solver-timing.md] (VIC-6) for
    what that means in practice on 6x6 and 8x8 boards.

    @raise Invalid_argument if [slots] holds a repeated position. *)

val apply : Board.t -> placement list -> (Board.t, Board.error) result
(** [apply b ps] is [b] with every placement of [ps] made, in order, with
    {!Board.place}. [b] itself is unchanged. Errors are {!Board.place}'s, for
    the first placement that fails: [Out_of_bounds]; [Occupied] if the cell
    holds a piece or an earlier placement already took it; [Not_placeable] if
    the piece is not one of the four kinds a player may place — a mirror, a
    splitter, a filter or a one-sided mirror ({!Board.place}). *)

val solve : Board.t -> Types.piece list -> placement list option
(** [solve b pieces] is [Some ps] where [apply b ps] succeeds and every target
    of the resulting board is lit, as {!Tracer.trace} reports it, or [None] if
    no way of placing [pieces] on the empty cells of [b] does that.

    It is {!search} over [Board.empty_cells b], deterministic, and returns the
    placements in the order of [pieces], each in the form it must be placed in:
    the orientation of a mirror or a splitter, the direction a one-sided
    mirror's shiny face points in, and a filter just as it was given. A board
    whose targets are all lit before anything is placed is solved by
    [pieces = []], giving [Some []]. A piece that {!Board.place} refuses (a
    source, a wall or a target) can never be placed, so the answer is then
    [None].

    It searches twice. The first pass passes a [?candidates] offering only the
    cells a beam currently passes through, since nowhere else can a piece change
    the light; the second, which runs whenever the first returns [None], is the
    plain every-cell search. The pruning cannot change {i whether} an answer
    comes back, only which one and how long it takes: a solution the first pass
    finds is a real solution, because [solved] judged a complete placement; and
    a solution it misses is found by the pass after it.

    The second pass is not a safety net for odd boards, and leaving it out would
    be a bug rather than a speed-up. Every piece given is placed, so a solution
    may have to park a piece somewhere harmless — on a cell no beam reaches —
    and the pruning hook will never offer such a cell, whatever order the pieces
    come in. Reordering the pieces does not fix that; running the every-cell
    search does.

    Cost is {!search}'s, twice over in the worst case, and the every-cell pass
    is what bounds it: the tutorial level, with 36 empty cells and a splitter
    and a mirror to place, is at most 36 × 35 × 16 traces, about 20 000 — where
    the 16 is four forms for the splitter times four for the mirror, not a
    constant. A one-sided mirror has eight forms, so using one in place of the
    mirror makes it 36 × 35 × 32, about 40 000; a filter has one form and would
    quarter the original. A board with no solution pays the pruned pass and then
    that full amount, but the pruned pass is cheap in absolute terms — a handful
    of cells lie on a beam rather than 36 — so the overhead is a fraction of a
    percent. On the hardest boards in [docs/investigations/solver-timing.md] it
    turns seconds into milliseconds.

    It is not always cheaper, and the same tables show it: on the 6x6 level
    generated from seed 1 the every-cell search stumbles onto an answer in 16
    traces while the pruned pass takes 124, because pruning pays a trace of its
    own on every call to decide what to offer. Pruning is a large win on a hard
    board and a small loss on a lucky one. What it never does is change whether
    an answer exists — only which one comes back first, and how long that takes.
    A caller that needs a {i particular} solution must not rely on which. *)

(** {1 Questions a board can be asked}

    {!solve} answers "how does this come out?". The three values below answer
    the three questions the UI and the generator ask instead: what should the
    player do next, how many ways are there, and can the pieces left still
    finish it. Each is a search over exactly the placements {!solve} considers,
    so each inherits the guarantees above.

    Two of them are capped, because they answer while a player waits. The budget
    is a number of {i traces}, meaning complete placements judged, which is the
    unit of every figure in [docs/investigations/solver-timing.md] and so the
    unit the numbers were read off in. The partial boards {!solve}'s pruning
    traces on the way are not traces in that sense and are not counted.
    {!count_solutions} is not capped: its answer is an [int], with no room in it
    to say "I ran out", so [?limit] is the only thing that stops it early.

    An answer that claims {i absence} — [`Dead_end], or a {!count_solutions}
    result below [?limit] — is made only after a search over every empty cell
    has finished. Pruning to the cells a beam reaches can skip a cell a solution
    needs, so a pruned search that found nothing is not evidence of anything;
    where the answer is a claim of absence, the every-cell search is what makes
    it. {!hint} may lean on pruning freely, because what it reports is a
    solution it found and never the absence of one. *)

val hint : Board.t -> Types.piece list -> placement option
(** [hint b pieces] is [Some p], where [p] is the first placement of some
    solution to [b] with [pieces] — the placement of the first piece of [pieces]
    in a list {!solve} could have returned — or [None] if there is no such
    solution.

    A hint is part of a real solution, never merely a plausible-looking move:
    the whole assignment is found before its first placement is handed back, so
    following a hint cannot leave the player on a board that no longer solves.
    Which solution is drawn from is {!solve}'s order, both of its passes
    included: inside the budget, [hint b pieces] is the first placement of
    whatever [solve b pieces] returns. So the hint for a board and a list of
    pieces is the same every time it is asked for.

    A board whose targets are already lit is solved by [pieces = []] and so
    gives [None] too: there is a solution, but it has no first placement.

    [None] is not proof that the board is lost. The search is capped at
    {b 20 000 traces} — there is no argument to change it, because no caller
    needs one — so [None] means only that no solution was found inside that
    budget; on a hard board a solution may exist and go unfound. {!is_dead_end}
    can tell an unfound solution from none at all, and says [`Unknown] rather
    than guessing — but only about the pieces still in hand; see there for what
    its [`Dead_end] does not mean.

    The budget is what makes a hint cheap enough to offer on every click. A
    board that has a solution is usually answered far below it, because the
    pruned pass finds one quickly — the pruned figures in
    [docs/investigations/solver-timing.md] are in the hundreds and low
    thousands. A board that has none spends the whole budget, which at the
    microseconds a trace costs there is a fraction of a second. That is the
    right trade for a value that only ever reports what it found. *)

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

    [?limit] stops the search early. For a [limit] of [1] or more the result is
    never greater than it, and a result equal to [limit] means "at least
    [limit]", with the rest of the search abandoned; below [limit] the number is
    exact and not an estimate. [~limit:2] is therefore the cheap way to ask
    whether a solution is unique — [0], [1] and [2] read as none, exactly one,
    and more than one — and it is the only affordable way to ask it on an 8x8
    board. The default is no limit, which counts every solution and costs the
    full {!search}. A [?limit] below [1] is [0], without searching at all.

    Nothing else bounds it. There is no trace budget: a count that gave up would
    be a wrong number rather than an admission, and an [int] has no way to admit
    anything. The walk is over every empty cell, with no pruning, because "fewer
    than [limit]" is a claim that no further solution exists and pruning to the
    cells a beam reaches can hide one. [?limit] is therefore the only thing that
    makes this affordable, and a caller that cannot afford an unbounded count
    must pass one. *)

val is_dead_end :
  ?max_steps:int ->
  Board.t ->
  Types.piece list ->
  [ `Dead_end | `Solvable | `Unknown ]
(** [is_dead_end b pieces] is [`Dead_end] if no placement of [pieces] on [b]
    lights every target, [`Solvable] if some placement does, and [`Unknown] if
    the search spent [max_steps] before it could tell which. A board whose
    targets are already lit is [`Solvable] with [pieces = []], so long as the
    budget allows one call of the goal test.

    The question is only about {i placements of} [pieces]. It is not about the
    pieces already on [b], some of which the player may still rotate or remove,
    so [`Dead_end] means "these leftovers will not finish it", not "the player
    has lost". Not even with nothing placed and the whole stock in hand: a level
    is won as soon as every target is lit ({!Game.is_won}), with pieces still in
    hand, while this question places every piece. With [pieces = []] it says no
    more than that [b] is unlit: there is one arrangement, the empty one, and
    the goal test decides it. A caller that shows [`Dead_end] to the player as a
    lost game will be wrong on any board one rotation away from a win, and the
    name of this function invites exactly that reading, which is why it is
    written down here.

    [`Unknown] is not evidence either way. It says only that the question went
    unanswered inside the budget: the board may well be solvable and it may well
    be lost. It must not be shown to the player as a warning and must not be
    read as reassurance; the honest reading is "ask again with a larger
    [max_steps]". That is why the answer is a three-way variant and not a
    [bool]: there is no boolean that could tell the truth here.

    [max_steps] counts traces — complete placements judged, not seconds — so the
    answer is fixed by [b], [pieces] and the budget alone. Two runs of the same
    call agree, a slow machine and a fast one agree, and a test may assert that
    a particular board and budget give [`Unknown]. A wall-clock budget would
    have none of those properties.

    The default is {b 20 000 traces}, the same budget {!hint} is given. It is
    sized for a caller that asks after every move the player makes — the game
    itself shows no dead-end warning and does not call this function — so it
    buys a decision in a fraction of a second, and that is the constraint it is
    chosen for.

    {b What that budget can and cannot answer.} [`Solvable] is cheap and almost
    always available: the pruned pass finds a solution in at most about 10 000
    traces on the boards measured in [docs/investigations/solver-timing.md] (2
    720 on 8x8 seed 2; 10 262 on the worst generated level). [`Dead_end] is not,
    because proving it needs the every-cell pass to {i finish}, and {!solve}'s
    own estimate above puts a board of 36 empty cells with two pieces at about
    20 000 traces on its own. That is just over the default: Tutorial 1's board
    with its splitter and mirror, but with its targets recoloured so that white
    light cannot match them, has no solution and needs 20 728 traces for both
    passes, so the default answers [`Unknown] there. [`Dead_end] is reachable on
    boards with fewer empty cells, and on any board once the player is down to
    their {i last} piece, where the exhaustive pass is 132 traces on a 6x6, 184
    on a 7x7 and 244 on an 8x8. Two pieces in hand already cost 16 896 traces on
    the measured 6x6 board (33 empty cells) and 33 120 on the 7x7 (46), for both
    passes on a board with no solution; fewer empty cells, or a filter, which
    has one form, cost less. So above the smallest boards the honest answer with
    anything more than one piece left is [`Unknown]. A caller that wants a
    warning it can rely on should ask when few pieces remain, which is also when
    being stuck is worth warning about. Raising the budget far enough to change
    this would cost a visible pause on every call: the every-cell figures in
    that document run to millions of traces.

    The budget covers the whole question, both of {!solve}'s passes together, so
    [`Dead_end] is returned only once the every-cell pass has finished inside
    it. That is the point: the pruned pass alone misses any solution that parks
    a piece off every beam, and reporting such a board as [`Dead_end] would be a
    wrong answer shown to the player. If the budget runs out in either pass the
    answer is [`Unknown]. *)
