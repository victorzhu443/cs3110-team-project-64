open Lumen

let help =
  {|Commands use zero-based row and column numbers.
  place ROW COL PIECE ORIENTATION
  rotate ROW COL
  remove ROW COL
  hint
  help
  quit
Pieces: mirror, splitter. Orientations: - / | \|}

let progress_path () =
  match Sys.getenv_opt "LUMEN_PROGRESS_FILE" with
  | Some path when path <> "" -> Some path
  | _ ->
      Option.map
        (fun home -> Filename.concat home ".lumen-progress")
        (Sys.getenv_opt "HOME")

let read_progress = function
  | None -> (Progress.empty, false)
  | Some path -> (
      if not (Sys.file_exists path) then (Progress.empty, true)
      else
        match
          In_channel.with_open_text path In_channel.input_all |> fun data ->
          if data = "" then Ok Progress.empty else Progress.of_string data
        with
        | Ok progress -> (progress, true)
        | Error _ | (exception Sys_error _) ->
            prerr_endline "Saved progress could not be read.";
            (Progress.empty, false))

let write_progress path progress =
  try
    let temporary, channel =
      Filename.open_temp_file ~temp_dir:(Filename.dirname path) ".lumen-" ".tmp"
    in
    Fun.protect
      ~finally:(fun () ->
        close_out_noerr channel;
        if Sys.file_exists temporary then
          try Sys.remove temporary with Sys_error _ -> ())
      (fun () ->
        output_string channel (Progress.to_string progress);
        close_out channel;
        Sys.rename temporary path)
  with Sys_error _ -> prerr_endline "Progress could not be saved."

let print_best key progress =
  match Progress.get key progress with
  | Some record ->
      Printf.printf "Best moves: %d\nBest hints: %d\n" record.best_moves
        record.best_hints
  | None -> ()

let rec play ~color ~finish game =
  print_string (Render.render ~color game);
  Printf.printf "Hints used: %d\n" (Game.hint_count game);
  if Game.is_won game then (
    print_endline "You solved the level!";
    finish game)
  else (
    if Game.pieces_left game = [] && Board.placed (Game.board game) <> [] then
      print_endline "No pieces left. Remove one to try again.";
    print_string "lumen> ";
    flush stdout;
    match input_line stdin with
    | exception End_of_file -> print_newline ()
    | line when String.trim line = "hint" ->
        let game =
          match Solver.hint (Game.board game) (Game.pieces_left game) with
          | Some { at; piece = (Types.Mirror _ | Types.Splitter _) as piece } ->
              Printf.printf "Hint: place %s at row %d, column %d.\n"
                (Types.string_of_piece piece)
                at.row at.col;
              Game.record_hint game
          | Some { piece = Types.Filter _ | Types.One_sided_mirror _; _ } ->
              print_endline
                "The next step needs a filter or a one-sided mirror, which \
                 only the browser version can place.";
              game
          | Some _ | None ->
              print_endline "No hint available.";
              game
        in
        play ~color ~finish game
    | line -> (
        match Game.parse_command line with
        | Ok Game.Quit -> ()
        | Ok Game.Help ->
            print_endline help;
            play ~color ~finish game
        | Ok (Game.Move move) -> (
            match Game.apply game move with
            | Ok next -> play ~color ~finish next
            | Error error ->
                print_endline (Game.string_of_move_error error);
                play ~color ~finish game)
        | Error error ->
            print_endline (Game.string_of_parse_error error);
            play ~color ~finish game))

let () =
  match Array.to_list Sys.argv with
  | [ _; path ] -> (
      match Level.load path with
      | Ok level ->
          let color =
            Option.value (Sys.getenv_opt "NO_COLOR") ~default:"" = ""
          in
          let save_path = progress_path () in
          let key =
            "level-" ^ Digest.to_hex (Digest.string (Level.to_string level))
          in
          let progress, writable = read_progress save_path in
          let finish game =
            (* Re-read so wins recorded by another session are included. *)
            let current, can_save =
              if writable then read_progress save_path else (progress, false)
            in
            let updated =
              Progress.record_win key ~moves:(Game.move_count game)
                ~hints:(Game.hint_count game) current
            in
            print_best key updated;
            match save_path with
            | Some path when can_save -> write_progress path updated
            | _ -> ()
          in
          print_endline (Level.name level);
          print_best key progress;
          play ~color ~finish (Game.start level)
      | Error error ->
          prerr_endline (Level.string_of_error error);
          exit 1)
  | _ ->
      prerr_endline "Usage: main LEVEL_FILE";
      exit 2
