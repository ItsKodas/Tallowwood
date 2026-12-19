# Phone and Backpack on One Screen Implementation Plan

> **Rolled back, 19 December 2026.** The owner tried it and asked for the pairing to be undone: Tab (or P) now opens the
> phone alone and I opens the backpack screen as before. Only the phone's bottom bar (Task 1: back arrow, home button,
> Close) was kept. This file stays as the record of what was tried.

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Tab opens one screen with a narrow column (me and my backpack) on the left and the upright phone on its right; the
phone gets a real bottom bar (back arrow, home button, Close); the column hides while the phone is sideways.

**Architecture:** A new `PocketPanel` (a plain `Control`, not a container) holds the existing `CharacterPanel`, reshaped into
a narrow column, and the existing `PhonePanel`, and places both by hand so the phone's own turn animation (rotation and
scale) is never reset. `Main.panel` becomes a `Control`; every `panel is PhonePanel` check goes through a `_phone()` helper.

**Tech Stack:** Godot 4.8, GDScript. Tests: `godot_console --headless --path game -s tests/run.gd -- tests/<file>.gd`.

**Spec:** `docs/superpowers/specs/2026-12-19-phone-and-backpack-design.md` (approved by the owner 19 Dec 2026). Read it
first: its "Found by the checks and settled" section holds decisions this plan relies on.

## Global Constraints

- All words through `Chunky`/`Brush` pixel text. No new words except "Close" (already used).
- Keys come from `Keys`: "backpack" (Tab, I), "phone" (P). Key caps via `Keys.part("backpack")` / `Keys.part("phone")`.
  Never `KEY_*` constants in game code (a test scans for it).
- Nothing new is saved or sent between PCs.
- The smallest window is 1090 x 617 (`SMALLEST` in the tests); the screen fits above the hotbar there with the biggest
  backpack (`hiking_pack`, 16 slots).
- Test isolation: every test run uses the temporary, uncommitted `game/override.cfg` already in the worktree (own user
  folder, no file logging, no focus). Run every Godot command under `timeout`. Never commit `override.cfg`.
- Never turn the camera in tests. Test windows: `--position 4640,90`.

## Review Focus

1. The phone turning sideways inside `PocketPanel`: no flicker, no reset rotation, glass hidden until it's still (seen in a
   game window, not only in tests).
2. A stack mid-drag from the backpack grid when the phone turns sideways (e.g. tapping Storage on the home screen): the
   drag settles home, nothing is lost, and the grid is no longer a target.
3. The biggest UI size setting at 1090 x 617: the screen still fits above the hotbar (Task 3 test covers it).
4. A joined client opening Set up on storage, and Contacts after a chat: the same screen opens at that app.
5. The Storage app's map keys (WASD looks round the map) while sideways, and given back when the phone goes upright or the
   screen closes.

---

### Task 1: The phone's bottom bar and Back

**Files:**
- Modify: `game/view/panels/phone/phone_panel.gd` (replace `_close`; add `go_back`, `go_home`, the bar, two small drawn
  buttons; change `head`)
- Modify: `game/view/panels/phone/business_app.gd`, `contacts_app.gd`, `delivery_app.gd`, `parking_app.gd` (callers of
  `head`), `storage_app.gd` (its tab row's Back and the row's height, around lines 125-140)
- Test: `game/tests/test_phone_screens.gd`

**Interfaces:**
- Produces: `PhonePanel.go_back() -> void`, `PhonePanel.go_home() -> void`, `PhonePanel.back_button: BaseButton`,
  `PhonePanel.home_button: BaseButton`, `PhonePanel.close_button: ChunkyButton`, `static func head(title: String) -> Control`.
  `closed` stays the signal Close emits.

- [ ] **Step 1: Write the failing tests** in `tests/test_phone_screens.gd`, using its existing `in_session`, `shown`,
  `turned`, `leave_session` helpers:

