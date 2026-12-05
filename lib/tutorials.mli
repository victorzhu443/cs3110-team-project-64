(** The built-in tutorial levels (task AKS-4).

    The level files in [levels/] are compiled into the program, so the browser
    build can load them with no file access. They teach, in order: placing and
    turning pieces, mixing colors, filters, one-sided mirrors, and all of these
    together. *)

val all : (string * string) list
(** [all] is every tutorial in play order, as a pair of its key, such as
    ["tutorial01"], and its level text. The key is the file's name without
    [.lvl], and suits {!Progress} as a level key. *)

val keys : string list
(** [keys] is the key of every tutorial in play order. *)

val text : string -> string option
(** [text key] is the level text of the tutorial with key [key], or [None] if
    there is none. *)

val level : string -> (Level.t, Level.error) result option
(** [level key] is [Level.of_string] of the tutorial with key [key], or [None]
    if there is none. Every built-in tutorial reads without error. *)
