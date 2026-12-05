(* Tests for Generator (MS2 tasks SOH-1 and SOH-4; MS3 task SOH-1).

   Every check is a rule stated in generator.mli that must hold for every seed
   (D13: a generator result is checked by a property). No expected value comes
   from running the generator and copying what it printed. *)

open OUnit2
open Lumen
open Lumen.Types

let seeds = List.init 200 (fun i -> i + 1)
let say seed what = Printf.sprintf "seed %d: %s" seed what
let where p = Test_util.string_of_pos p

(* Where a test's levels come from: [construct] at a size, or
   [construct_preset] at a difficulty. *)
type source = Size of int * int | Preset of Generator.difficulty

let label = function
  | Size (rows, cols) -> Printf.sprintf "%dx%d" rows cols
  | Preset d -> Generator.string_of_difficulty d

let dims = function
  | Size (rows, cols) -> (rows, cols)
  | Preset d ->
      let p = Generator.preset d in
      (p.rows, p.cols)

let build source seed =
  match source with
  | Size (rows, cols) -> Generator.construct ~seed ~rows ~cols
  | Preset difficulty -> Generator.construct_preset ~seed ~difficulty

let build_ok source seed =
  match build source seed with
  | Ok c -> c
  | Error e -> assert_failure (say seed (Generator.string_of_error e))

let construct_ok ~seed ~rows ~cols = build_ok (Size (rows, cols)) seed

