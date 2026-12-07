(** Tests for {!Lumen.Solver} (VIC-3).

    The search is deliberately free of the board and the tracer, so every
    expected answer here follows from the rules of the search itself rather than
    from a drawing of a level. Each case says how it was worked out. The one
    exception is the board-cycle case (VIC-2), which uses {!Lumen.Board.rotate}
    on purpose: {!Lumen.Solver.rotations} promises the forms come in the order
    the board turns through them, and nothing else checks that the two cycles
    agree.

    The second half (VIC-4) tests {!Lumen.Solver.solve} on real levels. A
    solution is never compared with a stored answer: it is applied to the board
    and traced, and the test checks that every target is lit (D13).

    The fallback group (VIC-1b) is about {!Lumen.Solver.solve} searching twice.
    It runs the pruned pass by hand, with the same hook [solve] passes, and
    compares it with the every-cell pass — including on a level whose every
    solution parks its piece where no beam reaches, which the pruned pass cannot
    find and [solve] must.

    The bundled tutorials are walked end to end in the last group. The group
    before it (VIC-2a) tests {!Lumen.Solver.hint},
    {!Lumen.Solver.count_solutions} and {!Lumen.Solver.is_dead_end}. Every count
    is worked out from the beam rules on a drawing written above the level it
    belongs to, and every budget is worked out as a number of traces — complete
    placements handed to the tracer — which is why a test can say which answer a
    particular budget gives. *)

open OUnit2
open Lumen
open Lumen.Types

let p row col = { row; col }

(** [printer_placements ps] shows a solution compactly, so a failing test says
    what came back rather than only that something did. *)
let printer_placements (ps : Solver.placement list option) : string =
  match ps with
  | None -> "None"
  | Some ps ->
      ps
      |> List.map (fun (q : Solver.placement) ->
          Printf.sprintf "%s@(%d,%d)" (string_of_piece q.piece) q.at.row
            q.at.col)
      |> String.concat " " |> Printf.sprintf "Some [%s]"

let red = { r = true; g = false; b = false }
let white = { r = true; g = true; b = true }

(* ----- rotations ----------------------------------------------------- *)

(* [printer_pieces ps] names a list of pieces, so a failing rotations test says
   which forms came back. *)
let printer_pieces (ps : piece list) : string =
  String.concat " " (List.map string_of_piece ps)

