(* VIC-3, browser half: the same cases as bench_native.ml, compiled with
   (modes js) and timed inside the page with performance.now ().

   Nothing in lib/ knows this file exists. The clock, the DOM and js_of_ocaml
   are all on this side of the harness; Bench_core takes the clock as an
   argument and the solver takes nothing at all.

   The cases are run one per animation frame rather than in one loop, for two
   reasons. The page can draw a row before the next case freezes it, so a run
   that never comes back still leaves its earlier rows on screen. And the frame
   clock then measures the freeze: a case that blocks the UI thread for n
   milliseconds shows up as one frame n milliseconds long, which is the number
   that matters for a game that has to keep drawing.

   index.html sits beside this file and is copied to bench/js/ with it. Open it
   over http, next to the compiled bench_js.dev.js / bench_js.release.js that
   "Reproducing" in solver-timing.md says how to put there. Add ?cases=easy/hint,medium/count2 to run a
   subset, ?seed=N to change the seed, #trace-cost to price a trace instead. *)

open Js_of_ocaml

let perf = Js.Unsafe.js_expr "performance"
let now () : float = Js.Unsafe.meth_call perf "now" [||]

let out =
  Js.Opt.get
    (Dom_html.document##getElementById (Js.string "out"))
    (fun () -> assert false)

let buf = Buffer.create 4096

let emit line =
  Buffer.add_string buf line;
  Buffer.add_char buf '\n';
  out##.textContent := Js.some (Js.string (Buffer.contents buf));
  Console.console##log (Js.string line)

(* ----- the frame clock -------------------------------------------------- *)

(* The longest gap between two animation frames since [reset_frames ()]. While
   OCaml code is running the browser cannot draw, so this is the length of the
   freeze the player sees. *)
let last_frame = ref 0.0
let max_gap = ref 0.0

let rec tick (_ : Js.number_t) =
  let t = now () in
  let gap = t -. !last_frame in
  if gap > !max_gap then max_gap := gap;
  last_frame := t;
  ignore (Dom_html.window##requestAnimationFrame (Js.wrap_callback tick))

let reset_frames () =
  last_frame := now ();
  max_gap := 0.0

(* ----- query string ----------------------------------------------------- *)

let query =
  let s = Js.to_string Dom_html.window##.location##.search in
  let s =
    if String.length s > 0 && s.[0] = '?' then
      String.sub s 1 (String.length s - 1)
    else s
  in
  String.split_on_char '&' s
  |> List.filter_map (fun kv ->
      match String.index_opt kv '=' with
      | None -> None
      | Some i ->
          Some
            (String.sub kv 0 i, String.sub kv (i + 1) (String.length kv - i - 1)))

let param k = List.assoc_opt k query
let seed = match param "seed" with Some s -> int_of_string s | None -> 1

let wanted =
  match param "cases" with
  | None -> None
  | Some s -> Some (String.split_on_char ',' s)

let selected =
  List.filter
    (fun (c : Bench_core.case) ->
      match wanted with None -> true | Some ids -> List.mem c.id ids)
    (Bench_core.all_cases ~seed)

(* ----- the run ---------------------------------------------------------- *)

(* [step] runs one case, writes its row, then schedules the next case two
   frames later so the row is painted and the frame clock has settled before
   the next freeze begins. *)
let after (ms : float) f =
  ignore
    (Dom_html.window##setTimeout (Js.wrap_callback f) (Js.number_of_float ms))

let rec step (todo : Bench_core.case list) =
  match todo with
  | [] ->
      emit "";
      emit "DONE"
  | c :: rest ->
      emit (Printf.sprintf "running %s ..." c.id);
      after 60.0 (fun () ->
          reset_frames ();
          let t = Bench_core.measure now c in
          let gap = !max_gap in
          after 60.0 (fun () ->
              emit (Bench_core.row c t);
              emit
                (Printf.sprintf "  (%s: longest frame %.1f ms)" c.id
                   (Float.max gap !max_gap));
              after 60.0 (fun () -> step rest)))

let () =
  ignore (Dom_html.window##requestAnimationFrame (Js.wrap_callback tick));
  let hash = Js.to_string Dom_html.window##.location##.hash in
  after 100.0 (fun () ->
      emit
        (Printf.sprintf "js_of_ocaml harness, seed %d, %s" seed
           (Js.to_string Dom_html.window##.navigator##.userAgent));
      emit "";
      if hash = "#trace-cost" then begin
        Bench_core.run_trace_cost now ~seed ~emit;
        emit "";
        emit "DONE"
      end
      else begin
        List.iter emit Bench_core.header;
        step selected
      end)
