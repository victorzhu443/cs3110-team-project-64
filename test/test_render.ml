open OUnit2
open Lumen

let renders_board_and_status _ =
  (* A points east. The white beam lights a, then continues into the empty cell. *)
  let game =
    "name: Render test\n\
     pieces: mirror\n\
     Aa.\n\
     A = source E white\n\
     a = target white\n" |> Level.of_string |> Test_util.assert_ok |> Game.start
  in
  assert_equal ~printer:Fun.id "@*┄\nPieces left: mirror\nMoves: 0\n"
    (Render.render ~color:false game)

let draws_one_sided_mirrors_and_filters _ =
  (* Row 1 holds a fixed one-sided mirror for each facing, N to NW. Row 2 gets a
     filter of each color from the inventory. A points into the wall, so no beam
     reaches an empty cell and a stays dark. *)
  let level =
    "name: Glyph test\n\
     pieces: filter-red filter-green filter-blue filter-yellow filter-cyan \
     filter-magenta filter-white filter-black\n\
     A#a.....\n\
     12345678\n\
     ........\n\
     A = source E white\n\
     a = target white\n\
     1 = one-sided N\n\
     2 = one-sided NE\n\
     3 = one-sided E\n\
     4 = one-sided SE\n\
     5 = one-sided S\n\
     6 = one-sided SW\n\
     7 = one-sided W\n\
     8 = one-sided NW\n" |> Level.of_string |> Test_util.assert_ok
  in
  let place game (col, color) =
    Game.apply game (Game.Place (Test_util.pos 2 col, Types.Filter color))
    |> Test_util.assert_ok
  in
  let game =
    List.fold_left place (Game.start level)
      Test_util.
        [
          (0, red);
          (1, green);
          (2, blue);
          (3, yellow);
          (4, cyan);
          (5, magenta);
          (6, white);
          (7, black);
        ]
  in
  assert_equal ~printer:Fun.id
    "@#o.....\n↑↗→↘↓↙←↖\nRGBYCMWK\nPieces left: none\nMoves: 8\n"
    (Render.render ~color:false game)

let () =
  run_test_tt_main
    ("render"
    >::: [
           "renders board and status" >:: renders_board_and_status;
           "draws one-sided mirrors and filters"
           >:: draws_one_sided_mirrors_and_filters;
         ])
