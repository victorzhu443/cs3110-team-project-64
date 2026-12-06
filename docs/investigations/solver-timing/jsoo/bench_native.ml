(* VIC-3, native half: the same cases as the browser half, timed with the same
   wall clock, so the two tables divide into a JS-to-native ratio.

   Wall-clock milliseconds, from Unix.gettimeofday, not CPU seconds: the
   browser half can only read a wall clock, and a figure compared across the
   two has to be the same kind of figure on both sides.

   Usage, from the repository root after the copy described under
   "Reproducing" in solver-timing.md:

     dune exec bench/native/bench_native.exe -- <case-id>
     dune exec bench/native/bench_native.exe -- trace-cost
     dune exec bench/native/bench_native.exe -- thresholds
     dune exec bench/native/bench_native.exe -- hint-cost

   <case-id> is one of easy|medium|hard joined by a slash to one of
   hint|dead_end|dead_end_1|dead_end_stuck|hint_stuck|stuck_1|stuck_2|count2 —
   for example [medium/count2] — or [all]. One case per process is deliberate:
   count_solutions has no trace budget and cannot be interrupted, so the only
   way to put a wall-clock cap on it is to kill the process that is running it.
   run_bench.py does that. *)

open Lumen

let now () = Unix.gettimeofday () *. 1000.0

let seed =
  match Sys.getenv_opt "BENCH_SEED" with Some s -> int_of_string s | None -> 1

let () =
  let arg = if Array.length Sys.argv > 1 then Sys.argv.(1) else "all" in
  let emit line = print_endline line in
  if arg = "hint-cost" then Bench_core.run_solvable_thresholds ~seed ~emit
  else if arg = "thresholds" then
    Bench_core.run_thresholds ~emit
      [
        (Generator.Easy, 1);
        (Generator.Easy, 2);
        (Generator.Medium, 1);
        (Generator.Medium, 2);
        (Generator.Hard, 1);
        (Generator.Hard, 2);
        (Generator.Medium, 3);
        (Generator.Hard, 3);
      ]
  else if arg = "trace-cost" then Bench_core.run_trace_cost now ~seed ~emit
  else begin
    if arg = "all" then List.iter emit Bench_core.header;
    Bench_core.run_one now ~seed ~emit arg
  end
