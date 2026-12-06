module Keys = Map.Make (String)

type record = { best_moves : int; best_hints : int }

(* AF: the map from each solved level's key to its best results. RI: every key
   is valid (non-empty, no tab, carriage return or newline) and every count is
   at least 0. *)
type t = record Keys.t
type error = Bad_header | Bad_line of int | Duplicate_key of int

let header = "lumen-progress 1"
let empty = Keys.empty

let valid_key key =
  key <> ""
  && not (String.exists (fun c -> c = '\t' || c = '\n' || c = '\r') key)

let record_win key ~moves ~hints progress =
  if not (valid_key key) then invalid_arg "Progress.record_win: bad key";
  if moves < 0 || hints < 0 then
    invalid_arg "Progress.record_win: negative count";
  let best =
    match Keys.find_opt key progress with
    | None -> { best_moves = moves; best_hints = hints }
    | Some old ->
        {
          best_moves = min old.best_moves moves;
          best_hints = min old.best_hints hints;
        }
  in
  Keys.add key best progress

let get key progress = Keys.find_opt key progress
let solved progress = Keys.bindings progress

let to_string progress =
  let line (key, r) =
    Printf.sprintf "%s\t%d\t%d\n" key r.best_moves r.best_hints
  in
  header ^ "\n" ^ String.concat "" (List.map line (solved progress))

(* [count s] is the whole number written in [s], if [s] is digits only. Very
   long numbers that do not fit in an [int] are rejected. *)
let count s =
  if s <> "" && String.for_all (fun c -> '0' <= c && c <= '9') s then
    int_of_string_opt s
  else None

let drop_cr line =
  let n = String.length line in
  if n > 0 && line.[n - 1] = '\r' then String.sub line 0 (n - 1) else line

let of_string s =
  let read_line (number, line) acc =
    Result.bind acc (fun progress ->
        if line = "" then Ok progress
        else
          match String.split_on_char '\t' line with
          | [ key; moves; hints ] when valid_key key -> (
              match (count moves, count hints) with
              | Some best_moves, Some best_hints ->
                  if Keys.mem key progress then Error (Duplicate_key number)
                  else Ok (Keys.add key { best_moves; best_hints } progress)
              | _ -> Error (Bad_line number))
          | _ -> Error (Bad_line number))
  in
  match List.map drop_cr (String.split_on_char '\n' s) with
  | first :: rest when first = header ->
      let numbered = List.mapi (fun i line -> (i + 2, line)) rest in
      List.fold_left (fun acc l -> read_line l acc) (Ok empty) numbered
  | _ -> Error Bad_header

let string_of_error = function
  | Bad_header -> "The saved progress does not start with \"lumen-progress 1\"."
  | Bad_line n -> Printf.sprintf "Line %d of the saved progress is not valid." n
  | Duplicate_key n ->
      Printf.sprintf "Line %d of the saved progress repeats a level." n
