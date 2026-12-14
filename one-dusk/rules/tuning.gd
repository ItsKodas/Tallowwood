class_name Tuning
extends RefCounted

const TASTES := ["sweet", "sharp", "savoury", "rich", "bitter"]

# Crates: points in TASTES order are totals for the crate.
const CRATE_PORTIONS := 8
const STOCK_KG := {"beef": 4.0, "chicken": 3.0, "cheese": 2.0, "bread": 2.0, "pickle": 2.0}
const STOCK_POINTS := {
	"beef": [0.0, 0.0, 8.0, 8.0, 0.0],
	"chicken": [0.0, 0.0, 8.0, 0.0, 0.0],
	"cheese": [0.0, 0.0, 4.0, 10.0, 0.0],
	"bread": [2.0, 0.0, 2.0, 0.0, 0.0],
	"pickle": [2.0, 8.0, 0.0, 0.0, 0.0],
}
const TOMATO_KG := {"hill": 4.0, "creek": 8.0}
const TOMATO_SWEET := [6.0, 9.0, 10.0, 12.0, 14.0]
const TOMATO_SHARP := [14.0, 12.0, 10.0, 8.0, 6.0]
const TOMATO_SAVOURY := 4.0
const RIPENESS_MIN := 1
const RIPENESS_MAX := 5

const HILL_BED_CRATES := 2
const CREEK_BED_CRATES := 4

# Each morning (food is thrown out after two days; wood and planks are kept).
const MORNING_BEEF := 1
const MORNING_CHICKEN := 1
const MORNING_CHEESE := 1
const MORNING_BREAD := 2
const MORNING_DRY_GUM := 12
const MORNING_DRY_PINE := 8
const MORNING_GREEN_GUM := 4
const MORNING_PLANKS := 8
const START_PICKLE := 1
const PICKLE_CROCK_DAY := 3
const PICKLE_CROCK_CRATES := 1
const YARD_BOSS_CARRIES := 2
const BUILDER_CARRIES := 3

const START_MONEY := 40
const EXTRA_PLANKS := 4
const EXTRA_PLANKS_COST := 12

# Fire.
const FIRE_SECONDS_PER_KG := {"flame": 15.0, "coals": 25.0, "smoke": 40.0}
const MIN_KG := 2.0
const SHARP_LOST_PER_KG := 1.0
const BURN_SECONDS := 20.0
const SMOKE_BITTER_SECONDS := 20.0
const LID_REHEAT_SECONDS := 10.0
const HOT_SECONDS := 120.0
const HOT_MIN_LIT_SECONDS := 10.0
const FINE_COOKS_TIMES := 2.0
const CHUNKY_HOT_SECONDS := 240.0

const LAID_FIRE_LOGS := 4
const LAID_FIRE_SECONDS := {"coals": 120.0, "flame": 90.0, "smoke": 160.0}
const EVERYDAY_LOG_SECONDS := 45.0

# Strength comparisons forgive tiny float drift from many small cook steps.
const TOLERANCE := 0.001

# Wants.
const BITTER_PRESENT := 0.5
const SMOKY_BITTER := 2.0
const HEARTY_SAVOURY := 4.0
const HEARTY_RICH := 3.0
const MILD_SWEET := 4.0
const MILD_RICH := 3.0
const MILD_SAVOURY_UNDER := 4.0
const LIGHT_JUICY_KG := 5.0
const LIGHT_SHARP := 2.0
const LIGHT_MAX_TASTE := 4.0
const LIGHT_REFUSES_RICH := 3.0

# Flaws.
const HEAVY_RICH := 3.0
const HEAVY_SHARP_FRACTION := 0.5
const HARSH_BITTER := 2.0
const HARSH_SWEET_FACTOR := 1.75
const WATERY_BELOW := 3.0

# Pay.
const PAY_HIT := 16
const PAY_MISS := 4
const PAY_REFUSED := 0

# Words for taste strength.
const WORD_A_BIT := 1.0
const WORD_QUITE := 2.5
const WORD_VERY := 4.5

# Days and clock.
const LAST_DAY := 3
const PRACTICE_SECONDS := 300.0
const PREP_SECONDS := 150.0
const DUSK_SECONDS := 240.0
const ARRIVAL_SECONDS := 170.0
const ROAD_WAIT_SECONDS := 40.0
const LEAVE_AFTER_SECONDS := 45.0
const DINER_WAIT_SECONDS := 90.0

# The evening's log. Going this long without doing anything counts as waiting around.
const IDLE_SECONDS := 30.0

# Yard and builds.
const YARD_SQUARES := 8
const BENCH_PLANKS := 4
const BENCH_SEATS := 3
const BENCH_EXTRA_WAIT_SECONDS := 30.0
const PARKING_PLANKS := 8
const PARKING_SQUARES := 3

# The kitchen's smaller rules.
const LAID_FIRE_WOOD := {
	"coals": {"dry_gum": 4},
	"flame": {"dry_pine": 4},
	"smoke": {"dry_pine": 2, "green_gum": 2},
}
const LABEL_LETTERS := 24
const STIR_SECONDS := 10.0
const FOOD_KEEPS_EXTRA_DAYS := 1
const PICKLE_GOOD_UNTIL_DAY := 999
const BOARD_DISHES := 2
const STEP_SECONDS := 0.25

# The yard's smaller rules.
const MIN_CROWD_PLAYERS := 2
const MAX_CROWD_PLAYERS := 6
const SIGN_ARRIVES_SECONDS := 100.0
const SIGN_DINERS := 2
const BELL_HOLD_SECONDS := 60.0
const BELL_WAIT_SECONDS := 60.0
const PLATE_PARTS := 3
const BONUS_EVENING := 2
const BONUS_DAY := 4

# The map and building.
const GRID_WIDTH := 24
const GRID_HEIGHT := 16
const PARKING_DAYS := 4
const PATCH_PAY := 10
const LOOSE_BOARD_EXTRA_SECONDS := 40.0
const LOOSE_BOARDS := 4
const SMALL_CREW_LOOSE_BOARDS := 2
const FULL_CREW_FROM := 4

# Who does what, by crew size. "+" joins jobs.
const BADGES_BY_CREW := {
	2: ["grower+fire+builder", "cook+yard_boss"],
	3: ["grower+fire+builder", "cook+fire+builder", "yard_boss+fire+builder"],
	4: ["grower", "cook", "fire+builder", "yard_boss"],
	5: ["grower", "cook", "fire", "builder", "yard_boss"],
	6: ["grower", "cook", "fire", "builder", "yard_boss", "builder"],
}
