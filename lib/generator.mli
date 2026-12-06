(** Builds puzzle levels that are solvable by construction.

    The generator works backwards (decision D9). It puts one light source and a
    few walls on an empty grid, places two or three of the player's pieces where
    the beam passes, traces the beams, and puts a target of the beam's color
    where each beam ends. Then it takes the pieces back off and gives them to
    the player. The targets sit exactly where those pieces send the light, so
    putting the pieces back lights every target.

    {1 How a level comes out}

    {!construct} builds the level as a list of pieces and as text in the level
    file format ([docs/LEVEL-FORMAT.md]), and traces it with
    {!Tracer.trace_grid}, so it needs only the tracer. The text is what
    {!Level.of_string} reads, and it can also be saved as a [.lvl] file.

    {!construct_preset} does the same for one of three difficulty presets (Easy,
    Medium, Hard), which fix the board size and the number of pieces, and also
    adds decoy walls: walls on cells that no beam of the solution passes
    through, so they never change the answer but leave the board less empty and
    close off some other routes. {!generate} reads a preset's text back with
    {!Level.of_string} and gives the {!Level.t} the game plays.

    All randomness comes from the seed. The same seed and size (or the same seed
    and difficulty) always give the same level on the same OCaml version.
    Nothing here reads input or prints, and nothing here depends on
    [js_of_ocaml], so the browser build can call it directly. *)

(** Why no level was produced. *)
type error =
  | Invalid_size of int * int
      (** [Invalid_size (rows, cols)]: a dimension is below {!min_size} or above
          {!max_size}. *)
  | Gave_up of int
      (** [Gave_up n]: [n] attempts were made and none passed every check. *)
  | Unreadable_text of Level.error
      (** The level's text was refused by {!Level.of_string}. This would mean
          the generator and the level format disagree; it never happens for
          seeds 1 to 200 at any difficulty, which the tests check. *)

(** How hard a generated level is. The numbers behind each are in {!preset}. *)
type difficulty = Easy | Medium | Hard

type preset = {
  rows : int;  (** The number of rows. *)
  cols : int;  (** The number of columns. *)
  pieces : int;  (** Exactly how many pieces the player is given. *)
  splitters : bool;
      (** Whether the player's pieces may include splitters. When [false], every
          piece is a mirror. *)
  decoys : int;
      (** How many decoy walls are added on top of the [rows * cols / 10] walls
          every level gets (about one cell in ten). *)
}
(** The numbers that a {!difficulty} stands for.

    [preset] and {!construction} both have [rows] and [cols] fields. Outside
    this module, [x.rows] on an unannotated [x] is read as a {!construction}'s,
    so annotate a preset: [(p : Generator.preset).rows]. *)

type construction = {
  rows : int;  (** The number of rows. *)
  cols : int;  (** The number of columns. *)
  fixed : (Types.pos * Types.piece) list;
      (** The level as the player first sees it: the source, the walls and the
          targets, in reading order (top row first, left to right). *)
  solution : (Types.pos * Types.piece) list;
      (** Where the generator put each player piece, in the order it placed
          them. It is one solution, not necessarily the only one. *)
  text : string;
      (** The level in the file format of [docs/LEVEL-FORMAT.md]. Its [pieces:]
          line names the kind of each piece in [solution], in the same order;
          the player chooses the orientations. *)
}
(** A generated level together with the placement it was built from. *)

val min_size : int
(** The smallest allowed number of rows or columns: 4. *)

val max_size : int
(** The largest allowed number of rows or columns: 20. *)

val max_attempts : int
(** How many candidate levels {!construct} tries before giving up. *)

val construct : seed:int -> rows:int -> cols:int -> (construction, error) result
(** [construct ~seed ~rows ~cols] builds a [rows] by [cols] level from [seed],
    together with the placement that solves it.

    Below, "tracing" a list of pieces means
    [Tracer.trace_grid ~rows ~cols ~cell_at], where [cell_at] looks each cell up
    in that list. Every [Ok c] satisfies all of the following:
    - [c.rows = rows] and [c.cols = cols]. Every cell in [c.fixed] and
      [c.solution] is on the grid, and no cell appears twice across the two
      lists.
    - [c.fixed] holds exactly one source, pointing [N], [E], [S] or [W], with a
      color other than black; at least one target; and otherwise only walls.
    - [c.solution] holds two or three pieces. Each is a [Mirror] or a [Splitter]
      in the [Slash] or [Backslash] orientation.
    - Tracing [c.fixed] together with [c.solution] lights every target, and a
      beam passes through every piece of [c.solution].
    - Tracing [c.fixed] alone does not light every target, so the puzzle is not
      already solved.

    Errors: [Invalid_size (rows, cols)] if [rows] or [cols] is outside
    [min_size .. max_size]; [Gave_up max_attempts] if no candidate passed these
    checks. *)

val all_difficulties : difficulty list
(** [all_difficulties] is [[Easy; Medium; Hard]], easiest first, for a menu. *)

val string_of_difficulty : difficulty -> string
(** [string_of_difficulty d] is ["Easy"], ["Medium"] or ["Hard"]. *)

val difficulty_of_string : string -> difficulty option
(** [difficulty_of_string s] is the difficulty whose name is [s], ignoring case
    and surrounding spaces (so ["hard"] and [" Hard "] both give [Some Hard]),
    or [None] if [s] names none. *)

val preset : difficulty -> preset
(** [preset d] is the numbers [d] stands for:
    - [Easy]: 6 by 6, 2 pieces, mirrors only, 2 decoy walls.
    - [Medium]: 7 by 7, 3 pieces, mirrors and splitters, 4 decoy walls.
    - [Hard]: 8 by 8, 4 pieces, mirrors and splitters, 6 decoy walls.

    Every size is within {!min_size} .. {!max_size}. *)

