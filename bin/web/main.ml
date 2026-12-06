open Js_of_ocaml
open Lumen
open Types

let obj = Js.Unsafe.obj
let field = Js.Unsafe.inject
let str text = field (Js.string text)
let bool value = field (Js.bool value)
let array values = field (Js.array (Array.of_list values))

let color_hex { r; g; b } =
  let channel on = if on then 255 else 0 in
  Printf.sprintf "#%02x%02x%02x" (channel r) (channel g) (channel b)

let cell_data board light pos =
  let kind, color, direction, orientation, lit, label =
    match Board.get board pos with
    | Ok Board.Empty | Error _ -> ("empty", "", "", "", false, "Empty cell")
    | Ok (Board.Fixed piece | Board.Placed piece) -> (
        let label = string_of_piece piece in
        match piece with
        | Source (direction, color) ->
            ( "source",
              color_hex color,
              string_of_dir direction,
              "",
              false,
              label )
        | Target color ->
            let lit = List.assoc_opt pos light = Some (Some color) in
            let state = if lit then "Lit " else "Dark " in
            ("target", color_hex color, "", "", lit, state ^ label)
        | Mirror orientation ->
            ("mirror", "", "", string_of_orientation orientation, false, label)
        | Splitter orientation ->
            ("splitter", "", "", string_of_orientation orientation, false, label)
        | other ->
            (* New pieces keep their Types label until they get their SVG
               artwork in ALX-3. *)
            let kind = if other = Wall then "wall" else "other" in
            (kind, "", "", "", false, label))
  in
  obj
    [|
      ("row", field pos.row);
      ("col", field pos.col);
      ("kind", str kind);
      ("color", str color);
      ("direction", str direction);
      ("orientation", str orientation);
      ("lit", bool lit);
      ("label", str label);
    |]

let beam_data (segment : Tracer.segment) =
  let next = step segment.at segment.dir in
  obj
    [|
      ("row", field segment.at.row);
      ("col", field segment.at.col);
      ("nextRow", field next.row);
      ("nextCol", field next.col);
      ("color", str (color_hex segment.color));
    |]

let game_data ~name ~message ~best ~dead_end game =
  let board = Game.board game in
  let rows, cols = (Board.rows board, Board.cols board) in
  let traced = Tracer.trace board in
  let stops =
    List.filter
      (fun (ending : Tracer.ending) ->
        match ending.reason with Left_board | Looped -> false | _ -> true)
      traced.endings
  in
  let draws_outgoing (segment : Tracer.segment) =
    not
      (List.exists
         (fun (ending : Tracer.ending) ->
           ending.last = segment.at
           && ending.heading = segment.dir
           && ending.beam_color = segment.color)
         stops)
  in
  let cells =
    List.concat
      (List.init rows (fun row ->
           List.init cols (fun col ->
               cell_data board traced.targets { row; col })))
  in
  let count wanted =
    List.fold_left
      (fun total piece -> if piece = wanted then total + 1 else total)
      0 (Game.pieces_left game)
  in
  obj
    [|
      ("name", str name);
      ("message", str message);
      ("rows", field rows);
      ("cols", field cols);
      ("cells", array cells);
      ( "beams",
        array (List.map beam_data (List.filter draws_outgoing traced.segments))
      );
      ("mirrors", field (count (Mirror Horizontal)));
      ("splitters", field (count (Splitter Horizontal)));
      ("moves", field (Game.move_count game));
      ( "bestMoves",
        field
          (Js.Opt.option
             (Option.map
                (fun (record : Progress.record) -> record.best_moves)
                best)) );
      ("hintsUsed", field (Game.hint_count game));
      ( "bestHints",
        field
          (Js.Opt.option
             (Option.map
                (fun (record : Progress.record) -> record.best_hints)
                best)) );
      ("deadEnd", bool dead_end);
      ("won", bool traced.all_lit);
    |]

let move_from_controls action row col piece orientation =
  let line =
    if action = "place" then
      Printf.sprintf "place %d %d %s %s" row col piece orientation
    else Printf.sprintf "%s %d %d" action row col
  in
  match Game.parse_command line with
  | Ok (Game.Move move) -> Ok move
  | Ok (Game.Help | Game.Quit) -> Error Game.Invalid_command
  | Error error -> Error error

