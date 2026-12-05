let all =
  Tutorial_texts.
    [
      ("tutorial01", tutorial01);
      ("tutorial02", tutorial02);
      ("tutorial03", tutorial03);
      ("tutorial04", tutorial04);
      ("tutorial05", tutorial05);
    ]

let keys = List.map fst all
let text key = List.assoc_opt key all
let level key = Option.map Level.of_string (text key)
