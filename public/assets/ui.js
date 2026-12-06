"use strict";

const api = window.lumen;
const board = document.getElementById("board");
const status = document.getElementById("status");
const piece = document.getElementById("piece");
const orientation = document.getElementById("orientation");
const filterColor = document.getElementById("filter-color");
const face = document.getElementById("face");
const tutorial = document.getElementById("tutorial-pick");
const reset = document.getElementById("reset");
const size = 48;
const gutter = 22;

let view;
let selected = { row: 0, col: 0 };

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
  const line = (row1, col1, row2, col2, color) => svg("line", {
    x1: center(col1), y1: center(row1),
    x2: center(col2), y2: center(row2),
    stroke: color, class: "beam",
  });
  if (beam.color === beam.nextColor) {
    return line(beam.row, beam.col, nextRow, nextCol, beam.color);
  }
  const midRow = (beam.row + nextRow) / 2;
  const midCol = (beam.col + nextCol) / 2;
  const group = svg("g");
  group.append(
    line(beam.row, beam.col, midRow, midCol, beam.color),
    line(midRow, midCol, nextRow, nextCol, beam.nextColor),
  );
  return group;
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
  document.getElementById("filter-stock").hidden = view.filterColors.length === 0;
  document.getElementById("one-sided-stock").hidden = !view.hasOneSided;
  document.getElementById("filters").textContent = view.filters;
  document.getElementById("oneSided").textContent = view.oneSided;
  status.textContent = view.message || (view.won ? "You solved the level!" : "");
  status.classList.toggle("won", view.won && !view.message);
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

function startLevel(next) {
  view = next;
  selected = { row: 0, col: 0 };
  loadPieceChoices();
  render();
}

function select(hit) {
  board.querySelector('[tabindex="0"]')?.setAttribute("tabindex", -1);
  hit.setAttribute("tabindex", 0);
  selected = { row: Number(hit.dataset.row), col: Number(hit.dataset.col) };
}

function play(hit) {
  if (view.won || (action() === "place" && !piece.value)) return;
  select(hit);
  const setting = piece.value === "filter" ? filterColor : piece.value === "one-sided" ? face : orientation;
  view = api.act(action(), selected.row, selected.col, piece.value, setting.value);
  render();
}

if (!api || api.loadError) {
  status.textContent = api?.loadError || "The game could not load.";
  reset.disabled = true;
  tutorial.disabled = true;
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
  for (const { key, name } of api.tutorials) tutorial.add(new Option(name, key));
  tutorial.addEventListener("change", () => startLevel(api.tutorial(tutorial.value)));
  reset.addEventListener("click", () => startLevel(api.reset()));
  startLevel(api.reset());
}
