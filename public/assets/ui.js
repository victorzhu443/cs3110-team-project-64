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
const tutorial = document.getElementById("tutorial-pick");
const filterColor = document.getElementById("filter-color");
const face = document.getElementById("face");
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
    case "filter":
      return svg("rect", {
        x: x - 11, y: y - 11, width: 22, height: 22, rx: 4,
        fill: cell.color, "fill-opacity": 0.35,
        stroke: cell.color === "#000000" ? "#b7c5d1" : cell.color, class: "filter",
      });
    case "one-sided": {
      const mirror = svg("g", {
        class: "one-sided",
        transform: `translate(${x} ${y}) rotate(${directions[cell.direction]})`,
      });
      mirror.append(
        svg("line", { x1: -3, y1: -15, x2: -3, y2: 15, class: "mirror-back" }),
        svg("line", { x1: 3, y1: -15, x2: 3, y2: 15, class: "mirror-front" }),
      );
      return mirror;
    }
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
  document.getElementById("mirror-stock").hidden = !view.hasMirrors;
  document.getElementById("splitter-stock").hidden = !view.hasSplitters;
  document.getElementById("filter-stock").hidden = view.filterColors.length === 0;
  document.getElementById("one-sided-stock").hidden = !view.hasOneSided;
  document.getElementById("filters").textContent = view.filters;
  document.getElementById("oneSided").textContent = view.oneSided;
  status.textContent = view.message || (view.won ? "You solved the level!" : "");
  status.classList.toggle("won", view.won && !view.message);
  hint.disabled = view.won;
  document.getElementById("hints-used").textContent = view.hintsUsed;
  document.getElementById("best-hints").textContent = view.bestHints ?? "";
  document.getElementById("best-record").hidden = view.bestMoves === null;
  document.getElementById("best-moves").textContent = view.bestMoves ?? "";
}

function action() {
  return document.querySelector('input[name="action"]:checked').value;
}

function updateControls() {
  const placing = action() === "place" && piece.value !== "";
  piece.disabled = !placing;
  for (const [control, relevant] of [
    [orientation, piece.value === "mirror" || piece.value === "splitter"],
    [filterColor, piece.value === "filter"],
    [face, piece.value === "one-sided"],
  ]) {
    control.hidden = document.querySelector(`label[for="${control.id}"]`).hidden = !relevant;
    control.disabled = !placing || !relevant;
  }
}

function loadPieceChoices() {
  const available = {
    mirror: view.hasMirrors,
    splitter: view.hasSplitters,
    filter: view.filterColors.length > 0,
    "one-sided": view.hasOneSided,
  };
  for (const option of piece.options) {
    option.hidden = option.disabled = !available[option.value];
  }
  if (!available[piece.value]) {
    const first = Array.from(piece.options).find((option) => !option.disabled);
    piece.value = first?.value ?? "";
  }
  filterColor.replaceChildren(...view.filterColors.map((color) => new Option(color, color)));
  updateControls();
}

function select(hit) {
  board.querySelector('[tabindex="0"]')?.setAttribute("tabindex", -1);
  hit.setAttribute("tabindex", 0);
  selected = { row: Number(hit.dataset.row), col: Number(hit.dataset.col) };
}

function play(hit) {
  if (view.won || (action() === "place" && !piece.value)) return;
  readProgress();
  select(hit);
  const setting = piece.value === "filter" ? filterColor : piece.value === "one-sided" ? face : orientation;
  view = api.act(action(), selected.row, selected.col, piece.value, setting.value);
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
  // A new board has nothing placed, so start every level on Place.
  document.querySelector('input[name="action"][value="place"]').checked = true;
  loadPieceChoices();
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
  piece.addEventListener("change", updateControls);
  tutorial.add(new Option("Choose a tutorial", ""));
  tutorial.options[0].disabled = true;
  for (const { key, name } of api.tutorials) tutorial.add(new Option(name, key));
  tutorial.value = "tutorial01";
  for (const name of api.difficulties) difficulty.add(new Option(name, name));
  generator.addEventListener("submit", (event) => {
    event.preventDefault();
    const next = api.generate(seed.value, difficulty.value);
    if (next.message) {
      view = next;
      render();
    } else {
      tutorial.value = "";
      showLevel(next);
    }
  });
  tutorial.addEventListener("change", () => showLevel(api.tutorial(tutorial.value)));
  hint.addEventListener("click", () => {
    view = api.hint();
    render();
  });
  reset.addEventListener("click", () => showLevel(api.reset()));
  readProgress();
  showLevel(api.reset());
}
