class_name Cfg
extends RefCounted
## Réglages centraux de DUSTKICK. Les valeurs « énergie » viennent de docs/game-design.md (§ 2 bis, § 5, § 7, § 8).

# --- Piste ---
const SLICE_LEN := 8.8          # m par tranche : 6 tranches/s à 190 km/h (cible de défilement)
const LANE_W := 1.6             # m par couloir
const LANES := 15
const ROAD_HALF := 10.4         # bord de la piste roulante (couloirs 1 à 13)
const OFFROAD_LIMIT := 16.5     # limite latérale dure
const CURVE_STEP := 0.0122      # rad de cap par tranche et par unité de courbure (0,7°)
const VIEW_AHEAD := 44          # tranches construites devant le joueur
const VIEW_BEHIND := 4

# --- Caméra (lisibilité avant tout : voir venir les obstacles) ---
const CAM_HEIGHT := 3.4         # m au-dessus de la piste
const CAM_BACK := 7.2           # m derrière le buggy (se rapproche un peu à pleine vitesse)
const CAM_LOOK_AHEAD := 32.0    # m : point visé devant le buggy
const CAM_LOOK_HEIGHT := 0.0
const CAM_FOV_MIN := 56.0       # FOV vertical à l'arrêt
const CAM_FOV_MAX := 70.0       # FOV vertical à pleine vitesse

# --- Buggy « Pebble » ---
const VMAX_HIGH := 52.8         # 190 km/h, rapport long
const VMAX_LOW := 30.6          # 110 km/h, rapport court
const ACC_LOW := 12.0           # 0-100 en 2,5 s
const ACC_HIGH := 6.5
const BRAKE := 26.0
const COAST := 2.0
const OVERSPEED_DECEL := 16.0
const OFFROAD_FACTOR := 0.6     # vitesse max hors piste
const STEER_SPEED := 14.0       # m/s latéraux à pleine vitesse
const CENTRIFUGAL := 0.00105
const GRAVITY := 24.0
const HALF_W := 0.95
const HALF_W_TWO := 0.55        # sur deux roues : plus étroit
const HALF_L := 1.3
const CRASH_TIME := 1.1         # perte de temps max sur un choc (< 1,5 s)
const TWO_WHEELS_TIME := 1.6
const BOUNCE_SPEED_KEEP := 0.85

# --- Chrono et score ---
const START_TIME := 60.0
const PENNANT_POINTS := 100
const RAINBOW_POINTS := 1000
const ARCH_POINTS := 500
const MAX_MULT := 5
const LEG_BONUS := [1500, 2500, 4000, 6000]
const FINISH_BONUS := 10000
const TIME_LEFT_POINTS := 300
const SQUEEZE_POINTS := 250
const JUMP_POINTS_PER_TENTH := 50
const HOURGLASS_SECONDS := 3.0

const PENNANT_COLORS := ["red", "yellow", "green", "blue", "violet"]
const COLORS := {
	"red": Color(1.0, 0.22, 0.25),
	"yellow": Color(1.0, 0.85, 0.15),
	"green": Color(0.25, 0.9, 0.35),
	"blue": Color(0.2, 0.55, 1.0),
	"violet": Color(0.7, 0.3, 1.0),
}

## Catégories de collision. hw = demi-largeur (m), span = couloirs occupés.
const KINDS := {
	"pennant": {"cat": "pickup", "hw": 0.9, "span": 1},
	"hourglass": {"cat": "pickup", "hw": 0.9, "span": 1},
	"rock": {"cat": "hazard", "hw": 0.75, "span": 1},
	"crate": {"cat": "hazard", "hw": 0.7, "span": 1},
	"wall_wide": {"cat": "hazard", "hw": 2.3, "span": 3},
	"boat_wide": {"cat": "hazard", "hw": 2.3, "span": 3},
	"ramp": {"cat": "ramp", "hw": 2.3, "span": 3},
	"log": {"cat": "log", "hw": 10.4, "span": 11},
	"bump": {"cat": "bump", "hw": 0.6, "span": 1},
	"arch": {"cat": "arch", "hw": 3.2, "span": 5},
	"post": {"cat": "edge", "hw": 0.25, "span": 1},
	"palm": {"cat": "edge", "hw": 0.7, "span": 1},
	"hut": {"cat": "edge", "hw": 0.9, "span": 1},
	"rocks_deco": {"cat": "edge", "hw": 0.8, "span": 1},
	"banner_start": {"cat": "banner", "hw": 0.0, "span": 1},
	"banner_checkpoint": {"cat": "banner", "hw": 0.0, "span": 1},
	"banner_finish": {"cat": "banner", "hw": 0.0, "span": 1},
}


static func lane_x(lane: float) -> float:
	return (lane - 7.0) * LANE_W


## Centre latéral d'un objet qui commence au couloir `lane` et en occupe `span`.
static func object_x(lane: int, span: int) -> float:
	return lane_x(lane + (span - 1) * 0.5)