(* The rule for a one-sided mirror (Board.rotate's doc; D38, still PROPOSED):
   one rotation turns the shiny face 45 degrees clockwise, so the face walks
   N -> NE -> E -> SE -> S -> SW -> W -> NW and the eighth turn is back to N.
   Reading that circle forward from N gives the eight facings below. Worked out
   from the rule by hand, not from the implementation (D13). *)
let facings_from_n = [ N; NE; E; SE; S; SW; W; NW ]

let rotation_tests =
  [
    ( "a mirror has four forms, its own first" >:: fun _ ->
      (* Board.rotate cycles Horizontal -> Backslash -> Vertical -> Slash, so a
         mirror already on Vertical is tried as V, S, H, B. *)
      assert_equal
        ~printer:(fun ps -> String.concat " " (List.map string_of_piece ps))
        [ Mirror Vertical; Mirror Slash; Mirror Horizontal; Mirror Backslash ]
        (Solver.rotations (Mirror Vertical)) );
    ( "a splitter rotates the way a mirror does" >:: fun _ ->
      assert_equal 4 (List.length (Solver.rotations (Splitter Horizontal)));
      assert_equal (Splitter Horizontal)
        (List.hd (Solver.rotations (Splitter Horizontal))) );
    ( "pieces the player cannot rotate have exactly one form" >:: fun _ ->
      assert_equal [ Wall ] (Solver.rotations Wall);
      assert_equal [ Target white ] (Solver.rotations (Target white));
      assert_equal [ Source (N, white) ] (Solver.rotations (Source (N, white)))
    );
    ( "a one-sided mirror has eight forms, in clockwise order from its own"
    >:: fun _ ->
      (* The face turns 45 degrees clockwise per rotation:
         N -> NE -> E -> SE -> S -> SW -> W -> NW -> N.  Begun at E and read
         forward round that circle, the eight facings are
         E, SE, S, SW, W, NW, N, NE. *)
      assert_equal ~printer:printer_pieces
        [
          One_sided_mirror E;
          One_sided_mirror SE;
          One_sided_mirror S;
          One_sided_mirror SW;
          One_sided_mirror W;
          One_sided_mirror NW;
          One_sided_mirror N;
          One_sided_mirror NE;
        ]
        (Solver.rotations (One_sided_mirror E));
      (* And begun at N, the circle read forward from the top. *)
      assert_equal ~printer:printer_pieces
        [
          One_sided_mirror N;
          One_sided_mirror NE;
          One_sided_mirror E;
          One_sided_mirror SE;
          One_sided_mirror S;
          One_sided_mirror SW;
          One_sided_mirror W;
          One_sided_mirror NW;
        ]
        (Solver.rotations (One_sided_mirror N)) );
    ( "a one-sided mirror's eight forms begin with the piece itself, whatever \
       it faces"
    >:: fun _ ->
      List.iter
        (fun d ->
          let forms = Solver.rotations (One_sided_mirror d) in
          assert_equal ~printer:string_of_int 8 (List.length forms);
          assert_equal ~printer:string_of_piece (One_sided_mirror d)
            (List.hd forms))
        facings_from_n );
    ( "a filter has exactly one form: itself" >:: fun _ ->
      (* Board.rotate answers Cannot_rotate for a filter, so there is nothing
         to turn and the only form is the piece as given. *)
      assert_equal ~printer:printer_pieces [ Filter red ]
        (Solver.rotations (Filter red));
      assert_equal ~printer:printer_pieces [ Filter white ]
        (Solver.rotations (Filter white)) );
  ]

(* ----- the solver's cycle is the board's ----------------------------- *)

(* [piece_at b at] is the player piece on [b] at [at]. *)
let piece_at (b : Board.t) (at : pos) : piece =
  match
    Test_util.assert_ok ~msg:"the cell should be readable" (Board.get b at)
  with
  | Board.Placed pc -> pc
  | Board.Empty | Board.Fixed _ ->
      assert_failure "expected a piece the player placed"

(* The one test that pins Solver.rotations to Board.rotate: everything else
   here checks the solver against the stated rule, and this checks that the
   board walks that same rule. If either cycle were reordered this fails. *)
let board_cycle_tests =
  [
    ( "pressing rotate eight times walks exactly rotations' eight forms"
    >:: fun _ ->
      let at = p 0 0 in
      let b0 = Test_util.assert_ok ~msg:"a one-cell board" (Board.empty 1 1) in
      let b1 =
        Test_util.assert_ok ~msg:"a one-sided mirror facing N should place"
          (Board.place b0 at (One_sided_mirror N))
      in
      (* Read the piece back, then rotate, eight times over. *)
      let rec walk b n acc =
        if n = 0 then (List.rev acc, b)
        else
          let pc = piece_at b at in
          let b' =
            Test_util.assert_ok ~msg:"rotating a one-sided mirror is allowed"
              (Board.rotate b at)
          in
          walk b' (n - 1) (pc :: acc)
      in
      let seen, after = walk b1 8 [] in
      let expected = List.map (fun d -> One_sided_mirror d) facings_from_n in
      assert_equal ~printer:printer_pieces expected seen;
      assert_equal ~printer:printer_pieces expected
        (Solver.rotations (One_sided_mirror N));
      assert_equal ~printer:printer_pieces seen
        (Solver.rotations (One_sided_mirror N));
      (* The eighth rotation brought the face back to where it started. *)
      assert_equal ~printer:string_of_piece (One_sided_mirror N)
        (piece_at after at) );
  ]

(* ----- search -------------------------------------------------------- *)

let solve_for ~slots ~pieces ~solved = Solver.search ~slots ~pieces ~solved ()

let search_tests =
  [
    ( "no pieces to place is complete before it starts" >:: fun _ ->
      assert_equal ~printer:printer_placements (Some [])
        (solve_for ~slots:[ p 0 0 ] ~pieces:[] ~solved:(fun ps -> ps = [])) );
    ( "no pieces and a goal nothing satisfies is None" >:: fun _ ->
      assert_equal ~printer:printer_placements None
        (solve_for ~slots:[ p 0 0 ] ~pieces:[] ~solved:(fun _ -> false)) );
    ( "one piece finds the one cell the goal accepts" >:: fun _ ->
      (* Three cells, only (1,2) accepted, and it is last in the list, so the
         search has to reject the first two. *)
      let goal = p 1 2 in
      match
        solve_for
          ~slots:[ p 0 0; p 0 1; goal ]
          ~pieces:[ Mirror Horizontal ]
          ~solved:(function [ q ] -> q.Solver.at = goal | _ -> false)
      with
      | Some [ q ] -> assert_equal goal q.Solver.at
      | other ->
          assert_failure
            ("expected a placement at (1,2), got " ^ printer_placements other)
    );
    ( "the goal can demand an orientation the piece did not start in"
    >:: fun _ ->
      (* Given a Horizontal mirror but only Slash accepted, so it must rotate. *)
      assert_equal ~printer:printer_placements
        (Some [ { Solver.piece = Mirror Slash; at = p 0 0 } ])
        (solve_for
           ~slots:[ p 0 0 ]
           ~pieces:[ Mirror Horizontal ]
           ~solved:(function
             | [ q ] -> q.Solver.piece = Mirror Slash | _ -> false)) );
    ( "two pieces never share a cell" >:: fun _ ->
      match
        solve_for
          ~slots:[ p 0 0; p 0 1 ]
          ~pieces:[ Mirror Horizontal; Splitter Horizontal ]
          ~solved:(fun _ -> true)
      with
      | Some [ a; b ] ->
          assert_bool "distinct cells" (a.Solver.at <> b.Solver.at)
      | other ->
          assert_failure
            ("expected two placements, got " ^ printer_placements other) );
    ( "placements come back in the order the pieces were given" >:: fun _ ->
      match
        solve_for
          ~slots:[ p 0 0; p 0 1 ]
          ~pieces:[ Wall; Target red ]
          ~solved:(fun _ -> true)
      with
      | Some [ a; b ] ->
          assert_equal ~printer:string_of_piece Wall a.Solver.piece;
          assert_equal ~printer:string_of_piece (Target red) b.Solver.piece
      | other ->
          assert_failure
            ("expected two placements, got " ^ printer_placements other) );
    ( "more pieces than cells is None, not a crash" >:: fun _ ->
      assert_equal ~printer:printer_placements None
        (solve_for
           ~slots:[ p 0 0 ]
           ~pieces:[ Wall; Wall ]
           ~solved:(fun _ -> true)) );
    ( "a goal nothing satisfies is None after an exhaustive search" >:: fun _ ->
      assert_equal ~printer:printer_placements None
        (solve_for
           ~slots:[ p 0 0; p 0 1; p 1 0; p 1 1 ]
           ~pieces:[ Mirror Horizontal; Mirror Horizontal ]
           ~solved:(fun _ -> false)) );
    ( "the search is deterministic" >:: fun _ ->
      let run () =
        solve_for
          ~slots:[ p 0 0; p 0 1; p 1 0 ]
          ~pieces:[ Mirror Horizontal ]
          ~solved:(function [ q ] -> q.Solver.at <> p 0 0 | _ -> false)
      in
      assert_equal ~printer:printer_placements (run ()) (run ()) );
    ( "a repeated cell is refused rather than quietly used twice" >:: fun _ ->
      assert_raises
        (Invalid_argument "Solver.search: slots holds the same position twice")
        (fun () ->
          solve_for
            ~slots:[ p 0 0; p 0 0 ]
            ~pieces:[ Wall ]
            ~solved:(fun _ -> true)) );
  ]

(* ----- pruning ------------------------------------------------------- *)

let pruning_tests =
  [
    ( "the pruning hook narrows which cells are tried" >:: fun _ ->
      (* The goal accepts anything, so without the hook the answer would be
         (0,0), the first cell. Allowing only (0,1) proves the hook is used. *)
      assert_equal ~printer:printer_placements
        (Some [ { Solver.piece = Wall; at = p 0 1 } ])
        (Solver.search
           ~candidates:(fun _ _ -> [ p 0 1 ])
           ~slots:[ p 0 0; p 0 1 ]
           ~pieces:[ Wall ]
           ~solved:(fun _ -> true)
           ()) );
    ( "pruning away every cell gives None" >:: fun _ ->
      assert_equal ~printer:printer_placements None
        (Solver.search
           ~candidates:(fun _ _ -> [])
           ~slots:[ p 0 0; p 0 1 ]
           ~pieces:[ Wall ]
           ~solved:(fun _ -> true)
           ()) );
    ( "a cell the hook invents is ignored, not placed on" >:: fun _ ->
      assert_equal ~printer:printer_placements
        (Some [ { Solver.piece = Wall; at = p 0 0 } ])
        (Solver.search
           ~candidates:(fun _ free -> p 9 9 :: free)
           ~slots:[ p 0 0 ]
           ~pieces:[ Wall ]
           ~solved:(fun _ -> true)
           ()) );
    ( "the hook sees the placements made so far" >:: fun _ ->
      (* Two pieces, so the hook is asked twice: with nothing down, then with
         one piece down. *)
      let seen = ref [] in
      let watcher placed free =
        seen := List.length placed :: !seen;
        free
      in
      ignore
        (Solver.search ~candidates:watcher
           ~slots:[ p 0 0; p 0 1 ]
           ~pieces:[ Wall; Wall ]
           ~solved:(fun _ -> true)
           ());
      assert_equal
        ~printer:(fun l -> String.concat "," (List.map string_of_int l))
        [ 0; 1 ] (List.rev !seen) );
  ]

(* ----- solve, on real levels (VIC-4) --------------------------------- *)

(* The tutorial is levels/tutorial01.lvl, drawn in test_level.ml: a white source
   at (1,0) facing east, white targets at (4,3) and (5,5), three walls, and a
   splitter and a mirror to place. [dune test] runs in _build/default/test and
   the levels folder is copied next to it. *)
let tutorial_path = "../levels/tutorial01.lvl"

let tutorial () =
  Test_util.assert_ok ~msg:"tutorial01.lvl should load"
    (Level.load tutorial_path)

let level text =
  Test_util.assert_ok ~msg:"the level text should parse" (Level.of_string text)

(* One row, three cells: a red source facing east, an empty cell, a blue
   target. Whatever the one mirror does on the middle cell, the target gets red
   light or none, never blue, so there is no solution.

       A.b      A = source E red, b = target blue, pieces: mirror *)
let red_to_blue =
  "name: Red to blue\npieces: mirror\nA.b\nA = source E red\nb = target blue"

(* The same row with a red target and nothing to place: the beam already
   lights it, so placing nothing is the solution. *)
let already_lit =
  "name: Already lit\npieces:\nA.a\nA = source E red\na = target red"

(* The blue target again, but with nothing to place: no solution. *)
let nothing_to_place =
  "name: Nothing to place\npieces:\nA.b\nA = source E red\nb = target blue"

(* [kind piece] forgets the orientation, so a solution's pieces can be compared
   with the level's, which are all Horizontal until placed. *)
let kind = function
  | Mirror _ -> "mirror"
  | Splitter _ -> "splitter"
  | Source _ -> "source"
  | Wall -> "wall"
  | Target _ -> "target"
  | Filter _ -> "filter"
  | One_sided_mirror _ -> "one-sided mirror"

let solve_tutorial () =
  let l = tutorial () in
  let b = Level.board l in
  match Solver.solve b (Level.pieces l) with
  | Some ps -> (l, b, ps)
  | None -> assert_failure "the tutorial should have a solution"

let solve_tests =
  [
    ( "the tutorial has a solution, and applying it lights every target"
    >:: fun _ ->
      let _, b, ps = solve_tutorial () in
      let b' =
        Test_util.assert_ok ~msg:"the solution should apply" (Solver.apply b ps)
      in
      assert_bool "not every target is lit" (Tracer.trace b').all_lit );
    ( "the tutorial's solution uses exactly the pieces the level gives"
    >:: fun _ ->
      let l, _, ps = solve_tutorial () in
      let kinds pieces = List.sort compare (List.map kind pieces) in
      assert_equal ~printer:(String.concat " ")
        (kinds (Level.pieces l))
        (kinds (List.map (fun (q : Solver.placement) -> q.piece) ps)) );
    ( "the tutorial's solution goes only on cells that were empty" >:: fun _ ->
      let _, b, ps = solve_tutorial () in
      let empty = Board.empty_cells b in
      List.iter
        (fun (q : Solver.placement) ->
          assert_bool
            (Printf.sprintf "(%d,%d) was not empty" q.at.row q.at.col)
            (List.mem q.at empty))
        ps );
    ( "a red source cannot light a blue target, whatever one mirror does"
    >:: fun _ ->
      let l = level red_to_blue in
      assert_equal ~printer:printer_placements None
        (Solver.solve (Level.board l) (Level.pieces l)) );
    ( "a level whose targets are already lit is solved by placing nothing"
    >:: fun _ ->
      let l = level already_lit in
      assert_equal ~printer:printer_placements (Some [])
        (Solver.solve (Level.board l) (Level.pieces l)) );
    ( "a dark target and nothing to place has no solution" >:: fun _ ->
      let l = level nothing_to_place in
      assert_equal ~printer:printer_placements None
        (Solver.solve (Level.board l) (Level.pieces l)) );
    ( "apply refuses a second placement on the same cell" >:: fun _ ->
      let b = Level.board (tutorial ()) in
      let twice =
        [
          { Solver.piece = Splitter Backslash; at = p 1 3 };
          { Solver.piece = Mirror Backslash; at = p 1 3 };
        ]
      in
      assert_equal ~printer:Board.string_of_error
        (Board.Occupied (p 1 3))
        (Test_util.assert_error (Solver.apply b twice)) );
    ( "apply leaves the board it was given unchanged" >:: fun _ ->
      let b = Level.board (tutorial ()) in
      ignore
        (Solver.apply b [ { Solver.piece = Mirror Backslash; at = p 1 5 } ]);
      assert_equal [] (Board.placed b) );
  ]

(* ----- pruning as solve's default, and the every-cell pass (VIC-1b) --- *)

(* The hook [Solver.solve] passes as [?candidates], written out again here so a
   test can run the pruned pass on its own and compare it with the every-cell
   pass. Same rule as the private one in lib/solver.ml and as the harness in
   docs/investigations/solver-timing/bench.ml: the cells some beam passes
   through once [placed] is on [b], and every remaining cell when the partial
   placement is one the board refuses. *)
let on_beam (b : Board.t) (placed : Solver.placement list)
    (remaining : pos list) : pos list =
  match Solver.apply b placed with
  | Error _ -> remaining
  | Ok b' ->
      let lit =
        List.map (fun (s : Tracer.segment) -> s.at) (Tracer.trace b').segments
      in
      List.filter (fun c -> List.mem c lit) remaining

(* [goal b] is the goal predicate [Solver.solve] uses, so a test can run either
   pass of the search by hand and judge its answers the same way. *)
let goal (b : Board.t) (ps : Solver.placement list) : bool =
  match Solver.apply b ps with
  | Ok b' -> (Tracer.trace b').all_lit
  | Error _ -> false

(* The board that justifies the every-cell pass. Two rows of three:

       col 012
     row 0 A.a      A = source E red, a = target red
     row 1 ...      pieces: mirror

   The red beam starts on the source's own cell going east and runs (0,0),
   (0,1), (0,2) — through the target, which a target does not stop — and off
   the board. The target is red and the beam is red, so it is lit before
   anything is placed. The mirror still has to go somewhere, and the only cell
   any beam touches, (0,1), ruins it in all four orientations: [-] lies along
   the beam's own line, so the beam meets it edge-on and stops there; [\]
   turns east into south; [|] turns it back west; [/] turns it north off the
   board. Every cell of row 1 is off every beam, so a mirror there changes
   nothing and the target stays lit.

   The solutions are therefore exactly the twelve row-1 placements, pruning
   offers none of them, and the pruned pass alone answers None on a board that
   has twelve. *)
let parks_off_beam =
  "name: Park it\npieces: mirror\nA.a\n...\nA = source E red\na = target red"

(* A board whose one solution is on the beam, for comparing the two passes:

       col 012
     row 0 A..      A = source E red, a = target red
     row 1 ..a      pieces: mirror

   The beam runs east along row 0. A [\] at (0,2) turns east into south (a
   backslash exchanges S with E), so the beam reaches the target at (1,2) and
   lights it. Nothing else does: at (0,1) the four forms stop the beam, send it
   down column 1, send it back west and send it north off the board; at (0,2)
   the other three do the same; and a mirror in row 1 never meets the beam,
   which then runs off the east edge. *)
let turn_south =
  "name: Turn south\npieces: mirror\nA..\n..a\nA = source E red\na = target red"

let fallback_tests =
  [
    ( "the pruned pass alone misses the solution that parks the piece"
    >:: fun _ ->
      (* The alarm for the every-cell pass. Pruning offers only (0,1), whose
         four forms all break the beam, so the pruned pass is None — while the
         level has twelve solutions. *)
      let l = level parks_off_beam in
      let b = Level.board l in
      assert_equal ~printer:printer_placements None
        (Solver.search ~candidates:(on_beam b) ~slots:(Board.empty_cells b)
           ~pieces:(Level.pieces l) ~solved:(goal b) ()) );
    ( "solve finds it anyway, parking the piece off every beam" >:: fun _ ->
      (* The every-cell pass walks Board.empty_cells in reading order — (0,1),
         (1,0), (1,1), (1,2) — and rotations puts a mirror's own orientation
         first, so (0,1) fails in all four forms and the first solution reached
         is a Horizontal mirror at (1,0). *)
      let l = level parks_off_beam in
      let b = Level.board l in
      assert_equal ~printer:printer_placements
        (Some [ { Solver.piece = Mirror Horizontal; at = p 1 0 } ])
        (Solver.solve b (Level.pieces l)) );
    ( "the parked piece really is on no beam, and the board is still lit"
    >:: fun _ ->
      (* Checked by applying and tracing rather than against a stored answer
         (D13): the cell the solver chose is absent from the segments of the
         board as it stands before anything is placed, and the solution lights
         every target. *)
      let l = level parks_off_beam in
      let b = Level.board l in
      match Solver.solve b (Level.pieces l) with
      | None -> assert_failure "the level has twelve solutions"
      | Some ps ->
          let beam =
            List.map
              (fun (s : Tracer.segment) -> s.at)
              (Tracer.trace b).segments
          in
          List.iter
            (fun (q : Solver.placement) ->
              assert_bool
                (Printf.sprintf "(%d,%d) is on a beam" q.at.row q.at.col)
                (not (List.mem q.at beam)))
            ps;
          let b' =
            Test_util.assert_ok ~msg:"the solution should apply"
              (Solver.apply b ps)
          in
          assert_bool "not every target is lit" (Tracer.trace b').all_lit );
    ( "pruned and every-cell agree where the solution is on a beam" >:: fun _ ->
      (* Both passes walk the cells in reading order and try a mirror's own
         orientation first, and (0,1) fails in all four forms, so both reach
         [\] at (0,2) first. *)
      let l = level turn_south in
      let b = Level.board l in
      let pieces = Level.pieces l in
      let slots = Board.empty_cells b in
      let expected = Some [ { Solver.piece = Mirror Backslash; at = p 0 2 } ] in
      assert_equal ~printer:printer_placements expected
        (Solver.search ~candidates:(on_beam b) ~slots ~pieces ~solved:(goal b)
           ());
      assert_equal ~printer:printer_placements expected
        (Solver.search ~slots ~pieces ~solved:(goal b) ());
      assert_equal ~printer:printer_placements expected (Solver.solve b pieces)
    );
    ( "both passes agree on None when there is no solution" >:: fun _ ->
      (* One empty cell, one mirror, and no blue light anywhere on the board,
         so neither pass can light a blue target. *)
      let l = level red_to_blue in
      let b = Level.board l in
      let pieces = Level.pieces l in
      let slots = Board.empty_cells b in
      assert_equal ~printer:printer_placements None
        (Solver.search ~candidates:(on_beam b) ~slots ~pieces ~solved:(goal b)
           ());
      assert_equal ~printer:printer_placements None
        (Solver.search ~slots ~pieces ~solved:(goal b) ());
      assert_equal ~printer:printer_placements None (Solver.solve b pieces) );
  ]

(* ----- hint, count_solutions, is_dead_end (VIC-2a) -------------------- *)

(* The board for the de-duplication rule and for an exact trace count. Two
   rows of three, with two walls:

       col 012
     row 0 A.#      A = source E red, a = target red
     row 1 #.a      pieces: mirror mirror

   The only empty cells are (0,1) and (1,1), so the two mirrors fill the board
   and there is nowhere to park anything.

   The beam runs east from (0,0). At (0,1) only [\] keeps it alive and useful:
   [-] lies along its line, so it stops edge-on; [|] sends it back west through
   the source and off the board; [/] sends it north off the board; [\]
   exchanges S with E, so east becomes south and the beam goes on to (1,1).
   Arriving at (1,1) travelling south, [\] exchanges S with E again and the
   beam leaves east into the target at (1,2), which a red beam lights. The
   other three fail there too: [-] is square-on and sends it straight back
   north, [|] lies along its line and stops it, and [/] exchanges S with W and
   sends it into the wall at (1,0).

   So there is exactly one arrangement that solves this board, and the search
   reaches it twice — once per order of the two identical mirrors. Counted as
   distinct solutions that is 1, not 2. *)
(* Two rows, three cells each. The red source faces east along row 0 and the
   red target sits at (1,2), so the one mirror has to turn the beam south at
   (0,2).

       A..      A = source E red, a = target red, pieces: mirror
       ..a

   [\\] at (0,2) exchanges E with S, so the beam leaves (0,2) southwards and
   enters the target. [-] lies along the beam's own line, so the beam meets it
   edge-on and stops in (0,2); the target stays dark. Both facts come from
   {!Lumen.Tracer.reflect} (D22), not from running the search. *)
let rotatable_corner =
  "name: Rotatable corner\n\
   pieces: mirror\n\
   A..\n\
   ..a\n\
   A = source E red\n\
   a = target red"

let two_mirrors =
  "name: Two mirrors\n\
   pieces: mirror mirror\n\
   A.#\n\
   #.a\n\
   A = source E red\n\
   a = target red"

let question_tests =
  [
    (* ----- count_solutions ----- *)
    ( "no solutions counts zero" >:: fun _ ->
      (* red_to_blue: the one empty cell is (0,1), the only light on the board
         is red, and a blue target is lit only by blue. None of the four forms
         can change that, so none of the four arrangements is a solution. *)
      let l = level red_to_blue in
      assert_equal ~printer:string_of_int 0
        (Solver.count_solutions (Level.board l) (Level.pieces l)) );
    ( "one solution counts one" >:: fun _ ->
      (* turn_south: 4 empty cells x 4 forms = 16 arrangements. The 8 in row 1
         never meet the beam, which runs off the east edge, so the target at
         (1,2) stays dark. At (0,1), [-] stops the beam edge-on, [\] sends it
         down column 1, [|] sends it back west and [/] sends it north off the
         board. At (0,2) the same three fail and [\] exchanges S with E, so the
         beam turns south into the target. Exactly one. *)
      let l = level turn_south in
      assert_equal ~printer:string_of_int 1
        (Solver.count_solutions (Level.board l) (Level.pieces l)) );
    ( "every harmless parking place is its own solution" >:: fun _ ->
      (* parks_off_beam: 4 empty cells x 4 forms = 16. The 4 at (0,1) break the
         beam. The 12 in row 1 leave it alone, so the target stays lit — and
         orientation is a difference even when it changes nothing, so each of
         the 3 cells contributes 4. 12. *)
      let l = level parks_off_beam in
      assert_equal ~printer:string_of_int 12
        (Solver.count_solutions (Level.board l) (Level.pieces l)) );
    ( "two identical pieces swapped are one solution, not two" >:: fun _ ->
      (* two_mirrors: the one arrangement is [\] at (0,1) and [\] at (1,1). The
         search reaches it twice, once per order of the two mirrors; the count
         is of distinct solutions, so it is 1. A limit above the answer does
         not change it. *)
      let l = level two_mirrors in
      let b = Level.board l in
      let pieces = Level.pieces l in
      assert_equal ~printer:string_of_int 1 (Solver.count_solutions b pieces);
      assert_equal ~printer:string_of_int 1
        (Solver.count_solutions ~limit:2 b pieces);
      assert_equal ~printer:string_of_int 1
        (Solver.count_solutions ~limit:5 b pieces) );
    ( "limit stops the count early" >:: fun _ ->
      (* The same 12-solution board. [~limit:n] is never more than [n], and 12
         unlimited against 2 limited is what shows the limit is doing the
         stopping rather than the board running out. *)
      let l = level parks_off_beam in
      let b = Level.board l in
      let pieces = Level.pieces l in
      assert_equal ~printer:string_of_int 1
        (Solver.count_solutions ~limit:1 b pieces);
      assert_equal ~printer:string_of_int 2
        (Solver.count_solutions ~limit:2 b pieces);
      assert_bool "unlimited should find more than the limit"
        (Solver.count_solutions b pieces > 2);
      assert_equal ~printer:string_of_int 0
        (Solver.count_solutions ~limit:0 b pieces) );
    ( "counting is exhaustive, not pruned" >:: fun _ ->
      (* Every solution of parks_off_beam puts the mirror where no beam
         reaches, so a count that pruned to the cells on a beam would say 0.
         This is the alarm for that. *)
      let l = level parks_off_beam in
      assert_bool "a pruned count would say none"
        (Solver.count_solutions (Level.board l) (Level.pieces l) > 0) );
    (* ----- hint ----- *)
    ( "the hint is the first placement of the one solution" >:: fun _ ->
      (* turn_south has exactly one solution, [\] at (0,2) (above), and one
         piece, so that placement is the hint. *)
      let l = level turn_south in
      match Solver.hint (Level.board l) (Level.pieces l) with
      | Some q ->
          assert_equal ~printer:string_of_piece (Mirror Backslash) q.piece;
          assert_equal
            ~printer:(fun (c : pos) -> Printf.sprintf "(%d,%d)" c.row c.col)
            (p 0 2) q.at
      | None -> assert_failure "turn_south has a solution" );
    ( "a hint is given even where it has to be parked off every beam"
    >:: fun _ ->
      (* The first solution of parks_off_beam in search order is a Horizontal
         mirror at (1,0) (see the fallback group), and it is the only piece, so
         that is the hint. A hint that trusted pruning would be None here. *)
      let l = level parks_off_beam in
      match Solver.hint (Level.board l) (Level.pieces l) with
      | Some q ->
          assert_equal ~printer:string_of_piece (Mirror Horizontal) q.piece;
          assert_equal
            ~printer:(fun (c : pos) -> Printf.sprintf "(%d,%d)" c.row c.col)
            (p 1 0) q.at
      | None -> assert_failure "parks_off_beam has twelve solutions" );
    ( "the hint applies, and the rest of the solution follows from it"
    >:: fun _ ->
      (* Checked by applying and tracing (D13): put the hint on the board, let
         the solver finish from there with the pieces that are left, apply that
         too, and every target must be lit. Nothing is compared with a stored
         answer. *)
      let l = tutorial () in
      let b = Level.board l in
      let pieces = Level.pieces l in
      match Solver.hint b pieces with
      | None -> assert_failure "the tutorial should have a hint"
      | Some q ->
          assert_bool "the hint is on a cell that was empty"
            (List.mem q.Solver.at (Board.empty_cells b));
          let b1 =
            Test_util.assert_ok ~msg:"the hint should apply"
              (Solver.apply b [ q ])
          in
          (* The hint is the first piece's placement, so what is left to place
             is the rest of the list. *)
          let rest = List.tl pieces in
          let ps =
            match Solver.solve b1 rest with
            | Some ps -> ps
            | None -> assert_failure "following the hint should still solve"
          in
          let b2 =
            Test_util.assert_ok ~msg:"the rest should apply"
              (Solver.apply b1 ps)
          in
          assert_bool "not every target is lit" (Tracer.trace b2).all_lit );
    ( "a board already lit with nothing to place has no hint" >:: fun _ ->
      (* already_lit is solved by placing nothing, so the solution is [] and
         has no first placement. *)
      let l = level already_lit in
      assert_equal None (Solver.hint (Level.board l) (Level.pieces l)) );
    ( "a board with no solution has no hint" >:: fun _ ->
      let l = level red_to_blue in
      assert_equal None (Solver.hint (Level.board l) (Level.pieces l)) );
    ( "the hint is the same every time it is asked for" >:: fun _ ->
      let l = tutorial () in
      let b = Level.board l in
      let ask () =
        match Solver.hint b (Level.pieces l) with
        | Some q -> printer_placements (Some [ q ])
        | None -> "None"
      in
      assert_equal ~printer:(fun s -> s) (ask ()) (ask ()) );
    (* ----- is_dead_end ----- *)
    ( "`Dead_end` is about the pieces left, not about the game being lost"
    >:: fun _ ->
      (* rotatable_corner with its one mirror already down at (0,2) as [-],
         which stops the beam edge-on, and nothing left in hand. There is one
         arrangement of [] and it does not light the target, so the answer is
         [`Dead_end] by the contract. The player is not lost: one rotation
         turns [-] into [\] and the beam reaches the target, which the second
         half asserts by asking the same question of the rotated board. This is
         the distinction a caller got wrong, so it is pinned here. *)
      let l = level rotatable_corner in
      let stuck =
        Test_util.assert_ok ~msg:"placing the mirror should be legal"
          (Board.place (Level.board l) (p 0 2) (Mirror Horizontal))
      in
      assert_equal `Dead_end (Solver.is_dead_end stuck []);
      let turned =
        Test_util.assert_ok ~msg:"rotating the mirror should be legal"
          (Board.rotate stuck (p 0 2))
      in
      assert_equal `Solvable (Solver.is_dead_end turned []) );
    ( "a board no placement can solve is a dead end" >:: fun _ ->
      (* red_to_blue again: one empty cell, four forms, and no blue light
         anywhere. The pruned pass judges those four arrangements and the
         every-cell pass judges the same four, 8 traces in all, so the default
         budget of 20 000 is never near being spent. *)
      let l = level red_to_blue in
      assert_equal `Dead_end
        (Solver.is_dead_end (Level.board l) (Level.pieces l)) );
    ( "a budget spent in the every-cell pass is unknown, not a dead end"
    >:: fun _ ->
      (* The other half of the soundness alarm, and the one that matters most:
         [`Dead_end] is a claim that nothing exists, so it is only honest once
         the every-cell pass has finished. red_to_blue costs 8 judged
         placements in all - four in the pruned pass, then the same four again
         un-pruned - so a budget of 4 is spent exactly as the every-cell pass
         begins. The answer must be [`Unknown]. A version that returned
         [`Dead_end] when the budget ran out would pass every other test in
         this file. *)
      let l = level red_to_blue in
      let board = Level.board l and pieces = Level.pieces l in
      assert_equal `Unknown (Solver.is_dead_end ~max_steps:4 board pieces);
      assert_equal `Unknown (Solver.is_dead_end ~max_steps:7 board pieces);
      assert_equal `Dead_end (Solver.is_dead_end ~max_steps:8 board pieces) );
    ( "a board with a solution on the beam is solvable" >:: fun _ ->
      let l = level turn_south in
      assert_equal `Solvable
        (Solver.is_dead_end (Level.board l) (Level.pieces l)) );
    ( "a board whose only solutions are off every beam is solvable" >:: fun _ ->
      (* The soundness alarm. The pruned pass finds nothing on
         parks_off_beam, so an is_dead_end that stopped there would warn the
         player that a board with twelve solutions is lost. *)
      let l = level parks_off_beam in
      assert_equal `Solvable
        (Solver.is_dead_end (Level.board l) (Level.pieces l)) );
    ( "a board already lit with nothing to place is solvable" >:: fun _ ->
      let l = level already_lit in
      assert_equal `Solvable
        (Solver.is_dead_end (Level.board l) (Level.pieces l)) );
    ( "a budget too small to answer gives Unknown, not a guess" >:: fun _ ->
      (* two_mirrors, counted by hand. The pruned pass offers the first mirror
         only (0,1), the one empty cell on the beam. With [-] there, the beam
         stops at (0,1) and (1,1) is on no beam, so the hook offers nothing for
         the second mirror and no complete placement is reached: 0 traces. With
         [\] there the beam reaches (1,1), which the hook offers, and the forms
         are tried in rotate order from the mirror's own: [-] first, which is
         judged and fails — trace 1 — then [\], which solves — trace 2.

         So one trace is not enough and two are: a budget of 1 is spent before
         the question is answered, and a budget of 0 is spent before a single
         placement is judged. *)
      let l = level two_mirrors in
      let b = Level.board l in
      let pieces = Level.pieces l in
      assert_equal `Unknown (Solver.is_dead_end ~max_steps:0 b pieces);
      assert_equal `Unknown (Solver.is_dead_end ~max_steps:1 b pieces);
      assert_equal `Solvable (Solver.is_dead_end ~max_steps:2 b pieces) );
    ( "the same board and budget give the same answer every time" >:: fun _ ->
      (* The budget counts traces, not time, so this holds on any machine. *)
      let l = level two_mirrors in
      let b = Level.board l in
      let pieces = Level.pieces l in
      let ask () = Solver.is_dead_end ~max_steps:1 b pieces in
      assert_equal (ask ()) (ask ());
      let ask' () = Solver.is_dead_end b pieces in
      assert_equal (ask' ()) (ask' ()) );
  ]

(* ----- the bundled tutorials, end to end -------------------------------- *)

(** These are the alarm for [rotations] knowing the new pieces. Before this
    change the solver could only try a one-sided mirror in the facing the level
    stocked it in, so [tutorial04] and [tutorial05] — which stock one — had no
    solution it could find, and nothing in the suite noticed: the only other
    check on tutorial solvability is in [test_level.ml] and covers 01 and 02.

    Each assertion is a property, not a stored answer (D13): no placement,
    orientation or cell appears here, only that a solution exists, that it
    applies, and that it lights every target.

    Two honest limits on what this catches. Applying the placements and tracing
    them repeats the predicate {!Solver.solve} already used to accept them, so
    it cannot find a wrong {!Tracer}; what it does find is a [solve] that
    returns placements it never validated. And it pins the {i set} of forms a
    one-sided mirror is tried in, not their order: only [tutorial04] and
    [tutorial05] reach the new arms at all, each needs exactly one facing
    ([SW]), and any permutation of the eight passes. The order is pinned by
    [board_cycle_tests] and the set by [rotation_tests]; this group is the
    end-to-end alarm, not a replacement for either. *)
let tutorial_tests =
  (* Without this, dropping a tutorial from [Tutorials.keys] would make the
     group below generate fewer tests and this suite would still be green:
     [List.map] over a shorter list cannot fail. Five is the pack AKS-4
     designed, and [test_level.ml] names the same five in order. *)
  ( "the tutorial pack still holds five levels, so the tests below are generated"
  >:: fun _ ->
    assert_equal ~printer:string_of_int 5 (List.length Tutorials.keys) )
  :: List.map
       (fun key ->
         key ^ " is solvable, and the solution really lights it" >:: fun _ ->
         match Tutorials.level key with
         | None -> assert_failure (key ^ ": not bundled")
         | Some (Error _) -> assert_failure (key ^ ": does not parse")
         | Some (Ok l) -> (
             let board = Level.board l and pieces = Level.pieces l in
             match Solver.solve board pieces with
             | None -> assert_failure (key ^ ": the solver found no solution")
             | Some ps -> (
                 assert_equal ~printer:string_of_int (List.length pieces)
                   (List.length ps);
                 match Solver.apply board ps with
                 | Error _ ->
                     assert_failure (key ^ ": the solution does not apply")
                 | Ok solved ->
                     assert_bool
                       (key ^ ": the solution does not light every target")
                       (Tracer.trace solved).all_lit)))
       Tutorials.keys

let tests =
  "test suite for solver"
  >::: rotation_tests @ board_cycle_tests @ search_tests @ pruning_tests
       @ solve_tests @ fallback_tests @ question_tests @ tutorial_tests

let _ = run_test_tt_main tests