val construct_preset :
  seed:int -> difficulty:difficulty -> (construction, error) result
(** [construct_preset ~seed ~difficulty] builds a level from [seed] with the
    numbers in [p = preset difficulty], together with the placement that solves
    it. Every [Ok c] satisfies all of the following ("tracing" as in
    {!construct}):
    - [c.rows = p.rows] and [c.cols = p.cols]. Every cell in [c.fixed] and
      [c.solution] is on the grid, and no cell appears twice across the two
      lists.
    - [c.fixed] holds exactly one source, pointing [N], [E], [S] or [W], with a
      color other than black; at least one target; and otherwise only walls.
    - [c.solution] holds exactly [p.pieces] pieces. Each is a [Mirror] or a
      [Splitter] in the [Slash] or [Backslash] orientation, and each is a
      [Mirror] if [p.splitters] is [false].
    - [c.fixed] holds exactly [p.rows * p.cols / 10 + p.decoys] walls, and at
      least [p.decoys] of them are on cells that no beam passes through when
      [c.fixed] and [c.solution] are traced together.
    - Tracing [c.fixed] together with [c.solution] lights every target, and a
      beam passes through every piece of [c.solution].
    - Tracing [c.fixed] alone does not light every target.

    Errors: [Gave_up max_attempts] if no candidate passed these checks. The
    tests check that this does not happen for seeds 1 to 200 at any difficulty.
    Any [int] is a valid seed, negative ones included. *)

val generate : seed:int -> difficulty:difficulty -> (Level.t, error) result
(** [generate ~seed ~difficulty] is the level that
    [construct_preset ~seed ~difficulty] builds, as a {!Level.t} ready to play.
    Its board holds exactly the construction's [fixed] pieces, with no player
    piece placed, and its pieces are the kinds in [solution], in the same order,
    each in the [Horizontal] orientation (as {!Level.pieces} gives every level's
    pieces). Its name is ["generated-<difficulty>-<seed>"], for example
    ["generated-hard-42"].

    Errors: as {!construct_preset}; [Unreadable_text e] if [Level.of_string]
    gives the error [e] on the construction's text. *)

(** {1 Preferring levels with one solution (SOH-2)} *)

(** What the solver said about a level's number of solutions. *)
type uniqueness =
  | Unique  (** [Solver.count_solutions ~limit:2] found exactly one solution. *)
  | Several  (** It found two or more. *)
  | Unknown
      (** The solver was not asked, or its answer made no sense. Every level of
          a difficulty outside {!checks_uniqueness} gets this, which is the
          usual case: no solver was run and nothing is wrong. It also covers a
          count of 0, which cannot happen for a level built here and would mean
          a fault in the solver or the generator. *)

val max_unique_tries : int
(** How many candidate levels {!construct_unique} checks before falling back:
    10. *)

val checks_uniqueness : difficulty -> bool
(** [checks_uniqueness d] is whether {!construct_unique} asks the solver about
    levels of difficulty [d]: [true] for [Easy] only. [Solver.count_solutions]
    has no step budget, and proving a level unique means finishing its walk over
    every cell. Measured on Dec 6 on two laptops, one call takes at most about
    0.1 s for an Easy level, so one {!construct_unique} with its up to
    {!max_unique_tries} calls takes at most about 0.25 s. For a Medium level one
    call takes about 20 to 23 s, and for a Hard level that is unique the walk
    covers the 8×8 four-piece space, estimated at hours in
    [docs/investigations/solver-timing.md]. Both are too long for the browser.
*)

val construct_unique :
  seed:int -> difficulty:difficulty -> (construction * uniqueness, error) result
(** [construct_unique ~seed ~difficulty] tries to build a level with exactly one
    solution.

    If [checks_uniqueness difficulty], it draws up to {!max_unique_tries}
    candidates from [seed], the first being
    [construct_preset ~seed ~difficulty]'s level, and asks
    [Solver.count_solutions ~limit:2] about each until one is [Unique]. It never
    asks about more than [max_unique_tries] candidates. If not, it asks the
    solver nothing and gives [construct_preset]'s level tagged [Unknown].

    Every [Ok (c, u)] satisfies everything {!construct_preset} promises for
    [difficulty], with the same level name. Either [u = Unique], or [c] is the
    first candidate, [construct_preset ~seed ~difficulty]'s, and [u] is what the
    solver said about it ([Unknown] when it was not asked). So the fallback is
    always a level that is solvable by construction. The same seed and
    difficulty always give the same result.

    Errors: only if the first candidate cannot be built or read back. That is
    [Gave_up] as for {!construct_preset}, or, when
    [checks_uniqueness difficulty], [Unreadable_text] if [Level.of_string]
    rejects its text. A later candidate that fails is skipped. *)

val generate_unique :
  seed:int -> difficulty:difficulty -> (Level.t * uniqueness, error) result
(** [generate_unique ~seed ~difficulty] is [construct_unique]'s level as a
    {!Level.t}, read in the same way as {!generate}, together with its
    {!type-uniqueness}.

    Errors: those of {!construct_unique}, or [Unreadable_text] if
    [Level.of_string] rejects the level's text. *)

val string_of_error : error -> string
(** [string_of_error e] is a sentence describing [e], suitable to show a player:
    it starts with a capital letter and ends with a full stop. For
    [Invalid_size (rows, cols)] it names [rows], [cols], {!min_size} and
    {!max_size}; for [Gave_up n] it names [n]; for [Unreadable_text le] it
    contains [Level.string_of_error le]. *)
