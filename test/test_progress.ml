(* Tests for Progress (task AKS-3). Expected values come from the contract in
   progress.mli, not from running the code. *)

open OUnit2
open Lumen
open Test_util

let record m h = { Progress.best_moves = m; best_hints = h }

let print_record = function
  | None -> "None"
  | Some r ->
      Printf.sprintf "Some {moves %d; hints %d}" r.Progress.best_moves
        r.best_hints

let print_error = function
  | Progress.Bad_header -> "Bad_header"
  | Bad_line n -> Printf.sprintf "Bad_line %d" n
  | Duplicate_key n -> Printf.sprintf "Duplicate_key %d" n

let check_get expected key p =
  assert_equal ~printer:print_record expected (Progress.get key p)

let win key m h p = Progress.record_win key ~moves:m ~hints:h p

(* tutorial01 won twice; seed 42 hard won once. *)
let sample =
  Progress.empty |> win "tutorial01" 5 2 |> win "seed 42 hard" 9 0
  |> win "tutorial01" 3 4

let sample_text = "lumen-progress 1\nseed 42 hard\t9\t0\ntutorial01\t3\t2\n"

let check_error expected s =
  assert_equal ~printer:print_error expected
    (assert_error (Progress.of_string s))

let record_tests =
  [
    ( "nothing is solved at first" >:: fun _ ->
      check_get None "tutorial01" Progress.empty;
      assert_equal [] (Progress.solved Progress.empty) );
    ( "a first win sets both bests" >:: fun _ ->
      check_get
        (Some (record 5 2))
        "tutorial01"
        (win "tutorial01" 5 2 Progress.empty) );
    ( "each best keeps its own minimum" >:: fun _ ->
      check_get (Some (record 3 2)) "tutorial01" sample );
    ( "a worse win changes nothing" >:: fun _ ->
      check_get (Some (record 3 2)) "tutorial01" (win "tutorial01" 8 7 sample)
    );
    ( "other levels are untouched" >:: fun _ ->
      check_get (Some (record 9 0)) "seed 42 hard" sample;
      check_get None "tutorial02" sample );
    ( "the old progress is unchanged" >:: fun _ ->
      let before = win "tutorial01" 5 2 Progress.empty in
      let _after = win "tutorial01" 1 1 before in
      check_get (Some (record 5 2)) "tutorial01" before );
    ( "solved lists levels by key" >:: fun _ ->
      assert_equal
        [ ("seed 42 hard", record 9 0); ("tutorial01", record 3 2) ]
        (Progress.solved sample) );
    ( "zero moves and hints are allowed" >:: fun _ ->
      check_get (Some (record 0 0)) "x" (win "x" 0 0 Progress.empty) );
    ( "bad keys and negative counts are rejected" >:: fun _ ->
      let bad = Invalid_argument "Progress.record_win: bad key" in
      assert_raises bad (fun () -> win "" 1 1 Progress.empty);
      assert_raises bad (fun () -> win "a\tb" 1 1 Progress.empty);
      assert_raises bad (fun () -> win "a\nb" 1 1 Progress.empty);
      assert_raises (Invalid_argument "Progress.record_win: negative count")
        (fun () -> win "a" (-1) 0 Progress.empty) );
  ]

let text_tests =
  [
    ( "empty progress is just the header" >:: fun _ ->
      assert_equal ~printer:Fun.id "lumen-progress 1\n"
        (Progress.to_string Progress.empty) );
    ( "to_string writes levels in key order" >:: fun _ ->
      assert_equal ~printer:Fun.id sample_text (Progress.to_string sample) );
    ( "of_string reads what to_string wrote" >:: fun _ ->
      assert_equal (Progress.solved sample)
        (Progress.solved (assert_ok (Progress.of_string sample_text))) );
    ( "round trip of empty progress" >:: fun _ ->
      assert_equal []
        (Progress.solved
           (assert_ok (Progress.of_string (Progress.to_string Progress.empty))))
    );
    ( "blank lines, CRLF and no final newline are accepted" >:: fun _ ->
      let p =
        assert_ok
          (Progress.of_string "lumen-progress 1\r\n\r\ntutorial01\t3\t2")
      in
      assert_equal [ ("tutorial01", record 3 2) ] (Progress.solved p) );
    ( "a read progress can still be updated" >:: fun _ ->
      let p = assert_ok (Progress.of_string sample_text) in
      check_get (Some (record 2 2)) "tutorial01" (win "tutorial01" 2 6 p) );
  ]

let error_tests =
  [
    ("empty string" >:: fun _ -> check_error Bad_header "");
    ("wrong version" >:: fun _ -> check_error Bad_header "lumen-progress 2\n");
    ( "header not first" >:: fun _ ->
      check_error Bad_header "\nlumen-progress 1\n" );
    ( "missing field" >:: fun _ ->
      check_error (Bad_line 2) "lumen-progress 1\ntutorial01\t3\n" );
    ( "extra field" >:: fun _ ->
      check_error (Bad_line 2) "lumen-progress 1\ntutorial01\t3\t2\t1\n" );
    ( "not a number" >:: fun _ ->
      check_error (Bad_line 3) "lumen-progress 1\na\t1\t1\nb\tthree\t2\n" );
    ( "a sign is not allowed" >:: fun _ ->
      check_error (Bad_line 2) "lumen-progress 1\na\t-1\t0\n" );
    ( "spaces are not allowed in numbers" >:: fun _ ->
      check_error (Bad_line 2) "lumen-progress 1\na\t 1\t0\n" );
    ( "empty key" >:: fun _ ->
      check_error (Bad_line 2) "lumen-progress 1\n\t1\t0\n" );
    ( "a repeated level" >:: fun _ ->
      check_error (Duplicate_key 4) "lumen-progress 1\na\t1\t1\n\na\t2\t2\n" );
    ( "error messages" >:: fun _ ->
      assert_equal ~printer:Fun.id
        "The saved progress does not start with \"lumen-progress 1\"."
        (Progress.string_of_error Bad_header);
      assert_equal ~printer:Fun.id "Line 2 of the saved progress is not valid."
        (Progress.string_of_error (Bad_line 2));
      assert_equal ~printer:Fun.id
        "Line 4 of the saved progress repeats a level."
        (Progress.string_of_error (Duplicate_key 4)) );
  ]

let () =
  run_test_tt_main ("progress" >::: record_tests @ text_tests @ error_tests)
