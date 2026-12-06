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
        | Filter color -> ("filter", color_hex color, "", "", false, label)
        | One_sided_mirror face ->
            ("one-sided", "", string_of_dir face, "", false, label)
        | Wall -> ("wall", "", "", "", false, label))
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

let beam_data board (segment : Tracer.segment)
    (following : Tracer.segment option) =
  let next = step segment.at segment.dir in
  (* At a filter, the trace records the incoming color in its own cell and
     the outgoing color in the next cell. Show the change at their border. *)
  let next_color =
    match (Board.get board segment.at, following) with
    | Ok (Board.Fixed (Filter _) | Board.Placed (Filter _)), Some following
      when following.at = next && following.entered = segment.dir ->
        following.color
    | _ -> segment.color
  in
  obj
    [|
      ("row", field segment.at.row);
      ("col", field segment.at.col);
      ("nextRow", field next.row);
      ("nextCol", field next.col);
      ("color", str (color_hex segment.color));
      ("nextColor", str (color_hex next_color));
    |]

let game_data ~level ~message game =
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
  let rec beam_data_in_order beams = function
    | [] -> List.rev beams
    | segment :: remaining ->
        let beams =
          if draws_outgoing segment then
            let following =
              match remaining with [] -> None | next :: _ -> Some next
            in
            beam_data board segment following :: beams
          else beams
        in
        beam_data_in_order beams remaining
  in
  let beams = beam_data_in_order [] traced.segments in
  let filter_colors =
    Level.pieces level
    |> List.filter_map (function
      | Filter color -> Some (string_of_color color)
      | _ -> None)
    |> List.sort_uniq String.compare
  in
  let filters =
    List.fold_left
      (fun total -> function Filter _ -> total + 1 | _ -> total)
      0 (Game.pieces_left game)
  in
  obj
    [|
      ("name", str (Level.name level));
      ("message", str message);
      ("rows", field rows);
      ("cols", field cols);
      ("cells", array cells);
      ("beams", array beams);
      ("hasMirrors", bool (List.mem (Mirror Horizontal) (Level.pieces level)));
      ( "hasSplitters",
        bool (List.mem (Splitter Horizontal) (Level.pieces level)) );
      ("mirrors", field (count (Mirror Horizontal)));
      ("splitters", field (count (Splitter Horizontal)));
      ("oneSided", field (count (One_sided_mirror N)));
      ("filters", field filters);
      ("filterColors", array (List.map Js.string filter_colors));
      ( "hasOneSided",
        bool
          (List.exists
             (function One_sided_mirror _ -> true | _ -> false)
             (Level.pieces level)) );
      ("moves", field (Game.move_count game));
      ("won", bool traced.all_lit);
    |]

let move_from_controls level action row col piece orientation =
  let position = { row; col } in
  let place message = function
    | Some piece -> Ok (Game.Place (position, piece))
    | None -> Error message
  in
  match (action, piece) with
  | "place", "filter" ->
      place "Unknown filter color."
        (List.find_opt
           (function
             | Filter color -> string_of_color color = orientation | _ -> false)
           (Level.pieces level))
  | "place", "one-sided" ->
      place "Unknown mirror facing."
        (List.find_opt (fun face -> string_of_dir face = orientation) all_dirs
        |> Option.map (fun face -> One_sided_mirror face))
  | _ -> (
      let line =
        if action = "place" then
          Printf.sprintf "place %d %d %s %s" row col piece orientation
        else Printf.sprintf "%s %d %d" action row col
      in
      match Game.parse_command line with
      | Ok (Game.Move move) -> Ok move
      | Ok (Game.Help | Game.Quit) -> Error "Invalid board action."
      | Error error -> Error (Game.string_of_parse_error error))

let () =
  let tutorials =
    List.map (fun (key, text) -> (key, Level.of_string text)) Tutorials.all
  in
  let api =
    match tutorials with
    | [] ->
        obj [| ("loadError", str (Level.string_of_error Level.Empty_grid)) |]
    | (_, Error error) :: _ ->
        obj [| ("loadError", str (Level.string_of_error error)) |]
    | (_, Ok initial) :: _ ->
        let level = ref initial in
        let current = ref (Game.start initial) in
        let view message = game_data ~level:!level ~message !current in
        let start next =
          level := next;
          current := Game.start next;
          view ""
        in
        let tutorial key =
          match List.assoc_opt (Js.to_string key) tutorials with
          | None -> view "Unknown tutorial."
          | Some (Error error) -> view (Level.string_of_error error)
          | Some (Ok next) -> start next
        in
        let act action row col piece orientation =
          if Game.is_won !current then view ""
          else
            match
              move_from_controls !level (Js.to_string action) row col
                (Js.to_string piece) (Js.to_string orientation)
            with
            | Error message -> view message
            | Ok move -> (
                match Game.apply !current move with
                | Error error -> view (Game.string_of_move_error error)
                | Ok game ->
                    current := game;
                    view "")
        in
        let tutorial_choice (key, result) =
          let name =
            match result with Ok level -> Level.name level | Error _ -> key
          in
          obj [| ("key", str key); ("name", str name) |]
        in
        obj
          [|
            ("reset", field (Js.wrap_callback (fun () -> start !level)));
            ("tutorial", field (Js.wrap_callback tutorial));
            ("tutorials", array (List.map tutorial_choice tutorials));
            ("act", field (Js.wrap_callback act));
          |]
  in
  Js.export "lumen" api
