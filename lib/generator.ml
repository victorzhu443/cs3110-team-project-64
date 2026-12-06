open Types

type error =
  | Invalid_size of int * int
  | Gave_up of int
  | Unreadable_text of Level.error

type difficulty = Easy | Medium | Hard

type preset = {
  rows : int;
  cols : int;
  pieces : int;
  splitters : bool;
  decoys : int;
}

type construction = {
  rows : int;
  cols : int;
  fixed : (pos * piece) list;
  solution : (pos * piece) list;
  text : string;
}

let min_size = 4
let max_size = 20
let max_attempts = 1000

let string_of_error = function
  | Invalid_size (rows, cols) ->
      Printf.sprintf
        "A %d by %d board is not allowed: rows and columns must each be \
         between %d and %d."
        rows cols min_size max_size
  | Gave_up n -> Printf.sprintf "No valid level was found after %d tries." n
  | Unreadable_text e ->
      "The generated level could not be read back: " ^ Level.string_of_error e

(* ---------- Difficulty presets ---------- *)

let all_difficulties = [ Easy; Medium; Hard ]

let string_of_difficulty = function
  | Easy -> "Easy"
  | Medium -> "Medium"
  | Hard -> "Hard"

let difficulty_of_string s =
  let s = String.lowercase_ascii (String.trim s) in
  List.find_opt
    (fun d -> String.lowercase_ascii (string_of_difficulty d) = s)
    all_difficulties

(* The numbers Sohan chose for MS3 (SOH-1). Hard's 8x8 with four pieces is the
   largest case in docs/investigations/solver-timing.md that the pruned search
   still solves in milliseconds. *)
let preset = function
  | Easy -> { rows = 6; cols = 6; pieces = 2; splitters = false; decoys = 2 }
  | Medium -> { rows = 7; cols = 7; pieces = 3; splitters = true; decoys = 4 }
  | Hard -> { rows = 8; cols = 8; pieces = 4; splitters = true; decoys = 6 }

(* ---------- What a generated level is made of ---------- *)

(* MS2 levels only need straight beams (D1), so sources point N, E, S or W. *)
let source_dirs = [| N; E; S; W |]

(* Every color except black (no channels on). *)
let source_colors =
  [|
    { r = true; g = false; b = false };
    { r = false; g = true; b = false };
    { r = false; g = false; b = true };
    { r = true; g = true; b = false };
    { r = true; g = false; b = true };
    { r = false; g = true; b = true };
    { r = true; g = true; b = true };
  |]

(* A straight beam meeting a diagonal piece turns 90 degrees. A Horizontal or
   Vertical one would send it straight back or stop it edge-on (D22), so the
   generator only places diagonal pieces. The player can still rotate them. *)
let player_pieces =
  [| Mirror Slash; Mirror Backslash; Splitter Slash; Splitter Backslash |]

let mirrors_only = [| Mirror Slash; Mirror Backslash |]

(* About one cell in ten is a wall. *)
let wall_count rows cols = rows * cols / 10

(* Two or three pieces for the player to place. *)
let min_pieces = 2
let max_pieces = 3

(* ---------- The grid being built ---------- *)

(* The generator builds its level as a map from cells to pieces and traces it
   with [Tracer.trace_grid], so it needs no working [Board]. A cell missing
   from the map is empty. *)
module Grid = Map.Make (struct
  type t = pos

  let compare = compare
end)

(* Every cell in reading order. *)
let all_cells rows cols =
  List.concat_map
    (fun row -> List.init cols (fun col -> { row; col }))
    (List.init rows Fun.id)

let empty_cells rows cols grid =
  List.filter (fun p -> not (Grid.mem p grid)) (all_cells rows cols)

let trace rows cols grid =
  Tracer.trace_grid ~rows ~cols ~cell_at:(fun p -> Grid.find_opt p grid)

(* The cells some beam passes through, sorted and without duplicates, so the
   result does not depend on the order the tracer lists them in. *)
