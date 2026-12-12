class_name Config
extends RefCounted
## All balance and tuning numbers live here. No magic numbers elsewhere.

# --- Pile ---
## Tests in the school year (placeholder, see DESIGN.md open questions).
const PILE_SIZE: int = 500
## Most paper sheets drawn for a pile; a full pile shows this many.
const PILE_MAX_VISIBLE_SHEETS: int = 60

# --- Paper (metres) ---
const PAPER_WIDTH: float = 0.21
const PAPER_LENGTH: float = 0.297
const PAPER_SHEET_THICKNESS: float = 0.004
## Random sideways offset of each sheet, so a pile looks hand-stacked.
const PAPER_JITTER_OFFSET: float = 0.006
## Random twist of each sheet, in degrees.
const PAPER_JITTER_ANGLE_DEG: float = 4.0

# --- Mouse look ---
## Radians of turn per pixel of mouse motion.
const MOUSE_SENSITIVITY: float = 0.0025
## How far the seated player can look down / up, in degrees.
const LOOK_PITCH_MIN_DEG: float = -80.0
const LOOK_PITCH_MAX_DEG: float = 70.0
