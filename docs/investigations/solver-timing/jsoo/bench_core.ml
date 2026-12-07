(* VIC-3: what do the solver's trace budgets cost in a browser?

   Not part of the build: it is kept here for the record, as
   solver-timing/bench.ml is. To run it, copy these files into bench/ at the
   repository root, write the three dune files shown under "Reproducing" in
   solver-timing.md, and run the commands there. The dune files are not kept
   beside these sources on purpose: a dune file under docs/ would be a build
   target, which is the thing this harness is arranged to avoid.

   This module is the measuring part, shared by the native main
   (bench_native.ml) and the js_of_ocaml main (bench_js.ml). It knows
   nothing about how the clock is read or where the lines go: both are passed
   in, so the same cases run on both platforms and the only difference between
   the two tables is the platform. [now] returns wall-clock milliseconds, not
   CPU seconds: the question is how long a player waits, and in a browser the
   UI thread is blocked for that whole time.

   Budgets are counted in traces and times in milliseconds. Nothing here turns
   one into the other. *)

open Lumen
open Lumen.Types

(* ----- levels ---------------------------------------------------------- *)

(* The three difficulty presets, built by the generator rather than drawn by
   hand, so the boards are the ones the game actually deals: Easy 6x6 with two
   pieces, Medium 7x7 with three, Hard 8x8 with four. *)
let difficulties = [ Generator.Easy; Generator.Medium; Generator.Hard ]
let name_of (d : Generator.difficulty) = Generator.string_of_difficulty d
let fail_gen (e : Generator.error) = failwith (Generator.string_of_error e)

(* [fresh ~seed d] is the board the player is first shown and the pieces they
   hold: no player piece is down yet. *)
let fresh ~seed (d : Generator.difficulty) : Board.t * piece list =
  match Generator.generate ~seed ~difficulty:d with
  | Error e -> fail_gen e
  | Ok l -> (Level.board l, Level.pieces l)

(* The player holds a piece without an orientation of its own; Level.pieces
   hands every piece over Horizontal and the player turns it. A piece taken out
   of a construction's solution has the orientation the generator put it in, so
   it is turned back before being handed over. *)
let as_held (p : piece) : piece =
  match p with
  | Mirror _ -> Mirror Horizontal
  | Splitter _ -> Splitter Horizontal
  | other -> other

(* [one_left ~seed d] is the same level after the player has correctly placed
   every piece but the last: the board carries the construction's own solution
   placements for pieces 1..n-1, and the piece list holds the last one. The
   board is solvable, by putting that piece where the generator had it.

   This is the case solver.mli singles out: "on any board once the player is
   down to their last piece". It said "last piece or two" when VIC-3 began;
   these measurements are what corrected it. *)
let one_left ~seed (d : Generator.difficulty) : Board.t * piece list =
  match Generator.construct_preset ~seed ~difficulty:d with
  | Error e -> fail_gen e
  | Ok c -> (
      match Level.of_string c.text with
      | Error e -> failwith (Level.string_of_error e)
      | Ok l ->
          let n = List.length c.solution in
          let b =
            List.fold_left
              (fun (i, b) (at, p) ->
                if i >= n - 1 then (i + 1, b)
                else
                  match Board.place b at p with
                  | Ok b' -> (i + 1, b')
                  | Error e -> failwith (Board.string_of_error e))
              (0, Level.board l)
              c.solution
            |> snd
          in
          let last = snd (List.nth c.solution (n - 1)) in
          (b, [ as_held last ]))

(* ----- a board with no solution at all ---------------------------------- *)

