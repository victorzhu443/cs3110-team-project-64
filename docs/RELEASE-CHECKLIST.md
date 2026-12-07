# Release checks for MS3

What gets checked before the three Gradescope files leave our hands, who checks
it, and what has to be true for a check to pass. Written so each owner can aim
at the check rather than discover it at the end.

Git workflow, code freeze and release verification are Victor's (VIC-4, VIC-5);
the upload itself is Anvi's (ANV-7). The checks below are run against the
**frozen tag**, never a branch or a working tree.

## FREEZE

Victor tags the release commit once `main` is green. Both the product video and
`source.zip` must be built from that exact commit, so nothing merges after it
without a new tag.

- `dune build`, `dune test` and `dune build @fmt` green on `main`
- an **annotated** tag, and it must be an ancestor of `origin/main` — a tag on a
  side branch is rejected
- the commit SHA is posted in the group chat, because Alex needs it before
  recording and Anvi needs it in the report

## `source.zip` — what the verification actually does

Built with `git archive <tag>`, so `.git`, `_build` and `_opam` cannot appear by
construction. Then unzipped into a provably empty directory and built there, the
way a grader will.

The check that does the work is an **exact tree diff**: the ZIP's file list
against `git ls-tree -r --name-only <tag>`. Presence-only checks cannot see a
file that nobody thought to look for, and that is not hypothetical — an earlier
build of ours was missing five files under
`docs/investigations/solver-timing/jsoo/` while every per-file check reported ok.

Also checked, by exit status rather than by whether output appeared:

- `dune build` exits 0
- `dune test --force` exits 0 **and** every suite reports `OK`
- `_build/default/public/index.html` exists, along with the other three files
  `public/dune` names (`style.css`, `ui.js`, `main.js`)
- `INSTALL.md` and `AUTHORS.md` are present
- **every repository path `INSTALL.md` names resolves inside the ZIP** (build
  outputs under `_build/` and `*.exe` targets are excluded)
- every `docs/` file the report's own reproduction recipes consume is present
- the ZIP's `sha256` is recorded and quoted in the hand-off, so the ZIP that was
  verified is provably the ZIP that was uploaded

### What this means for `INSTALL.md` (ALX-4)

Two things will fail the check if they are missing, so they are worth knowing up
front:

1. The file has to exist at the repository root and be committed — it is pulled
   out of the ZIP, not read from anyone's disk.
2. Every path it names has to be a real tracked file. If it points at
   `levels/example.lvl` and that file does not exist, the check fails and the
   grader would have hit the same wall.

The OPAM packages this project actually needs, audited against every `dune` file
rather than against what is in our switch:

| Package | Why |
|---|---|
| `ounit2` | the test suite (`test/dune`) |
| `js_of_ocaml` | the browser front end (the `(subdir web ...)` stanza in `bin/dune`) |
| `js_of_ocaml-compiler` | what `(modes js)` invokes; `js_of_ocaml` depends on it, so installing `js_of_ocaml` brings it |

Nothing else. `batteries`, `csv`, `lwt` and `js_of_ocaml-lwt` are in the
`cs3110-2026fa` switch but this project uses none of them, and naming a package
we do not use costs the grader an install for nothing.

Two are a separate case, and belong in `INSTALL.md` as optional rather than
omitted: `js_of_ocaml-ppx` is needed only to rebuild the benchmark under
`docs/investigations/solver-timing/jsoo/`, and `bisect_ppx` only to reproduce our
coverage figures — the one on record is the AI-log row for SOH-3, where Bisect
showed no test called `Generator.string_of_error`. Neither appears in any `dune`
file, so `dune build` and `dune test` work without either. This matches
`AUTHORS.md`, which says the same thing about both.

Worth stating in the file: plain `dune build` **fails** without
`js_of_ocaml-compiler`, because `public`'s default alias depends on `main.bc.js`.
A grader who skips it does not get a broken page, they get a broken build.

### The independent install check (AKS-5)

The handout requires a teammate **other than the author** to follow the
instructions on a **fresh clone and a fresh OPAM switch**, and to record their
name, operating system and OCaml version inside `INSTALL.md`. A run on an
already-configured switch does not substitute — the point is to catch the
package none of us remembers installing. `source.zip`'s own build happens in the
author's configured switch and cannot stand in for it.

## `gallery.yaml` — what the validator does and does not check

Validated with the course-supplied `validate_gallery.py` and
`gallery.schema.json`, both kept byte-identical to what the course shipped (we
record their `sha256` at extraction and verify before every run). The validator
reports *all* errors, not just the first.

Required fields, all six: `group` (each entry needs `name` and `netid`),
`publish`, `title`, `git-repo`, `demo-video-url`, `desc`. `publish` must be a
bare boolean — `publish: "true"` in quotes is rejected, and D34 says `true`.

The run has to happen **after the final edit**, and we record the file's
`sha256` so the pass is tied to one exact file. Not the mtime: git does not
preserve file timestamps, so after a fresh clone a timestamp comparison tells us
nothing, and the digest is the only thing that does. A malformed or schema-failing entry is a flat **−2** off
the 100-point MS3 score.

Three things the validator cannot check, and who owns each:

| What | Owner |
|---|---|
| the video link actually plays for a stranger | Anvi opens it signed out (ANV-6), then Victor |
| `desc` describes the software we are actually shipping | Anvi writes it, Victor reads it once |
| `publish` is the value the team agreed (D34: `true`) | all five |

## `MS3Report.pdf`

Assembled by Anvi from the five RPT-IN inputs. One release check touches it:
every repository path the report cites must resolve inside `source.zip`, so a
path named in the report has to be a real tracked file.

## Order, and what blocks what

1. feature PRs merge; `main` green
2. **FREEZE** — Victor tags, posts the SHA
3. Alex records the video from that commit; Anvi puts the URL in `gallery.yaml`
4. Victor builds and verifies `source.zip` (VIC-4) and validates
   `gallery.yaml` (VIC-5), and hands both over with their digests
5. Anvi uploads all three files and adds the other four as group members

Steps 4 and 5 are quick. Everything that can take time is in 1 to 3.