let parse_seed seed =
  let seed = String.trim seed in
  let digits =
    if
      String.starts_with ~prefix:"-" seed || String.starts_with ~prefix:"+" seed
    then String.sub seed 1 (String.length seed - 1)
    else seed
  in
  if
    digits <> ""
    && String.for_all (function '0' .. '9' -> true | _ -> false) digits
  then Option.map Int32.to_int (Int32.of_string_opt seed)
  else None

let () =
  let api =
    match Tutorials.level "tutorial01" with
    | None -> obj [| ("loadError", str "Tutorial 1 is missing.") |]
    | Some (Error error) ->
        obj [| ("loadError", str (Level.string_of_error error)) |]
    | Some (Ok tutorial) ->
        let level = ref tutorial in
        let key = ref "tutorial01" in
        let current = ref (Game.start tutorial) in
        let progress = ref Progress.empty in
        let dead_end = ref false in
        let view message =
          game_data ~name:(Level.name !level) ~message
            ~best:(Progress.get !key !progress)
            ~dead_end:!dead_end !current
        in
        let start level_key next =
          key := level_key;
          level := next;
          current := Game.start next;
          dead_end := false;
          view ""
        in
        let generate seed difficulty =
          match
            ( parse_seed (Js.to_string seed),
              Generator.difficulty_of_string (Js.to_string difficulty) )
          with
          | None, _ ->
              view "Enter a whole-number seed from -2147483648 to 2147483647."
          | _, None -> view "Unknown difficulty."
          | Some seed, Some difficulty -> (
              match Generator.generate ~seed ~difficulty with
              | Ok next -> start (Level.name next) next
              | Error error -> view (Generator.string_of_error error))
        in
        let select_tutorial key =
          let key = Js.to_string key in
          match Tutorials.level key with
          | None -> view "Unknown tutorial."
          | Some (Error error) -> view (Level.string_of_error error)
          | Some (Ok next) -> start key next
        in
        let load_progress saved =
          match Progress.of_string (Js.to_string saved) with
          | Error _ -> Js.bool false
          | Ok saved ->
              progress := saved;
              Js.bool true
        in
        let save_progress () = Js.string (Progress.to_string !progress) in
        let hint () =
          if Game.is_won !current then view ""
          else
            match
              Solver.hint (Game.board !current) (Game.pieces_left !current)
            with
            | None -> view "No hint available."
            | Some { at; piece } ->
                current := Game.record_hint !current;
                view
                  (Printf.sprintf "Hint: place %s at row %d, column %d."
                     (string_of_piece piece) at.row at.col)
        in
        let act action row col piece orientation =
          if Game.is_won !current then view ""
          else
            match
              move_from_controls (Js.to_string action) row col
                (Js.to_string piece) (Js.to_string orientation)
            with
            | Error error -> view (Game.string_of_parse_error error)
            | Ok move -> (
                match Game.apply !current move with
                | Error error -> view (Game.string_of_move_error error)
                | Ok game ->
                    current := game;
                    let won = Game.is_won game in
                    let pieces = Game.pieces_left game in
                    dead_end :=
                      (not won)
                      && List.length pieces <= 1
                      && Solver.is_dead_end (Game.board game) pieces = `Dead_end;
                    if won then
                      progress :=
                        Progress.record_win !key ~moves:(Game.move_count game)
                          ~hints:(Game.hint_count game) !progress;
                    view "")
        in
        obj
          [|
            ("reset", field (Js.wrap_callback (fun () -> start !key !level)));
            ("tutorial", field (Js.wrap_callback select_tutorial));
            ("hint", field (Js.wrap_callback hint));
            ("act", field (Js.wrap_callback act));
            ("generate", field (Js.wrap_callback generate));
            ("loadProgress", field (Js.wrap_callback load_progress));
            ("saveProgress", field (Js.wrap_callback save_progress));
            ( "difficulties",
              array
                (List.map
                   (fun difficulty ->
                     Js.string (Generator.string_of_difficulty difficulty))
                   Generator.all_difficulties) );
          |]
  in
  Js.export "lumen" api