(* Every board above is solvable, because the generator builds it that way, and
   on a solvable board the pruned pass finds the answer in a few hundred traces
   and neither budget is ever approached. That measures `Solvable, not the
   budget.

   This is the other board the budgets exist for: the source fires east into a
   wall one cell away, so no beam leaves it, the single target is never lit,
   and no placement of any piece can change that. The pruned pass has almost no
   cells to offer and gives up at once; the every-cell pass then has to walk the
   whole space. Either it finishes inside the budget, and the answer is
   `Dead_end, or it does not, and the answer is `Unknown. Which of the two
   happens at 20 000 traces is the question VIC-3 was asked.

   The grid is the preset's size and the piece list is the preset's count, all
   mirrors, as the hand-drawn levels in solver-timing.md are. The empty-cell
   count is rows * cols - 3: the source, the wall and the target. *)
let blocked_text ~(rows : int) ~(cols : int) ~(pieces : int) : string =
  let b = Buffer.create 256 in
  Buffer.add_string b "name: Blocked\n";
  Buffer.add_string b "pieces:";
  for _ = 1 to pieces do
    Buffer.add_string b " mirror"
  done;
  Buffer.add_char b '\n';
  for r = 0 to rows - 1 do
    for c = 0 to cols - 1 do
      Buffer.add_char b
        (if r = 0 && c = 0 then 'A'
         else if r = 0 && c = 1 then '#'
         else if r = rows - 1 && c = cols - 1 then 'a'
         else '.')
    done;
    Buffer.add_char b '\n'
  done;
  Buffer.add_string b "A = source E red\n";
  Buffer.add_string b "a = target red\n";
  Buffer.contents b

(* [blocked_k d k] is that board at the preset's size with [k] pieces still in
   hand, so solver.mli's claim about a player "down to their last piece" can be
   read off directly: [k = 1] is the board that sentence is about now, and
   [k = 2] the one its earlier "or two" was, before these measurements
   corrected it. [blocked d] is the preset's own piece count. *)
let blocked_k (d : Generator.difficulty) (k : int) : Board.t * piece list =
  let p : Generator.preset = Generator.preset d in
  let text = blocked_text ~rows:p.rows ~cols:p.cols ~pieces:k in
  match Level.of_string text with
  | Error e -> failwith (Level.string_of_error e)
  | Ok l -> (Level.board l, Level.pieces l)

let blocked (d : Generator.difficulty) : Board.t * piece list =
  let p : Generator.preset = Generator.preset d in
  let text = blocked_text ~rows:p.rows ~cols:p.cols ~pieces:p.pieces in
  match Level.of_string text with
  | Error e -> failwith (Level.string_of_error e)
  | Ok l -> (Level.board l, Level.pieces l)

(* ----- how an answer is reported --------------------------------------- *)

let show_pos (p : pos) = Printf.sprintf "(%d,%d)" p.row p.col

let show_hint (h : Solver.placement option) =
  match h with
  | None -> "None"
  | Some { piece; at } ->
      Printf.sprintf "Some %s %s" (Types.string_of_piece piece) (show_pos at)

let show_verdict = function
  | `Dead_end -> "`Dead_end"
  | `Solvable -> "`Solvable"
  | `Unknown -> "`Unknown"

(* ----- the cases ------------------------------------------------------- *)

type case = {
  id : string;  (** what the driver is asked to run, e.g. [easy/hint]. *)
  preset : string;  (** Easy, Medium or Hard. *)
  level : string;  (** which board: [fresh] or [one piece left]. *)
  call : string;  (** the call, written as a caller would write it. *)
  run : unit -> string;  (** runs it once and reports what it answered. *)
}

let cases_for ~seed (d : Generator.difficulty) : case list =
  let short = String.lowercase_ascii (name_of d) in
  let b, pieces = fresh ~seed d in
  let b1, piece1 = one_left ~seed d in
  let b2, piece2 = blocked d in
  let b1s, piece1s = blocked_k d 1 in
  let b2s, piece2s = blocked_k d 2 in
  [
    {
      id = short ^ "/hint";
      preset = name_of d;
      level = "fresh";
      call = "Solver.hint";
      run = (fun () -> show_hint (Solver.hint b pieces));
    };
    {
      id = short ^ "/dead_end";
      preset = name_of d;
      level = "fresh";
      call = "Solver.is_dead_end";
      run = (fun () -> show_verdict (Solver.is_dead_end b pieces));
    };
    {
      id = short ^ "/dead_end_1";
      preset = name_of d;
      level = "one piece left";
      call = "Solver.is_dead_end";
      run = (fun () -> show_verdict (Solver.is_dead_end b1 piece1));
    };
    {
      id = short ^ "/dead_end_stuck";
      preset = name_of d;
      level = "no solution";
      call = "Solver.is_dead_end";
      run = (fun () -> show_verdict (Solver.is_dead_end b2 piece2));
    };
    {
      id = short ^ "/hint_stuck";
      preset = name_of d;
      level = "no solution";
      call = "Solver.hint";
      run = (fun () -> show_hint (Solver.hint b2 piece2));
    };
    {
      id = short ^ "/stuck_1";
      preset = name_of d;
      level = "no solution, 1 piece in hand";
      call = "Solver.is_dead_end";
      run = (fun () -> show_verdict (Solver.is_dead_end b1s piece1s));
    };
    {
      id = short ^ "/stuck_2";
      preset = name_of d;
      level = "no solution, 2 pieces in hand";
      call = "Solver.is_dead_end";
      run = (fun () -> show_verdict (Solver.is_dead_end b2s piece2s));
    };
    {
      id = short ^ "/count2";
      preset = name_of d;
      level = "fresh";
      call = "Solver.count_solutions ~limit:2";
      run = (fun () -> string_of_int (Solver.count_solutions ~limit:2 b pieces));
    };
  ]

let all_cases ~seed = List.concat_map (cases_for ~seed) difficulties

(* ----- timing ---------------------------------------------------------- *)

(* [measure now c] runs [c] once; if that took less than [floor_ms] it runs it
   again until the total is above the floor and divides, so a sub-millisecond
   call is not reported as the resolution of the clock. The functions are pure
   and deterministic, so every repeat does the same work and returns the same
   answer. *)
let floor_ms = 200.0
let max_reps = 2000

type timing = {
  answer : string;
  first_ms : float;
      (** The one call, cold: what a player waits for, and in a browser how long
          the UI thread is held. *)
  mean_ms : float;  (** The mean over [reps] calls, or [first_ms] when 1. *)
  reps : int;
}

let measure (now : unit -> float) (c : case) : timing =
  let t0 = now () in
  let answer = c.run () in
  let first = now () -. t0 in
  if first >= floor_ms then
    { answer; first_ms = first; mean_ms = first; reps = 1 }
  else
    let reps =
      if first <= 0.0 then max_reps
      else min max_reps (max 1 (int_of_float (floor_ms /. first)))
    in
    let t1 = now () in
    for _ = 1 to reps do
      ignore (c.run ())
    done;
    let total = now () -. t1 in
    { answer; first_ms = first; mean_ms = total /. float_of_int reps; reps }

(* ----- the cost of one trace ------------------------------------------- *)

(* [is_dead_end] is the one budgeted call that takes its budget as an argument,
   and on a board it cannot settle it spends every trace of it. Timing it at
   several budgets on such a board therefore prices a trace directly, in
   milliseconds per trace, without any part of the harness having to count
   traces itself. The fit is the slope between the smallest and largest budget,
   so the fixed cost of setting the search up drops out.

   Every row is reported, but the slope is a price per trace only for a board
   that answers `Unknown at every budget in the list: where it settles (Easy
   does, inside 20 000), the budget is not what it spent. *)
let trace_cost (now : unit -> float) ~seed:_ (d : Generator.difficulty) :
    (int * float * string) list =
  let b, pieces = blocked d in
  List.map
    (fun budget ->
      let t0 = now () in
      let v = Solver.is_dead_end ~max_steps:budget b pieces in
      let ms = now () -. t0 in
      (budget, ms, show_verdict v))
    [ 5_000; 10_000; 20_000; 50_000 ]

(* ----- how big is the question? ----------------------------------------- *)

(* [threshold d k] is the smallest [max_steps] at which [is_dead_end] stops
   saying `Unknown on the no-solution board of [d]'s size with [k] pieces in
   hand — which is exactly the number of traces both of [solve]'s passes make
   when they run to the end. It is found by bisection on the public argument:
   nothing here counts traces itself, and nothing is derived from a
   combinatorial bound.

   A trace count does not depend on the platform; it is the same number
   natively and in a browser, which is the property [max_steps] was given a
   unit of traces for. Only the milliseconds differ.

   [hi] is the first power of two at which the call answers, so a search that
   needs more than [limit] traces is reported as unbounded rather than run. *)
let threshold ?(limit = 40_000_000) (d : Generator.difficulty) (k : int) :
    int option =
  let b, pieces = blocked_k d k in
  let answers n = Solver.is_dead_end ~max_steps:n b pieces <> `Unknown in
  let rec grow n =
    if n > limit then None else if answers n then Some n else grow (n * 2)
  in
  match grow 1 with
  | None -> None
  | Some hi ->
      let rec bisect lo hi =
        (* lo does not answer (or is 0), hi does. *)
        if hi - lo <= 1 then hi
        else
          let mid = lo + ((hi - lo) / 2) in
          if answers mid then bisect lo mid else bisect mid hi
      in
      Some (bisect (hi / 2) hi)

(* [solvable_threshold ~seed d] is the smallest [max_steps] at which
   [is_dead_end] on the generated board of [d] answers `Solvable instead of
   `Unknown — the number of traces the search needs to find a solution, and so
   the budget {!Solver.hint} actually has to have on that board. Bisection on
   the public argument again; nothing counts traces by hand.

   [one_left] is the same for the board with a single piece still in hand. *)
let solvable_threshold ?(limit = 8_000_000) ~seed (d : Generator.difficulty)
    ~(last_piece_only : bool) : int option =
  let b, pieces = if last_piece_only then one_left ~seed d else fresh ~seed d in
  let answers n = Solver.is_dead_end ~max_steps:n b pieces <> `Unknown in
  let rec grow n =
    if n > limit then None else if answers n then Some n else grow (n * 2)
  in
  match grow 1 with
  | None -> None
  | Some hi ->
      let rec bisect lo hi =
        if hi - lo <= 1 then hi
        else
          let mid = lo + ((hi - lo) / 2) in
          if answers mid then bisect lo mid else bisect mid hi
      in
      Some (bisect (hi / 2) hi)

let run_solvable_thresholds ~seed ~(emit : string -> unit) : unit =
  emit "| preset | board | traces needed to answer `Solvable |";
  emit "|---|---|---|";
  List.iter
    (fun d ->
      List.iter
        (fun (label, last_piece_only) ->
          let t =
            match solvable_threshold ~seed d ~last_piece_only with
            | Some n -> string_of_int n
            | None -> "> the limit"
          in
          emit (Printf.sprintf "| %s | %s | %s |" (name_of d) label t))
        [ ("fresh", false); ("one piece left", true) ])
    difficulties

let run_thresholds ?limit ~(emit : string -> unit)
    (work : (Generator.difficulty * int) list) : unit =
  emit "| preset | pieces in hand | traces the exhaustive pass makes |";
  emit "|---|---|---|";
  List.iter
    (fun (d, k) ->
      let t =
        match threshold ?limit d k with
        | Some n -> string_of_int n
        | None -> "> the limit"
      in
      emit (Printf.sprintf "| %s | %d | %s |" (name_of d) k t))
    work

(* ----- output ---------------------------------------------------------- *)

(* The table rows, as markdown, one string per line. [emit] is told where they
   go: stdout natively, the page in the browser. *)

let header =
  [
    "| preset | board | call | answer | first call ms | mean ms | reps |";
    "|---|---|---|---|---|---|---|";
  ]

let row (c : case) (t : timing) =
  Printf.sprintf "| %s | %s | %s | %s | %.3f | %.3f | %d |" c.preset c.level
    c.call t.answer t.first_ms t.mean_ms t.reps

(* [run_one] is what the drivers call: it runs the single case whose id is
   [id], or every case when [id] is ["all"], emitting one row each. Running one
   case per process is how the native driver puts a wall-clock cap on
   [count_solutions], which has no budget of its own and cannot be
   interrupted. *)
let run_one (now : unit -> float) ~seed ~(emit : string -> unit) (id : string) :
    unit =
  List.iter
    (fun c -> if id = "all" || id = c.id then emit (row c (measure now c)))
    (all_cases ~seed)

let run_trace_cost (now : unit -> float) ~seed ~(emit : string -> unit) : unit =
  emit "| preset | budget (traces) | ms | answer |";
  emit "|---|---|---|---|";
  List.iter
    (fun d ->
      List.iter
        (fun (budget, ms, v) ->
          emit
            (Printf.sprintf "| %s | %d | %.3f | %s |" (name_of d) budget ms v))
        (trace_cost now ~seed d))
    difficulties