let beam_cells (r : Tracer.result) =
  List.sort_uniq compare
    (List.map (fun (s : Tracer.segment) -> s.at) r.segments)

let opposite = function
  | N -> S
  | NE -> SW
  | E -> W
  | SE -> NW
  | S -> N
  | SW -> NE
  | W -> E
  | NW -> SE

(* ---------- Small helpers ---------- *)

(* Inside one attempt, any failure just means "try another level", so the
   attempt works in [option]. *)
let ( let* ) = Option.bind
let pick rng arr = arr.(Random.State.int rng (Array.length arr))

let pick_list rng = function
  | [] -> None
  | l -> Some (List.nth l (Random.State.int rng (List.length l)))

(* ---------- The steps of one attempt ---------- *)

let rec add_walls rng rows cols grid n =
  if n = 0 then Some grid
  else
    let* p = pick_list rng (empty_cells rows cols grid) in
    add_walls rng rows cols (Grid.add p Wall grid) (n - 1)

(* Place [n] player pieces, one at a time, each on an empty cell that a beam
   currently passes through. Returns the grid and the placements in order. *)
let rec add_pieces rng rows cols kinds grid placed n =
  if n = 0 then Some (grid, List.rev placed)
  else
    let cells =
      List.filter
        (fun p -> not (Grid.mem p grid))
        (beam_cells (trace rows cols grid))
    in
    let* p = pick_list rng cells in
    let piece = pick rng kinds in
    add_pieces rng rows cols kinds (Grid.add p piece grid)
      ((p, piece) :: placed) (n - 1)

