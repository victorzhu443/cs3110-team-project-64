open Types

type placement = { piece : Types.piece; at : Types.pos }

(** [orientation_cycle] is the four orientations in the order {!Board.rotate}
    turns through them, so trying them in this order is the same as pressing
    rotate repeatedly. *)
let orientation_cycle = [ Horizontal; Backslash; Vertical; Slash ]

(** [cycle_from o] is {!orientation_cycle} rotated to begin at [o], so the
    orientation a piece already has is tried first and the rest follow in rotate
    order. *)
let cycle_from (o : orientation) : orientation list =
  let rec split before = function
    | [] -> orientation_cycle
    | x :: rest when x = o -> (x :: rest) @ List.rev before
    | x :: rest -> split (x :: before) rest
  in
  split [] orientation_cycle

(** [cycle_from_dir d] is {!Types.all_dirs} rotated to begin at [d], so the
    direction a one-sided mirror's shiny face already points in is tried first
    and the rest follow in rotate order. [all_dirs] is the eight directions
    clockwise from [N], which is exactly the cycle {!Board.rotate} turns a
    one-sided mirror through, so this function has no copy of that order of its
    own: there is one list and both modules read it. *)
let cycle_from_dir (d : dir) : dir list =
  let rec split before = function
    | [] -> all_dirs
    | x :: rest when x = d -> (x :: rest) @ List.rev before
    | x :: rest -> split (x :: before) rest
  in
  split [] all_dirs

let rotations (p : piece) : piece list =
  match p with
  | Mirror o -> List.map (fun o' -> Mirror o') (cycle_from o)
  | Splitter o -> List.map (fun o' -> Splitter o') (cycle_from o)
  | One_sided_mirror d ->
      List.map (fun d' -> One_sided_mirror d') (cycle_from_dir d)
  (* [Board.rotate] refuses a filter with [Cannot_rotate]: its color is level
     data, not something the player turns. One form, and it is the piece
     itself. *)
  | Filter _ -> [ p ]
  | Source _ | Wall | Target _ -> [ p ]

(** [has_duplicate ps] is whether [ps] holds the same position twice. The search
    removes a cell once it is used, which is only sound if no cell is listed
    twice to begin with. *)
let has_duplicate (ps : pos list) : bool =
  let sorted = List.sort compare ps in
  let rec walk = function
    | a :: (b :: _ as rest) -> a = b || walk rest
    | _ -> false
  in
  walk sorted

let search ?(candidates = fun _ remaining -> remaining) ~(slots : pos list)
    ~(pieces : piece list) ~(solved : placement list -> bool) () :
    placement list option =
  if has_duplicate slots then
    invalid_arg "Solver.search: slots holds the same position twice";
  (* [go remaining_pieces free placed_rev] tries every way to put
     [remaining_pieces] on cells of [free]. [placed_rev] is what is already
     down, nearest placement first, so the answer is reversed on the way out. *)
  let rec go remaining_pieces free placed_rev =
    match remaining_pieces with
    | [] ->
        let ps = List.rev placed_rev in
        if solved ps then Some ps else None
    | piece :: rest ->
        let placed = List.rev placed_rev in
        (* The hook may narrow the cells; anything it invents that is not still
           free is dropped, as the interface says. *)
        let cells =
          candidates placed free |> List.filter (fun c -> List.mem c free)
        in
        let rec try_cells = function
          | [] -> None
          | cell :: others -> (
              let free' = List.filter (fun c -> c <> cell) free in
              let rec try_forms = function
                | [] -> None
                | form :: more -> (
                    match
                      go rest free' ({ piece = form; at = cell } :: placed_rev)
                    with
                    | Some answer -> Some answer
                    | None -> try_forms more)
              in
              match try_forms (rotations piece) with
              | Some answer -> Some answer
              | None -> try_cells others)
        in
        try_cells cells
  in
  go pieces slots []

let apply (b : Board.t) (ps : placement list) : (Board.t, Board.error) result =
  List.fold_left
    (fun acc { piece; at } ->
      match acc with Ok b -> Board.place b at piece | Error _ as e -> e)
    (Ok b) ps

