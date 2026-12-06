(** The player's saved progress: which levels they have solved, and their best
    results on each (task AKS-3).

    This module does no input or output. The browser keeps {!to_string}'s result
    in [localStorage] and the terminal can keep it in a file; both read it back
    with {!of_string}. A value of type [t] is never changed in place.

    A level is named by a key chosen by the UI, for example ["tutorial01"] for a
    bundled tutorial or ["seed 42 hard"] for a generated level. A key is any
    non-empty string with no tab, carriage return or newline in it. *)

type t
(** The progress on every level the player has solved. *)

type record = {
  best_moves : int;  (** The fewest moves in any win on this level. *)
  best_hints : int;  (** The fewest hints used in any win on this level. *)
}
(** The best results on one solved level. The two bests are tracked apart, so
    they may come from different wins. *)

(** Why a saved string could not be read. Line numbers count from 1. *)
type error =
  | Bad_header  (** The first line is not [lumen-progress 1]. *)
  | Bad_line of int
      (** The line is not a key, a tab, a whole number of moves, a tab and a
          whole number of hints. *)
  | Duplicate_key of int  (** The line names a level an earlier line named. *)

val empty : t
(** [empty] is the progress of a player who has solved nothing. *)

val record_win : string -> moves:int -> hints:int -> t -> t
(** [record_win key ~moves ~hints progress] is [progress] after a win on level
    [key] that took [moves] moves and [hints] hints. Each best becomes the
    smaller of its old value and the new one; a first win sets both.

    Raises [Invalid_argument] if [key] is not a valid key (see above) or if
    [moves] or [hints] is negative. *)

val get : string -> t -> record option
(** [get key progress] is [Some r] with the best results on level [key], or
    [None] if that level has not been solved. *)

val solved : t -> (string * record) list
(** [solved progress] is every solved level with its best results, in increasing
    order of key. *)

val to_string : t -> string
(** [to_string progress] is [progress] as plain text: the line
    [lumen-progress 1], then one line per solved level in increasing order of
    key, each the key, a tab, the best moves, a tab and the best hints. Every
    line ends with a newline. [of_string (to_string p)] is [Ok p]. *)

val of_string : string -> (t, error) result
(** [of_string s] reads progress written by {!to_string}. Blank lines are
    skipped, a final line may lack its newline, and a line may end with a
    carriage return. Numbers are digits only, with no sign. *)

val string_of_error : error -> string
(** [string_of_error e] is a one-sentence message for the player. *)
