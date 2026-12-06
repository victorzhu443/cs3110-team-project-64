"use strict";

const api = window.lumen;
const board = document.getElementById("board");
const status = document.getElementById("status");
const piece = document.getElementById("piece");
const orientation = document.getElementById("orientation");
const hint = document.getElementById("hint");
const reset = document.getElementById("reset");
const generator = document.getElementById("generator");
const seed = document.getElementById("seed");
const difficulty = document.getElementById("difficulty");
const tutorial = document.getElementById("return-to-tutorial");
const progressStatus = document.getElementById("progress-status");
const progressKey = "lumen-progress-v1";
const size = 48;
const gutter = 22;

let view;
let selected = { row: 0, col: 0 };
let storageAvailable = true;

const angles = { "-": 0, "/": -45, "|": 90, "\\": 45 };
const directions = { N: -90, NE: -45, E: 0, SE: 45, S: 90, SW: 135, W: 180, NW: 225 };
const arrows = {
  ArrowUp: [-1, 0], ArrowRight: [0, 1], ArrowDown: [1, 0], ArrowLeft: [0, -1],
};

function svg(tag, attributes = {}) {
  const element = document.createElementNS("http://www.w3.org/2000/svg", tag);
  for (const [name, value] of Object.entries(attributes)) {
    element.setAttribute(name, value);
  }
  return element;
}

function center(index) {
  return gutter + (index + 0.5) * size;
}

function cellRect(cell, className) {
  return svg("rect", {
    x: gutter + cell.col * size,
    y: gutter + cell.row * size,
    width: size,
    height: size,
    class: className,
  });
}

function drawBeam(beam) {
  let { nextRow, nextCol } = beam;
  if (nextRow < 0 || nextRow >= view.rows || nextCol < 0 || nextCol >= view.cols) {
    nextRow = (beam.row + nextRow) / 2;
    nextCol = (beam.col + nextCol) / 2;
  }
  return svg("line", {
    x1: center(beam.col), y1: center(beam.row),
    x2: center(nextCol), y2: center(nextRow),
    stroke: beam.color, class: "beam",
  });
}

function drawPiece(cell) {
  const x = center(cell.col);
  const y = center(cell.row);

  switch (cell.kind) {
    case "wall":
      return cellRect(cell, "wall");
    case "source": {
      const source = svg("g", { transform: `translate(${x} ${y}) rotate(${directions[cell.direction]})` });
      source.append(
        svg("circle", { r: 11, class: "source-body", stroke: cell.color }),
        svg("path", { d: "M-4 -4 L4 0 L-4 4 Z", fill: cell.color, class: "source-arrow" }),
      );
      return source;
    }
    case "target":
      return svg("circle", {
        cx: x, cy: y, r: 10, stroke: cell.color,
        fill: cell.lit ? cell.color : "var(--grid)",
        class: cell.lit ? "target lit" : "target",
      });
    case "mirror":
    case "splitter":
      return svg("line", {
        x1: x - 15, y1: y, x2: x + 15, y2: y,
        transform: `rotate(${angles[cell.orientation]} ${x} ${y})`,
        class: cell.kind,
      });
    case "other":
      return svg("rect", {
        x: x - 8, y: y - 8, width: 16, height: 16, rx: 3,
        class: "piece-placeholder",
      });
    default:
      return null;
  }
}

function drawLabels() {
  const labels = svg("g", { class: "coordinates", "aria-hidden": "true" });
  for (let col = 0; col < view.cols; col += 1) {
    const label = svg("text", { x: center(col), y: 14 });
    label.textContent = col;
    labels.append(label);
  }
  for (let row = 0; row < view.rows; row += 1) {
    const label = svg("text", { x: 10, y: center(row) + 4 });
    label.textContent = row;
    labels.append(label);
  }
  return labels;
}

function hitArea(cell) {
  const hit = cellRect(cell, "cell-hit");
  hit.dataset.row = cell.row;
  hit.dataset.col = cell.col;
  hit.setAttribute("role", "button");
  hit.setAttribute("aria-label", `Row ${cell.row}, column ${cell.col}. ${cell.label}.`);
  hit.setAttribute("tabindex", cell.row === selected.row && cell.col === selected.col ? 0 : -1);
  hit.setAttribute("aria-disabled", String(view.won));
  return hit;
}

