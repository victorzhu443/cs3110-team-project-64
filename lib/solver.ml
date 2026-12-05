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

let rotations (p : piece) : piece list =
  match p with
  | Mirror o -> List.map (fun o' -> Mirror o') (cycle_from o)
  | Splitter o -> List.map (fun o' -> Splitter o') (cycle_from o)
  | Source _ | Wall | Target _ -> [ p ]
  (* Placeholder (AKS-2) so the build passes: the new pieces are not turned
     yet. Victor replaces this in VIC-2. *)
  | Filter _ | One_sided_mirror _ -> [ p ]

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

let solve (b : Board.t) (pieces : piece list) : placement list option =
  (* A placement the board refuses cannot be part of a solution; [search] only
     offers empty cells, so in practice that is a piece the player may not
     place. *)
  let solved ps =
    match apply b ps with
    | Ok b' -> (Tracer.trace b').all_lit
    | Error _ -> false
  in
  search ~slots:(Board.empty_cells b) ~pieces ~solved ()

(* [hint], [count_solutions] and [is_dead_end] are published as signatures
   (VIC-1c) so the generator and the UI can be written against them, and are
   implemented in VIC-2a. Nothing calls them until then; the stubs raise rather
   than return a wrong answer that a caller might believe. *)

let hint (_ : Board.t) (_ : piece list) : placement option =
  failwith "Solver.hint: not yet implemented (VIC-2a)"

let count_solutions ?limit:_ (_ : Board.t) (_ : piece list) : int =
  failwith "Solver.count_solutions: not yet implemented (VIC-2a)"

let is_dead_end ?max_steps:_ (_ : Board.t) (_ : piece list) :
    [ `Dead_end | `Solvable | `Unknown ] =
  failwith "Solver.is_dead_end: not yet implemented (VIC-2a)"