(* Each source's 200 constructions are built once and shared by the tests. *)
let memo = Hashtbl.create 8

let constructions source =
  match Hashtbl.find_opt memo source with
  | Some l -> l
  | None ->
      let l = List.map (fun seed -> (seed, build_ok source seed)) seeds in
      Hashtbl.add memo source l;
      l

let for_each_seed source check =
  List.iter (fun (seed, c) -> check seed c) (constructions source)

(* [trace c pieces] traces [pieces] on a grid the size of [c], as
   generator.mli defines "tracing". *)
let trace (c : Generator.construction) pieces =
  Tracer.trace_grid ~rows:c.rows ~cols:c.cols ~cell_at:(fun p ->
      List.assoc_opt p pieces)

let kind = function
  | Mirror _ -> "mirror"
  | Splitter _ -> "splitter"
  | Filter _ -> "filter"
  | One_sided_mirror _ -> "one-sided mirror"
  | Source _ | Wall | Target _ -> "not a player piece"

(* ---------- Properties that hold for every seed ---------- *)

let right_size source _ =
  let rows, cols = dims source in
  for_each_seed source (fun seed (c : Generator.construction) ->
      assert_equal ~msg:(say seed "rows") ~printer:string_of_int rows c.rows;
      assert_equal ~msg:(say seed "cols") ~printer:string_of_int cols c.cols)

let cells_on_grid_and_distinct source _ =
  let rows, cols = dims source in
  for_each_seed source (fun seed (c : Generator.construction) ->
      let cells = List.map fst c.fixed @ List.map fst c.solution in
      List.iter
        (fun p ->
          assert_bool
            (say seed (where p ^ " is off the grid"))
            (0 <= p.row && p.row < rows && 0 <= p.col && p.col < cols))
        cells;
      assert_equal
        ~msg:(say seed "a cell is used twice")
        (List.length cells)
        (List.length (List.sort_uniq compare cells)))

let fixed_pieces_are_right source _ =
  for_each_seed source (fun seed (c : Generator.construction) ->
      let sources =
        List.filter_map
          (function _, Source (d, col) -> Some (d, col) | _ -> None)
          c.fixed
      in
      (match sources with
      | [ (d, col) ] ->
          assert_bool
            (say seed "the source does not point N, E, S or W")
            (List.mem d [ N; E; S; W ]);
          assert_bool (say seed "the source is black") (col <> Test_util.black)
      | _ ->
          assert_failure
            (say seed (Printf.sprintf "%d sources" (List.length sources))));
      assert_bool (say seed "no targets")
        (List.exists (function _, Target _ -> true | _ -> false) c.fixed);
      List.iter
        (fun (p, piece) ->
          match piece with
          | Source _ | Target _ | Wall -> ()
          | Mirror _ | Splitter _ | Filter _ | One_sided_mirror _ ->
              assert_failure
                (say seed ("a player piece is fixed at " ^ where p)))
        c.fixed)

(* [construct] gives 2 or 3 pieces of either kind; a preset gives exactly its
   count, and only mirrors when it has no splitters. *)
let solution_pieces_are_right source _ =
  let count_ok, count_rule, splitters_ok =
    match source with
    | Size _ -> ((fun n -> n = 2 || n = 3), "2 or 3", true)
    | Preset d ->
        let p = Generator.preset d in
        ((fun n -> n = p.pieces), string_of_int p.pieces, p.splitters)
  in
  for_each_seed source (fun seed (c : Generator.construction) ->
      let n = List.length c.solution in
      assert_bool
        (say seed (Printf.sprintf "%d pieces, not %s" n count_rule))
        (count_ok n);
      List.iter
        (fun (p, piece) ->
          match piece with
          | Mirror (Slash | Backslash) -> ()
          | Splitter (Slash | Backslash) when splitters_ok -> ()
          | Splitter _ ->
              assert_failure
                (say seed ("a splitter in a mirrors-only level at " ^ where p))
          | _ ->
              assert_failure
                (say seed ("not a diagonal mirror or splitter at " ^ where p)))
        c.solution)

(* Decoys: the level has exactly [rows * cols / 10 + p.decoys] walls, and at
   least [p.decoys] of them sit where no beam of the solution goes. For
   [construct], which adds no decoys, there is nothing to check. *)
let has_decoys source _ =
  match source with
  | Size _ -> ()
  | Preset d ->
      let p = Generator.preset d in
      for_each_seed source (fun seed (c : Generator.construction) ->
          let hit =
            List.map
              (fun (s : Tracer.segment) -> s.at)
              (trace c (c.fixed @ c.solution)).segments
          in
          let walls = List.filter (fun (_, piece) -> piece = Wall) c.fixed in
          assert_equal
            ~msg:(say seed "number of walls")
            ~printer:string_of_int
            ((p.rows * p.cols / 10) + p.decoys)
            (List.length walls);
          let unlit_walls =
            List.filter
              (fun (cell, piece) -> piece = Wall && not (List.mem cell hit))
              c.fixed
          in
          assert_bool
            (say seed
               (Printf.sprintf "%d walls off the beams, fewer than %d"
                  (List.length unlit_walls) p.decoys))
            (List.length unlit_walls >= p.decoys))

(* The main promise of backwards construction. *)
let solution_lights_every_target source _ =
  for_each_seed source (fun seed (c : Generator.construction) ->
      assert_bool
        (say seed "the solution does not light every target")
        (trace c (c.fixed @ c.solution)).all_lit)

let every_piece_is_hit source _ =
  for_each_seed source (fun seed (c : Generator.construction) ->
      let hit =
        List.map
          (fun (s : Tracer.segment) -> s.at)
          (trace c (c.fixed @ c.solution)).segments
      in
      List.iter
        (fun (p, _) ->
          assert_bool
            (say seed ("no beam reaches the piece at " ^ where p))
            (List.mem p hit))
        c.solution)

let not_solved_before_placing source _ =
  for_each_seed source (fun seed (c : Generator.construction) ->
      assert_bool
        (say seed "the level is already solved with no pieces placed")
        (not (trace c c.fixed).all_lit))

(* ---------- The text follows docs/LEVEL-FORMAT.md ---------- *)

let starts_with prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let after prefix s =
  String.trim
    (String.sub s (String.length prefix)
       (String.length s - String.length prefix))

let is_legend_line s = String.length s >= 4 && String.sub s 1 3 = " = "

let text_matches source _ =
  let rows, cols = dims source in
  for_each_seed source (fun seed (c : Generator.construction) ->
      let lines =
        List.filter
          (fun l -> String.trim l <> "")
          (String.split_on_char '\n' c.text)
      in
      let names = List.filter (starts_with "name:") lines in
      let pieces = List.filter (starts_with "pieces:") lines in
      let legend = List.filter is_legend_line lines in
      let grid =
        List.filter
          (fun l ->
            not
              (starts_with "name:" l || starts_with "pieces:" l
             || is_legend_line l))
          lines
      in
      assert_equal ~msg:(say seed "name: lines") 1 (List.length names);
      (match pieces with
      | [ line ] ->
          assert_equal
            ~msg:(say seed "the pieces: line")
            ~printer:(String.concat " ")
            (List.map (fun (_, p) -> kind p) c.solution)
            (List.filter (( <> ) "")
               (String.split_on_char ' ' (after "pieces:" line)))
      | _ -> assert_failure (say seed "not exactly one pieces: line"));
      assert_equal ~msg:(say seed "grid rows") ~printer:string_of_int rows
        (List.length grid);
      (* Each letter has exactly one legend line, and it is [expected]. *)
      let check_legend letter expected =
        match List.filter (fun l -> l.[0] = letter) legend with
        | [ l ] ->
            assert_equal ~msg:(say seed "legend line") ~printer:Fun.id expected
              l
        | ls ->
            assert_failure
              (say seed
                 (Printf.sprintf "%d legend lines for %c" (List.length ls)
                    letter))
      in
      List.iteri
        (fun row line ->
          assert_equal ~msg:(say seed "grid width") ~printer:string_of_int cols
            (String.length line);
          String.iteri
            (fun col ch ->
              let p = { row; col } in
              let wrong what = say seed (what ^ " at " ^ where p) in
              match List.assoc_opt p c.fixed with
              | None -> assert_equal ~msg:(wrong "not '.'") '.' ch
              | Some Wall -> assert_equal ~msg:(wrong "not '#'") '#' ch
              | Some (Source (d, col)) ->
                  assert_bool
                    (wrong "source not a capital")
                    ('A' <= ch && ch <= 'Z');
                  check_legend ch
                    (Printf.sprintf "%c = source %s %s" ch (string_of_dir d)
                       (string_of_color col))
              | Some (Target col) ->
                  assert_bool
                    (wrong "target not lowercase")
                    ('a' <= ch && ch <= 'z');
                  check_legend ch
                    (Printf.sprintf "%c = target %s" ch (string_of_color col))
              | Some (Mirror _ | Splitter _ | Filter _ | One_sided_mirror _) ->
                  assert_failure (wrong "player piece in the level"))
            line)
        grid)

(* ---------- Seeds ---------- *)

let same_seed_same_level _ =
  List.iter
    (fun (seed, first) ->
      assert_equal
        ~msg:(say seed "a second run gave a different level")
        first
        (construct_ok ~seed ~rows:6 ~cols:6))
    (constructions (Size (6, 6)))

(* A weak check that the seed is actually used: seeds 1 to 200 do not all give
   the same level. *)
let seeds_are_used _ =
  match constructions (Size (6, 6)) with
  | [] -> assert_failure "no constructions"
  | (_, (first : Generator.construction)) :: rest ->
      assert_bool "all 200 seeds gave the same level"
        (List.exists
           (fun (_, (c : Generator.construction)) -> c.fixed <> first.fixed)
           rest)

(* ---------- Size limits ---------- *)

let rejects_size rows cols _ =
  match Generator.construct ~seed:1 ~rows ~cols with
  | Error (Generator.Invalid_size (r, c)) ->
      assert_equal ~msg:"reported size" (rows, cols) (r, c)
  | Error _ -> assert_failure "a different error instead of Invalid_size"
  | Ok _ -> assert_failure (Printf.sprintf "accepted a %dx%d board" rows cols)

let accepts_size ~seeds rows cols _ =
  List.iter (fun seed -> ignore (construct_ok ~seed ~rows ~cols)) seeds

let lo = Generator.min_size
let hi = Generator.max_size
let first n = List.init n (fun i -> i + 1)

let size_tests =
  [
    "rejects rows below min" >:: rejects_size (lo - 1) 6;
    "rejects cols below min" >:: rejects_size 6 (lo - 1);
    "rejects rows above max" >:: rejects_size (hi + 1) 6;
    "rejects cols above max" >:: rejects_size 6 (hi + 1);
    "rejects zero" >:: rejects_size 0 0;
    "rejects negative" >:: rejects_size (-3) 6;
    "accepts the smallest size" >:: accepts_size ~seeds:(first 20) lo lo;
    "accepts the largest size" >:: accepts_size ~seeds:(first 5) hi hi;
    "accepts a non-square board" >:: accepts_size ~seeds:(first 20) 5 9;
  ]

(* ---------- Error messages ---------- *)

(* [contains s sub] is whether [sub] occurs in [s]. *)
let contains s sub =
  let n = String.length s and k = String.length sub in
  let rec go i = i + k <= n && (String.sub s i k = sub || go (i + 1)) in
  go 0

(* Every rule here is stated in generator.mli's comment on [string_of_error]. *)
let is_sentence what msg =
  assert_bool (what ^ ": empty message") (msg <> "");
  assert_bool
    (what ^ ": does not start with a capital: " ^ msg)
    ('A' <= msg.[0] && msg.[0] <= 'Z');
  assert_bool
    (what ^ ": does not end with a full stop: " ^ msg)
    (msg.[String.length msg - 1] = '.')

let mentions what msg parts =
  List.iter
    (fun part ->
      assert_bool
        (Printf.sprintf "%s: %S does not mention %s" what msg part)
        (contains msg part))
    parts

let invalid_size_message _ =
  List.iter
    (fun (rows, cols) ->
      let msg = Generator.string_of_error (Invalid_size (rows, cols)) in
      let what = Printf.sprintf "Invalid_size (%d, %d)" rows cols in
      is_sentence what msg;
      mentions what msg
        (List.map string_of_int
           [ rows; cols; Generator.min_size; Generator.max_size ]))
    [ (3, 6); (6, 21); (0, 0); (-3, 6); (25, 37) ]

(* The message is the one [construct] actually returns for a bad size, not
   just the one built by hand above. *)
let invalid_size_message_from_construct _ =
  match Generator.construct ~seed:1 ~rows:3 ~cols:99 with
  | Error e ->
      let msg = Generator.string_of_error e in
      is_sentence "construct 3x99" msg;
      mentions "construct 3x99" msg [ "3"; "99" ]
  | Ok _ -> assert_failure "accepted a 3x99 board"

let gave_up_message _ =
  List.iter
    (fun n ->
      let msg = Generator.string_of_error (Gave_up n) in
      let what = Printf.sprintf "Gave_up %d" n in
      is_sentence what msg;
      mentions what msg [ string_of_int n ])
    [ Generator.max_attempts; 1; 7 ]

let unreadable_text_message _ =
  List.iter
    (fun le ->
      let msg = Generator.string_of_error (Unreadable_text le) in
      let inner = Level.string_of_error le in
      is_sentence "Unreadable_text" msg;
      assert_bool
        (Printf.sprintf "%S does not contain the level's message %S" msg inner)
        (contains msg inner))
    [ Level.Missing_name; Level.No_source; Level.Ragged_grid 4 ]

let messages_differ _ =
  let msgs =
    List.map Generator.string_of_error
      [ Invalid_size (3, 6); Gave_up 3; Unreadable_text Level.No_target ]
  in
  assert_equal ~msg:"two errors give the same message" ~printer:string_of_int 3
    (List.length (List.sort_uniq compare msgs))

let error_tests =
  [
    "Invalid_size message" >:: invalid_size_message;
    "Invalid_size message from construct"
    >:: invalid_size_message_from_construct;
    "Gave_up message" >:: gave_up_message;
    "Unreadable_text message" >:: unreadable_text_message;
    "different errors, different messages" >:: messages_differ;
  ]

(* ---------- Difficulty presets ---------- *)

(* The numbers Sohan chose for MS3 (SOH-1), written out here from that choice,
   not read back from the code. *)
let preset_numbers _ =
  let check d (rows, cols, pieces, splitters, decoys) =
    let p = Generator.preset d in
    let name = Generator.string_of_difficulty d in
    assert_equal ~msg:(name ^ " rows") ~printer:string_of_int rows p.rows;
    assert_equal ~msg:(name ^ " cols") ~printer:string_of_int cols p.cols;
    assert_equal ~msg:(name ^ " pieces") ~printer:string_of_int pieces p.pieces;
    assert_equal ~msg:(name ^ " splitters") ~printer:string_of_bool splitters
      p.splitters;
    assert_equal ~msg:(name ^ " decoys") ~printer:string_of_int decoys p.decoys
  in
  check Generator.Easy (6, 6, 2, false, 2);
  check Generator.Medium (7, 7, 3, true, 4);
  check Generator.Hard (8, 8, 4, true, 6)

let presets_within_limits _ =
  List.iter
    (fun d ->
      let p = Generator.preset d in
      let ok n = lo <= n && n <= hi in
      assert_bool
        (Generator.string_of_difficulty d ^ " is outside the size limits")
        (ok p.rows && ok p.cols))
    Generator.all_difficulties

let difficulty_names _ =
  let printer = function
    | None -> "None"
    | Some d -> "Some " ^ Generator.string_of_difficulty d
  in
  let check s expected =
    assert_equal ~msg:(Printf.sprintf "%S" s) ~printer expected
      (Generator.difficulty_of_string s)
  in
  assert_equal ~msg:"all_difficulties"
    [ Generator.Easy; Generator.Medium; Generator.Hard ]
    Generator.all_difficulties;
  assert_equal ~printer:Fun.id "Easy"
    (Generator.string_of_difficulty Generator.Easy);
  assert_equal ~printer:Fun.id "Medium"
    (Generator.string_of_difficulty Generator.Medium);
  assert_equal ~printer:Fun.id "Hard"
    (Generator.string_of_difficulty Generator.Hard);
  check "Easy" (Some Generator.Easy);
  check "medium" (Some Generator.Medium);
  check "HARD" (Some Generator.Hard);
  check "  hard " (Some Generator.Hard);
  check "" None;
  check "expert" None;
  check "har" None

let preset_same_seed_same_level _ =
  List.iter
    (fun d ->
      List.iter
        (fun (seed, first) ->
          assert_equal
            ~msg:(say seed "a second run gave a different level")
            first (build_ok (Preset d) seed))
        (constructions (Preset d)))
    Generator.all_difficulties

let preset_seeds_are_used _ =
  List.iter
    (fun d ->
      match constructions (Preset d) with
      | [] -> assert_failure "no constructions"
      | (_, (first : Generator.construction)) :: rest ->
          assert_bool
            (Generator.string_of_difficulty d
            ^ ": all 200 seeds gave the same level")
            (List.exists
               (fun (_, (c : Generator.construction)) -> c.fixed <> first.fixed)
               rest))
    Generator.all_difficulties

(* A player can type any seed into the browser, not only 1 to 200. *)
(* ---------- generate, through the real Level and Board ---------- *)

let generate_ok ~seed ~difficulty =
  match Generator.generate ~seed ~difficulty with
  | Ok l -> l
  | Error e -> assert_failure (say seed (Generator.string_of_error e))

(* Zero, negative and extreme seeds go through both [construct_preset] and
   [generate], and the level is still named by its seed. *)
let preset_unusual_seeds _ =
  List.iter
    (fun d ->
      let word = String.lowercase_ascii (Generator.string_of_difficulty d) in
      List.iter
        (fun seed ->
          ignore (build_ok (Preset d) seed);
          assert_equal ~msg:(say seed "name") ~printer:Fun.id
            (Printf.sprintf "generated-%s-%d" word seed)
            (Level.name (generate_ok ~seed ~difficulty:d)))
        [ 0; -1; -987654; 1_000_000_007; max_int; min_int ])
    Generator.all_difficulties

(* How the player holds a piece before placing it: the same kind, Horizontal
   (level.mli). *)
let in_hand = function
  | Mirror _ -> Mirror Horizontal
  | Splitter _ -> Splitter Horizontal
  | p -> p

let for_each_generated d check =
  List.iter
    (fun (seed, c) -> check seed c (generate_ok ~seed ~difficulty:d))
    (constructions (Preset d))

let generate_gives_the_pieces d _ =
  for_each_generated d (fun seed (c : Generator.construction) l ->
      assert_equal ~msg:(say seed "pieces given")
        ~printer:(fun ps -> String.concat ", " (List.map string_of_piece ps))
        (List.map (fun (_, p) -> in_hand p) c.solution)
        (Level.pieces l))

let generate_board_matches d _ =
  for_each_generated d (fun seed (c : Generator.construction) l ->
      let b = Level.board l in
      assert_equal ~msg:(say seed "rows") ~printer:string_of_int c.rows
        (Board.rows b);
      assert_equal ~msg:(say seed "cols") ~printer:string_of_int c.cols
        (Board.cols b);
      for row = 0 to c.rows - 1 do
        for col = 0 to c.cols - 1 do
          let p = { row; col } in
          let expected =
            match List.assoc_opt p c.fixed with
            | None -> Ok Board.Empty
            | Some piece -> Ok (Board.Fixed piece)
          in
          assert_bool
            (say seed ("the cell at " ^ where p ^ " differs"))
            (Board.get b p = expected)
        done
      done)

(* The promise in generator.mli, checked on the real board with the real
   tracer: putting the solution back, one Board.place at a time, lights every
   target, and the board is not solved before that. *)
let generate_is_solvable d _ =
  for_each_generated d (fun seed (c : Generator.construction) l ->
      let start = Level.board l in
      let solved =
        List.fold_left
          (fun b (p, piece) ->
            match Board.place b p piece with
            | Ok b -> b
            | Error e -> assert_failure (say seed (Board.string_of_error e)))
          start c.solution
      in
      assert_bool
        (say seed "solved before any piece is placed")
        (not (Tracer.trace start).all_lit);
      assert_bool
        (say seed "the solution leaves a target dark")
        (Tracer.trace solved).all_lit)

let generate_name d _ =
  let word = String.lowercase_ascii (Generator.string_of_difficulty d) in
  for_each_generated d (fun seed _ l ->
      assert_equal ~msg:(say seed "name") ~printer:Fun.id
        (Printf.sprintf "generated-%s-%d" word seed)
        (Level.name l))

(* ---------- The suite ---------- *)

(* The seed properties run on 6x6 and 8x8 for [construct], the sizes in
   Victor's timing experiment (VIC-6), and on every difficulty preset. *)
let property_tests source =
  let name s = Printf.sprintf "%s, seeds 1-200: %s" (label source) s in
  [
    name "right size" >:: right_size source;
    name "cells on the grid and distinct" >:: cells_on_grid_and_distinct source;
    name "one source, targets, walls" >:: fixed_pieces_are_right source;
    name "the right number and kinds of pieces"
    >:: solution_pieces_are_right source;
    name "solution lights every target" >:: solution_lights_every_target source;
    name "every piece is hit by a beam" >:: every_piece_is_hit source;
    name "not solved before placing" >:: not_solved_before_placing source;
    name "text matches the level" >:: text_matches source;
  ]

let preset_property_tests d =
  let name s =
    Printf.sprintf "%s, seeds 1-200: %s" (Generator.string_of_difficulty d) s
  in
  property_tests (Preset d)
  @ [
      name "decoy walls off the beams" >:: has_decoys (Preset d);
      name "generate gives the solution's pieces, Horizontal"
      >:: generate_gives_the_pieces d;
      name "generate's board holds exactly the fixed pieces"
      >:: generate_board_matches d;
      name "generate: placing the solution on the board wins"
      >:: generate_is_solvable d;
      name "generate names the level by difficulty and seed" >:: generate_name d;
    ]

let preset_tests =
  [
    "preset numbers are the agreed ones" >:: preset_numbers;
    "presets are within the size limits" >:: presets_within_limits;
    "difficulty names" >:: difficulty_names;
    "presets: same seed gives the same level" >:: preset_same_seed_same_level;
    "presets: different seeds are used" >:: preset_seeds_are_used;
    "presets and generate: zero, negative and huge seeds work"
    >:: preset_unusual_seeds;
  ]
  @ List.concat_map preset_property_tests Generator.all_difficulties

let suite =
  "generator"
  >::: property_tests (Size (6, 6))
       @ property_tests (Size (8, 8))
       @ [
           "same seed gives the same level" >:: same_seed_same_level;
           "different seeds are used" >:: seeds_are_used;
         ]
       @ size_tests @ error_tests @ preset_tests

let () = run_test_tt_main suite