function render() {
  const keepFocus = board.contains(document.activeElement);
  board.setAttribute("viewBox", `0 0 ${gutter + view.cols * size} ${gutter + view.rows * size}`);
  const base = svg("g", { "aria-hidden": "true" });
  const beams = svg("g", { "aria-hidden": "true" });
  const pieces = svg("g", { "aria-hidden": "true" });
  const hits = svg("g");

  for (const cell of view.cells) {
    base.append(cellRect(cell, "grid-cell"));
    const symbol = drawPiece(cell);
    if (symbol) pieces.append(symbol);
    hits.append(hitArea(cell));
  }
  for (const beam of view.beams) beams.append(drawBeam(beam));
  board.replaceChildren(drawLabels(), base, beams, pieces, hits);
  if (keepFocus) board.querySelector('[tabindex="0"]')?.focus();

  document.getElementById("level-name").textContent = view.name;
  for (const field of ["mirrors", "splitters", "moves"]) {
    document.getElementById(field).textContent = view[field];
  }
  status.textContent = view.message || (view.won ? "You solved the level!" : "");
  status.classList.toggle("won", view.won && !view.message);
  hint.disabled = view.won;
  document.getElementById("hints-used").textContent = view.hintsUsed;
  document.getElementById("dead-end").hidden = !view.deadEnd;
  document.getElementById("best-hints").textContent = view.bestHints ?? "";
  document.getElementById("best-record").hidden = view.bestMoves === null;
  document.getElementById("best-moves").textContent = view.bestMoves ?? "";
}

function action() {
  return document.querySelector('input[name="action"]:checked').value;
}

function updateControls() {
  piece.disabled = orientation.disabled = action() !== "place";
}

function select(hit) {
  board.querySelector('[tabindex="0"]')?.setAttribute("tabindex", -1);
  hit.setAttribute("tabindex", 0);
  selected = { row: Number(hit.dataset.row), col: Number(hit.dataset.col) };
}

function play(hit) {
  if (view.won) return;
  readProgress();
  select(hit);
  view = api.act(action(), selected.row, selected.col, piece.value, orientation.value);
  if (view.won) writeProgress();
  render();
}

function readProgress() {
  if (!storageAvailable) return;
  try {
    const saved = window.localStorage.getItem(progressKey);
    if (saved === null || api.loadProgress(saved)) return;
  } catch {
    // Browsers can deny storage access for local files.
  }
  storageAvailable = false;
  progressStatus.textContent = "Saved progress could not be read.";
}

function writeProgress() {
  if (!storageAvailable) return;
  try {
    window.localStorage.setItem(progressKey, api.saveProgress());
  } catch {
    storageAvailable = false;
    progressStatus.textContent = "Progress could not be saved.";
  }
}

function showLevel(next) {
  view = next;
  selected = { row: 0, col: 0 };
  render();
}

if (!api || api.loadError) {
  status.textContent = api?.loadError || "The game could not load.";
  reset.disabled = true;
  hint.disabled = true;
  for (const control of generator.elements) control.disabled = true;
} else {
  board.addEventListener("click", (event) => {
    const hit = event.target.closest(".cell-hit");
    if (hit) play(hit);
  });
  board.addEventListener("keydown", (event) => {
    const hit = event.target.closest(".cell-hit");
    if (!hit) return;
    if (event.key === "Enter" || event.key === " ") {
      event.preventDefault();
      play(hit);
    } else if (Object.hasOwn(arrows, event.key)) {
      event.preventDefault();
      const [dr, dc] = arrows[event.key];
      const row = Number(hit.dataset.row) + dr;
      const col = Number(hit.dataset.col) + dc;
      const next = board.querySelector(`[data-row="${row}"][data-col="${col}"]`);
      if (next) {
        select(next);
        next.focus();
      }
    }
  });
  document.querySelectorAll('input[name="action"]').forEach((input) => {
    input.addEventListener("change", updateControls);
  });
  for (const name of api.difficulties) difficulty.add(new Option(name, name));
  generator.addEventListener("submit", (event) => {
    event.preventDefault();
    const next = api.generate(seed.value, difficulty.value);
    if (next.message) {
      view = next;
      render();
    } else {
      showLevel(next);
    }
  });
  tutorial.addEventListener("click", () => showLevel(api.tutorial("tutorial01")));
  hint.addEventListener("click", () => {
    view = api.hint();
    render();
  });
  reset.addEventListener("click", () => showLevel(api.reset()));
  readProgress();
  view = api.reset();
  updateControls();
  render();
}