(** [on_beam b placed remaining] is the cells of [remaining] that some beam
    passes through once [placed] is on [b]. It is the pruning hook {!search}'s
    [?candidates] was published for: a piece on a cell no beam reaches cannot
    change where the light goes, so trying it there is wasted work.

    When [placed] is an arrangement {!Board.place} refuses there is no board to
    trace, and the cells come back unnarrowed. Narrowing to nothing there would
    prune away whole branches on the strength of a board that was never looked
    at.

    This is the hook measured in [docs/investigations/solver-timing.md] (VIC-6),
    written the same way as the harness that produced those figures
    ([docs/investigations/solver-timing/bench.ml]), so the published trace
    counts describe this code. *)
let on_beam (b : Board.t) (placed : placement list) (remaining : pos list) :
    pos list =
  match apply b placed with
  | Error _ -> remaining
  | Ok b' ->
      let lit =
        List.map (fun (s : Tracer.segment) -> s.at) (Tracer.trace b').segments
      in
      List.filter (fun c -> List.mem c lit) remaining

(** [solved_on b ps] is whether putting [ps] on [b] lights every target. A
    placement the board refuses cannot be part of a solution; [search] only
    offers empty cells, so in practice that is a piece the player may not place.

    This is the goal predicate, shared by {!solve} and by the three questions
    below so that all four agree on what a solution is. *)
let solved_on (b : Board.t) (ps : placement list) : bool =
  match apply b ps with Ok b' -> (Tracer.trace b').all_lit | Error _ -> false