(* Where a beam's path ends, and so where its target goes: the last cell on the
   board for a beam that runs off the edge, and the cell before the wall for a
   beam that hits one (the ending names the wall's own cell). The cell must be
   empty. A loop or a mirror met edge-on gives [None]. *)
let target_spot grid (e : Tracer.ending) =
  let cell =
    match e.reason with
    | Tracer.Left_board -> Some e.last
    | Tracer.Hit_wall -> Some (step e.last (opposite e.heading))
    | Tracer.Hit_mirror_edge | Tracer.Looped -> None
    (* The generator places no filters or one-sided mirrors yet (ANV-3). *)
    | Tracer.Filtered_out | Tracer.Hit_mirror_back -> None
  in
  match cell with
  | Some p when not (Grid.mem p grid) -> Some (p, e.beam_color)
  | _ -> None

(* A spot for every beam's end, or [None] if any beam has none. Two beams
   ending in the same cell share one target. *)
let target_spots grid (r : Tracer.result) =
  let spots = List.map (target_spot grid) r.endings in
  if List.mem None spots then None
  else
    let spots = List.sort_uniq compare (List.filter_map Fun.id spots) in
    let cells = List.map fst spots in
    if List.length (List.sort_uniq compare cells) <> List.length cells then None
    else Some spots

(* The guarantees promised in generator.mli, checked on the finished level
   rather than trusted. *)
let passes_checks rows cols level_grid solution =
  let unsolved_at_start = not (trace rows cols level_grid).all_lit in
  let full =
    List.fold_left (fun g (p, piece) -> Grid.add p piece g) level_grid solution
  in
  let r = trace rows cols full in
  let hit = beam_cells r in
  unsolved_at_start && r.all_lit
  && List.for_all (fun (p, _) -> List.mem p hit) solution

(* ---------- Writing the level as text ---------- *)

(* The word the [pieces:] line uses. The solution only holds mirrors and
   splitters. *)
let kind_word = function Splitter _ -> "splitter" | _ -> "mirror"

(* The level in the format of docs/LEVEL-FORMAT.md. The one source is [A]; each
   target color gets its own lowercase letter, in the order the colors first
   appear in reading order. *)
let to_text ~name rows cols grid solution =
  let target_colors =
    List.fold_left
      (fun acc (_, piece) ->
        match piece with
        | Target c when not (List.mem c acc) -> acc @ [ c ]
        | _ -> acc)
      [] (Grid.bindings grid)
  in
  let letter_of c =
    let rec index i = function
      | [] -> 0
      | x :: rest -> if x = c then i else index (i + 1) rest
    in
    Char.chr (Char.code 'a' + index 0 target_colors)
  in
  let char_at p =
    match Grid.find_opt p grid with
    | None -> '.'
    | Some Wall -> '#'
    | Some (Source _) -> 'A'
    | Some (Target c) -> letter_of c
    (* Never in a generated level's fixed pieces. *)
    | Some (Mirror _ | Splitter _ | Filter _ | One_sided_mirror _) -> '.'
  in
  let row r = String.init cols (fun col -> char_at { row = r; col }) in
  let source_lines =
    List.filter_map
      (fun (_, piece) ->
        match piece with
        | Source (d, c) ->
            Some
              (Printf.sprintf "A = source %s %s" (string_of_dir d)
                 (string_of_color c))
        | _ -> None)
      (Grid.bindings grid)
  in
  let target_lines =
    List.map
      (fun c ->
        Printf.sprintf "%c = target %s" (letter_of c) (string_of_color c))
      target_colors
  in
  String.concat "\n"
    ([
       "name: " ^ name;
       "pieces: "
       ^ String.concat " " (List.map (fun (_, p) -> kind_word p) solution);
       "";
     ]
    @ List.init rows row @ [ "" ] @ source_lines @ target_lines)
  ^ "\n"

(* ---------- Decoy walls ---------- *)

(* Add [n] walls on cells that are empty and that no beam passes through once
   the solution is in place. The beams never enter those cells, so the walls
   cannot change how the solution traces; [passes_checks] confirms it anyway. *)
let add_decoys rng rows cols level_grid solution n =
  let full =
    List.fold_left (fun g (p, piece) -> Grid.add p piece g) level_grid solution
  in
  let lit = beam_cells (trace rows cols full) in
  let rec go grid n =
    if n = 0 then Some grid
    else
      let free =
        List.filter
          (fun p -> not (Grid.mem p grid || List.mem p lit))
          (empty_cells rows cols full)
      in
      let* p = pick_list rng free in
      go (Grid.add p Wall grid) (n - 1)
  in
  go level_grid n

(* ---------- One attempt ---------- *)

(* What one call of [attempt] is asked to build. [construct] uses 2 or 3 pieces
   of any kind and no decoys; a preset fixes the count, the kinds and the
   decoys. *)
type recipe = {
  min_n : int;
  max_n : int;
  kinds : piece array;
  decoy_count : int;
  name : string;
}

(* Each random draw is its own [let] so the draws happen in a fixed order.
   OCaml does not promise the order in which a function's arguments are
   evaluated. With no decoys the draws are exactly those of the MS2 generator,
   so [construct] gives the same level for a seed as it did in MS2 (the levels
   in docs/investigations/solver-timing.md). *)
let attempt rng ~rows ~cols recipe =
  let* source_cell = pick_list rng (all_cells rows cols) in
  let dir = pick rng source_dirs in
  let color = pick rng source_colors in
  let base = Grid.singleton source_cell (Source (dir, color)) in
  let* base = add_walls rng rows cols base (wall_count rows cols) in
  let n =
    recipe.min_n + Random.State.int rng (recipe.max_n - recipe.min_n + 1)
  in
  let* with_pieces, solution =
    add_pieces rng rows cols recipe.kinds base [] n
  in
  let* spots = target_spots with_pieces (trace rows cols with_pieces) in
  let level_grid =
    List.fold_left (fun g (p, c) -> Grid.add p (Target c) g) base spots
  in
  let* level_grid =
    add_decoys rng rows cols level_grid solution recipe.decoy_count
  in
  if not (passes_checks rows cols level_grid solution) then None
  else
    Some
      {
        rows;
        cols;
        (* [Grid.bindings] is sorted by row, then column: reading order. *)
        fixed = Grid.bindings level_grid;
        solution;
        text = to_text ~name:recipe.name rows cols level_grid solution;
      }

(* ---------- Public functions ---------- *)

(* Up to [max_attempts] tries from one random state made from [seed]. *)
(* The next construction that passes every check, drawing from [rng], within
   [max_attempts] tries. *)
let next_candidate rng ~rows ~cols recipe =
  let rec loop tries =
    if tries = max_attempts then Error (Gave_up max_attempts)
    else
      match attempt rng ~rows ~cols recipe with
      | Some c -> Ok c
      | None -> loop (tries + 1)
  in
  loop 0

let run ~seed ~rows ~cols recipe =
  next_candidate (Random.State.make [| seed |]) ~rows ~cols recipe

let construct ~seed ~rows ~cols =
  let ok_size n = min_size <= n && n <= max_size in
  if not (ok_size rows && ok_size cols) then Error (Invalid_size (rows, cols))
  else
    run ~seed ~rows ~cols
      {
        min_n = min_pieces;
        max_n = max_pieces;
        kinds = player_pieces;
        decoy_count = 0;
        name = Printf.sprintf "generated-%d-%dx%d" seed rows cols;
      }

(* The grid size and recipe a preset stands for. *)
let preset_recipe ~seed difficulty =
  let p = preset difficulty in
  ( p.rows,
    p.cols,
    {
      min_n = p.pieces;
      max_n = p.pieces;
      kinds = (if p.splitters then player_pieces else mirrors_only);
      decoy_count = p.decoys;
      name =
        Printf.sprintf "generated-%s-%d"
          (String.lowercase_ascii (string_of_difficulty difficulty))
          seed;
    } )

let construct_preset ~seed ~difficulty =
  let rows, cols, recipe = preset_recipe ~seed difficulty in
  run ~seed ~rows ~cols recipe

let level_of (c : construction) =
  Result.map_error (fun e -> Unreadable_text e) (Level.of_string c.text)

let generate ~seed ~difficulty =
  Result.bind (construct_preset ~seed ~difficulty) level_of

(* ---------- Preferring levels with one solution (SOH-2) ---------- *)

type uniqueness = Unique | Several | Unknown

let max_unique_tries = 10

(* Only Easy is checked. [Solver.count_solutions] walks every cell with no step
   budget, and proving a level unique means finishing that walk. Measured on
   Dec 6: at most about 0.1 s per Easy level (0.25 s for a whole
   [construct_unique]), about 20 to 23 s per Medium level, and an estimated
   hours for a unique Hard level. *)
let checks_uniqueness = function Easy -> true | Medium | Hard -> false

(* The only place the generator asks the solver anything. A level built here
   always has a solution, so a count of 0 would be a solver fault; it is
   treated as "could not tell". *)
let uniqueness_of l =
  match Solver.count_solutions ~limit:2 (Level.board l) (Level.pieces l) with
  | 1 -> Unique
  | n when n >= 2 -> Several
  | _ -> Unknown

let construct_unique ~seed ~difficulty =
  let rows, cols, recipe = preset_recipe ~seed difficulty in
  (* The same random state as [construct_preset], so the first candidate is
     exactly its level; later candidates keep drawing from it. *)
  let rng = Random.State.make [| seed |] in
  let next () =
    Result.bind (next_candidate rng ~rows ~cols recipe) (fun c ->
        Result.map (fun l -> (c, uniqueness_of l)) (level_of c))
  in
  (* [first] is the fallback. A later candidate that cannot be built is
     skipped rather than reported. *)
  let rec loop tries first =
    if tries = max_unique_tries then Ok first
    else
      match next () with
      | Ok ((_, Unique) as found) -> Ok found
      | Ok _ | Error _ -> loop (tries + 1) first
  in
  if not (checks_uniqueness difficulty) then
    Result.map (fun c -> (c, Unknown)) (construct_preset ~seed ~difficulty)
  else
    Result.bind (next ()) (fun first ->
        match first with _, Unique -> Ok first | _ -> loop 1 first)

let generate_unique ~seed ~difficulty =
  Result.bind (construct_unique ~seed ~difficulty) (fun (c, u) ->
      Result.map (fun l -> (l, u)) (level_of c))