```gdscript
func test_back_goes_up_one_screen(t):
	in_session()
	var phone: PhonePanel = await shown(PhonePanel.new(PhonePanel.DELIVERY))
	phone.delivery().show_one(Pages.BUSINESSES.keys()[0])
	phone.go_back()
	t.eq([phone.app, phone.delivery().from], [PhonePanel.DELIVERY, ""], "back to the delivery list")
	phone.go_back()
	t.eq(phone.app, PhonePanel.HOME, "then home")
	phone.free()
	leave_session()

func test_back_on_home_does_nothing_and_is_faded(t):
	# phone on HOME: go_back() leaves app == HOME; back_button.disabled == true.
	# After show_app(BUSINESS): back_button.disabled == false.

func test_home_goes_home_from_any_app(t):
	# For every app in PhonePanel.APPS: show_app(it); go_home(); app == HOME and not is_sideways after turned().

func test_no_back_at_the_top(t):
	# For every app: no ChunkyButton anywhere under the phone whose parts include {"words": "Back"}.

func test_close_names_the_backpack_key(t):
	# close_button.parts == [{"words": "Close"}, Keys.part("backpack")]; pressing it emits closed once.
```

  (No existing test presses an app's top Back, so none need changing for that.)

- [ ] **Step 2: Run them and see them fail**

Run: `timeout 300 godot_console --headless --path . -s tests/run.gd -- tests/test_phone_screens.gd` (from `game/`)
Expected: the five new tests FAIL (no `go_back`, `back_button` …).

- [ ] **Step 3: Implement**

- The bar replaces `_close` in `_body`: back arrow on the left, a round home button centred under the screen, Close on the
  right. Upright it runs across under the screen; sideways it runs down the right side, as `_close` does now
  (`_lay_out`), top to bottom: back, home, Close. The arrow keeps pointing left when sideways. Every place that used
  `_close` (`_lay_out`'s size flags loop, `_show_turn`'s fade loop) uses the bar instead.
- `back_button` and `home_button` are small `BaseButton`s drawn with `Brush` in the style of `Slot`/`AppTile`: a ring for
  home, a left arrow for back, `ChunkyButton.LIT` when hovered, `focus_mode = FOCUS_NONE`, tooltips "Back" and "Home".
  `back_button.disabled` (drawn faded) while `app == HOME`.
- `go_back()`: if the shown app `has_method("go_back")` call it (Contacts and Delivery step up their own pages and emit
  `back` from their first page); otherwise `show_app(HOME)` unless already there. `go_home()`: `show_app(HOME)`.
- `head(title)` drops its Back button; the six callers pass only the title. Storage's tab row loses its Back; the row's
  height comes from the first tab instead.

- [ ] **Step 4: Run the phone tests and the apps' tests; they pass**

Run (each under `timeout 300`): `tests/test_phone_screens.gd`, `tests/test_storage_app.gd`, `tests/test_storage_map.gd`,
`tests/test_zones_tab.gd`, `tests/test_business_jobs.gd`, `tests/test_short_note_screens.gd`, `tests/test_key_caps.gd`.
Expected: all pass.

- [ ] **Step 5: Commit** — `git commit -m "Phone: a back arrow, a home button and Close along the bottom; no Back at the top of apps"`

---

### Task 2: The backpack screen as a narrow column

**Files:**
- Modify: `game/view/panels/character_panel.gd`
- Test: `game/tests/test_backpack_screen.gd`

**Interfaces:**
- Produces (unchanged names, used by Task 3): `CharacterPanel.pack_row: SlotRow`, `CharacterPanel.back_slot: WearSlot`,
  `signal crafting_pressed`. New: `const ME := Vector2(78.0, 200.0)`, `const PACK_ROWS := 4`.
- `signal closed` and its Close button stay for now, in their own row under the title; Task 3 removes them.

- [ ] **Step 1: Write the failing tests** in `tests/test_backpack_screen.gd` (its `_start`, `_tell`, `_frames`, `_end`
  helpers):

```gdscript
func test_the_column_is_narrow(t):
	# open_character(); the panel's minimum width is no more than the wider of pack_row and the worn row, plus the
	# panel's own padding on both sides (ChunkyPanel margin), plus 1.

func test_worn_boxes_in_one_row_under_me(t):
	# The four clothes WearSlots and back_slot share one global y, and that y is below the portrait's bottom.
	# Order left to right: Hat, Shirt, Pants, Boots, Backpack.

func test_a_bigger_backpack_moves_nothing(t):
	# Small backpack (day_pack, 8 slots) open; note pack_row global rect and the panel's size.
	# Swap to hiking_pack (16 slots) through land.set_person + _tell; after 3 frames the panel's size and pack_row's
	# position are the same.
```

- [ ] **Step 2: Run and see them fail**

Run: `timeout 300 godot_console --headless --path . -s tests/run.gd -- tests/test_backpack_screen.gd`
Expected: the three new tests FAIL.

- [ ] **Step 3: Implement** the column, top to bottom: `title` (the backpack's name and fill), the portrait (`ME`, still
  turnable), one row of the four clothes boxes and `back_slot`, `pack_row` (4 across, its height always `PACK_ROWS` rows),
  the hint (wrapped to the column's width), Crafting. Make the clothes boxes smaller (`WearSlot.cells`) if the row would
  be much wider than the grid. The column's width is fixed to the wider of the grid and the worn row: the title trims
  (`can_trim`) rather than widening it, so a longer backpack name never moves anything. Close moves to its own row
  under the title (Task 3 removes it).

- [ ] **Step 4: Run** `tests/test_backpack_screen.gd`. Expected: all pass, `test_fits_the_smallest_window` included.

- [ ] **Step 5: Commit** — `git commit -m "Backpack screen: a narrow column, the worn boxes in a row under me, room kept for the biggest backpack"`

---

### Task 3: The pocket screen: both together, opened by Tab, P and everything that opened the phone

**Files:**
- Create: `game/view/panels/pocket_panel.gd`
- Modify: `game/view/main.gd` (`var panel`, `toggle_phone`, `_set_up`, `_storage_map`, `toggle_character`,
  `open_character`, `_send_across`, the hotbar's `quick_clicked`, `close_panel`, `_place_panel`, `_keep_storage_map`, and
  each `panel is PhonePanel` / `panel is CharacterPanel`)
- Modify: `game/view/around/around.gd` (news beside the screen, line ~292)
- Modify: `game/CHANGELOG.md` (the unreleased section: one line)
- Test: create `game/tests/test_pocket.gd`; update the tests that reach `main.panel` as a phone or backpack screen
  (`test_backpack_screen`, `test_phone_screens`, `test_news`, `test_storage_app`, `test_storage_map`, `test_zones_tab`,
  `test_business_jobs`, `test_short_note_screens`, `test_key_caps`, `test_key_actions`, `test_storage_marks`): change only
  how they find the phone or column (`main.panel.phone`, `main.panel.column`), never what they expect.

**Interfaces:**
- Consumes: Task 1's `PhonePanel.go_back/go_home/close_button`; Task 2's `CharacterPanel.pack_row/back_slot/crafting_pressed`.
- Produces:
  - `class_name PocketPanel extends Control` with `signal closed`, `var column: CharacterPanel`, `var phone: PhonePanel`,
    `func _init(folks: Folks, open_on: String)`, `func place(room: Rect2, sideways_top: float) -> void`,
    `func is_sideways() -> bool`, `func pack_shows() -> bool` (true only once the phone is upright and still:
    `not phone.is_sideways and phone._turned >= 1.0`, so the column never pops in beside a turning phone),
    `func shown_rect() -> Rect2` (the union of what's visible), `func refresh() -> void` (refreshes both:
    `main.gd` calls `panel.refresh()` on many changes, ~line 809).
  - `place()` calls `reset_size()` on both parts, positions them, then sets the pocket's own `position` and `size` to
    `shown_rect()`, so `main.panel.get_global_rect()` (used by `around.gd` and several tests) still means "what's on
    screen".
  - In `Main`: `var panel: Control`; `func _phone() -> PhonePanel` (the pocket's phone, or null);
    `func open_pocket(app: String) -> void`; `toggle_phone(app := "")` and `toggle_character(sits := true)` and
    `open_character()` keep their names and callers.

- [ ] **Step 1: Write the failing tests** in `tests/test_pocket.gd` (copy `_start`/`_end`/`_tell`/`_frames` from
  `test_backpack_screen.gd`; send keys through `main._unhandled_input` with an `InputEventKey` so `Keys` actions fire).
  `PhonePanel.last_app` is static: every test sets it to `PhonePanel.HOME` before opening anything.
  In `test_backpack_screen.gd`'s `test_fits_the_smallest_window`, the pocket is checked with `shown_rect()` and the
  CraftPanel branch keeps `get_global_rect()`.

```gdscript
func test_the_column_waits_for_the_turn(t):
	# Open on STORAGE; phone.go_home(); on the very next frame pack_shows() is false and column not visible;
	# after the turn (0.25 s of frames) both are true.

func test_tab_closes_it_sideways_too(t):
	# Open on STORAGE (P then show_app); Tab: panel == null.

func test_tab_opens_both_upright(t):
	# Tab: main.panel is PocketPanel; column.visible; not is_sideways(); phone.app == PhonePanel.last_app (an upright one).
	# The column's right edge is left of the phone's left edge, and their global tops are equal (± 1).
	# Tab again: panel == null.

func test_tab_after_storage_opens_home(t):
	# P, phone.show_app(STORAGE), Tab (closes). Tab: phone.app == HOME, column.visible.

func test_p_comes_back_where_i_left_it(t):
	# P, show_app(STORAGE), P (closes), P: phone.app == STORAGE, is_sideways(), column not visible.
	# The HUD's Phone button (hud.pages_pressed.emit()) does the same as P.

func test_going_home_brings_the_column_back(t):
	# Open on STORAGE: pack_shows() false, drag.targets has no "pack" or "back".
	# phone.go_home(); after the turn: pack_shows() true, drag.targets has "pack" and "back".

func test_shift_click_with_the_column_hidden(t):
	# Open on STORAGE; hud.bar.quick_clicked.emit(0): no carry_send asked (land.state.people[SAM].pack unchanged),
	# and the hotbar slot is picked as a plain click would (main.hands.slot == 0).

func test_close_and_esc_close_everything(t):
	# phone.close_button.pressed.emit(): panel == null. Open again; KEY_ESCAPE through main._unhandled_input, as the
	# existing panel tests do: panel == null.

func test_set_up_opens_storage_on_the_pocket(t):
	# A crate built and finished; main._set_up(id): panel is PocketPanel, phone.app == STORAGE, the crate picked.

func test_fits_the_smallest_window(t):
	# hiking_pack with 16 stacks; for 1280x720 and SMALLEST, and for UiSize steps 0 and the most steps that window
	# allows (see view/screen/ui_size.gd and how test_controls_page.gd steps it):
	# Tab; shown_rect() inside Rect2(0, 0, viewport width, hud.top_of_bar()); show_app(STORAGE); after the turn,
	# shown_rect() inside the same and below hud.corner().end.y.

func test_picking_a_post_closes_it(t):
	# Open on BUSINESS; phone.pick.emit("Ali"): panel == null and main._picking_post == "Ali".
```

- [ ] **Step 2: Run and see them fail**

Run: `timeout 300 godot_console --headless --path . -s tests/run.gd -- tests/test_pocket.gd`
Expected: FAIL (`PocketPanel` not found).

- [ ] **Step 3: Implement**
  - `PocketPanel`: `mouse_filter = MOUSE_FILTER_IGNORE`.
    Children `column` and `phone` are placed by hand in `place()`, never by a `Container`. Upright: side by side, a gap
    of 16, tops level, the pair centred in `room`. Sideways: `column.visible = false`; the phone gets
    `phone.room = room.size - Vector2.ONE * Hud.MARGIN` and sits as the sideways phone does today (centred, below
    `sideways_top`). Re-emit `phone.closed` and `phone.pick` as its own; `column.crafting_pressed` goes to
    `Main.open_crafting`.
  - `Main`: `var panel: Control` and `func _open(with: Control)`. `toggle_character`: if `panel is PocketPanel`, close it
    (upright or sideways); otherwise open the pocket on `PhonePanel.last_app` if that is upright, else on `HOME`. The
    `sits` path (F beside a seat) is unchanged. `toggle_phone(app)`: as today but on the pocket (`last_app` when `app == ""`). Every old
    `panel is PhonePanel` uses `_phone()`. Where the old code asked `panel is CharacterPanel`:
    - the hotbar's `quick_clicked` (~line 265) and `_send_across` use `panel is PocketPanel and panel.pack_shows()`, and
      `_send_across` takes `panel.column.pack_row` instead of casting `panel as CharacterPanel`;
    - `close_panel` and `_place_panel`'s early return use plain `panel is PocketPanel` (sideways or not), so a sideways
      pocket never falls through to `Session.state.builds[panel.id]`.
    - The staff post: connect `pocket.phone.pick` (or the pocket's re-emitted `pick`) as `toggle_phone` connects it today.
    - Remove `CharacterPanel`'s `closed` signal and Close row (kept through Task 2).
    `_place_panel` calls `panel.place(Rect2(0, 0, size.x, hud.top_of_bar()), hud.corner().end.y)` and sets `drag.targets`
    to `_slot_targets()` plus the pack and backpack box only while `pack_shows()`; when the column hides mid-drag,
    `drag.settle()` first.
  - `around.gd`: the news sits beside `shown_rect()` while the pocket is upright, as it sat beside the upright phone.
  - `CHANGELOG.md`: "Tab opens your backpack and phone together; the phone has back, home and close along the bottom."

- [ ] **Step 4: Run** `tests/test_pocket.gd` and every test file in this task's list. Expected: all pass.

- [ ] **Step 5: Run the whole suite** (in the background, under `timeout 1500`):
  `godot_console --headless --path . -s tests/run.gd -- tests`. Expected: all pass, or only the known car-park timing
  checks fail (`test_car_parks.gd` speed tests), which must then pass when rerun alone with nothing else running.

- [ ] **Step 6: Commit** — `git commit -m "Pocket: Tab opens the backpack column and the phone side by side; P and every phone link open it too"`

---

### After the tasks: see it in the game

Open a game window on the side monitor (`--position 4640,90`, the worktree's `override.cfg`) at 1280x720 and at 1090x617:
Tab, drag a stack from the hotbar to the grid, open Storage (watch the turn), go home, open Contacts, use back, close with
the bar's Close. Take shots for the owner.