(** [search_both b ~slots ~pieces ~solved] searches twice: with {!on_beam} as
    [?candidates], then — whenever that comes back empty-handed — over every
    cell. See {!Solver.solve} for why the second pass is unconditional rather
    than a fallback for odd boards.

    [solved] is the same predicate in both passes, so a trace budget counted
    inside it is one budget for the pair, which is what the budgeted callers
    below want: [`Dead_end] may only be claimed once the every-cell pass has
    finished. *)
let search_both (b : Board.t) ~(slots : pos list) ~(pieces : piece list)
    ~(solved : placement list -> bool) : placement list option =
  match search ~candidates:(on_beam b) ~slots ~pieces ~solved () with
  | Some answer -> Some answer
  | None -> search ~slots ~pieces ~solved ()

let solve (b : Board.t) (pieces : piece list) : placement list option =
  search_both b ~slots:(Board.empty_cells b) ~pieces ~solved:(solved_on b)

(* ----- questions a board can be asked (VIC-2a) ------------------------ *)

exception Out_of_budget
(* Raised by a budgeted goal predicate when its trace budget is spent, and
   caught by the function that set the budget. It never leaves this module
   (AGENTS.md section 3). *)

(** [budgeted ~max_traces solved] is [solved] with a counter in front of it: it
    answers [max_traces] times and raises {!Out_of_budget} rather than answer
    again.

    The unit is {i traces} — complete placements handed to {!Tracer.trace} to be
    judged — because that is the unit of every figure in
    [docs/investigations/solver-timing.md], which is where the budgets below
    were read off. The partial boards {!on_beam} traces while pruning are not
    traces in that sense and are not counted; the harness that produced those
    figures counted the same way ([docs/investigations/solver-timing/bench.ml]).

    Counting here rather than in [search] is deliberate: [search]'s published
    signature does not change, so the committed harness and the pruning tests go
    on meaning what they meant. For any one argument the wrapper still gives
    [solved]'s own answer, so [search]'s assumption that the predicate is a
    function of its argument holds for every answer it is given; what the
    counter decides is when answering stops, not what any answer is. *)
let budgeted ~(max_traces : int) (solved : placement list -> bool) :
    placement list -> bool =
  let traces = ref 0 in
  fun ps ->
    if !traces >= max_traces then raise Out_of_budget;
    incr traces;
    solved ps

(** [hint_traces] is {!hint}'s budget, measured rather than guessed: over
    twenty-four generated preset boards the hardest hint needed 10 262 traces,
    so 20 000 is about twice the worst case seen. It was 50 000 until the
    browser timings went in. The extra 30 000 could only ever be spent on a
    board whose answer is [None], which is not a claim of absence anyway, and
    spending them costs the player 0.84 s of frozen page instead of 0.34 s. *)
let hint_traces = 20_000

(** [dead_end_traces] is {!is_dead_end}'s default budget, the same figure
    {!hint} is given, sized for a caller that asks after every move; the game
    itself does not call {!is_dead_end}. *)
let dead_end_traces = 20_000

let hint (b : Board.t) (pieces : piece list) : placement option =
  let solved = budgeted ~max_traces:hint_traces (solved_on b) in
  let found =
    try search_both b ~slots:(Board.empty_cells b) ~pieces ~solved
    with Out_of_budget -> None
  in
  (* [Some []] is a board already lit with nothing to place: a solution with no
     first placement, so there is no hint to give. *)
  match found with
  | Some (q :: _) -> Some q
  | Some [] | None -> None

module Solution_set = Set.Make (struct
  type t = placement list

  let compare = compare
end)
(* Solutions keyed by their sorted placement list, so the [k!] orders in which
   [k] identical pieces reach the same arrangement collapse to one member,
   while a cell holding a different piece — or the same piece turned a
   different way — gives a different key. *)

exception Enough
(* Raised once [?limit] distinct solutions are in hand, to abandon the rest of
   the walk. Caught in [count_solutions]. *)

(** [enumerate ~slots ~pieces ~visit] hands [visit] every way of putting every
    piece of [pieces] on a cell of its own drawn from [slots], each piece in
    each of its {!rotations}. It is {!search}'s walk with the early exit taken
    out: [search] stops at the first arrangement its predicate accepts, and
    counting needs all of them, with the placements in hand rather than just a
    verdict. [visit] stops the walk by raising.

    There is no pruning here, on purpose. "Fewer than [limit]" is a claim that
    no further solution exists, and only a walk over every cell can make it;
    {!on_beam} would hide a solution that parks a piece off every beam, exactly
    as it does in {!solve}'s first pass.

    @raise Invalid_argument
      if [slots] holds a repeated position, as {!search} does and for the same
      reason: a cell is removed once it is used. *)
let enumerate ~(slots : pos list) ~(pieces : piece list)
    ~(visit : placement list -> unit) : unit =
  if has_duplicate slots then
    invalid_arg "Solver.count_solutions: slots holds the same position twice";
  let rec go remaining_pieces free placed_rev =
    match remaining_pieces with
    | [] -> visit (List.rev placed_rev)
    | piece :: rest ->
        List.iter
          (fun cell ->
            let free' = List.filter (fun c -> c <> cell) free in
            List.iter
              (fun form ->
                go rest free' ({ piece = form; at = cell } :: placed_rev))
              (rotations piece))
          free
  in
  go pieces slots []

let count_solutions ?limit (b : Board.t) (pieces : piece list) : int =
  let cap = match limit with None -> max_int | Some n -> n in
  if cap < 1 then 0
  else
    let solved = solved_on b in
    let seen = ref Solution_set.empty in
    let visit ps =
      if solved ps then begin
        let key = List.sort compare ps in
        if not (Solution_set.mem key !seen) then begin
          seen := Solution_set.add key !seen;
          if Solution_set.cardinal !seen >= cap then raise Enough
        end
      end
    in
    (try enumerate ~slots:(Board.empty_cells b) ~pieces ~visit
     with Enough -> ());
    Solution_set.cardinal !seen

let is_dead_end ?(max_steps = dead_end_traces) (b : Board.t)
    (pieces : piece list) : [ `Dead_end | `Solvable | `Unknown ] =
  (* One budget for both of [search_both]'s passes, so [`Dead_end] is only
     reached once the every-cell pass has finished inside it. A pruned pass
     that found nothing is not evidence of anything, and reporting it as
     [`Dead_end] would be a wrong answer shown to the player. *)
  let solved = budgeted ~max_traces:max_steps (solved_on b) in
  match search_both b ~slots:(Board.empty_cells b) ~pieces ~solved with
  | Some _ -> `Solvable
  | None -> `Dead_end
  | exception Out_of_budget -> `Unknown
