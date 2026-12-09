# Workspace preview and move window Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Hovering a workspace number in the bar pill opens a preview of that workspace, and dragging a window tile onto another number moves that window there silently, with Undo.

**Architecture:** A pure `workspaces/logic.js` (tested) holds the move command, the number list, the tile geometry and the drop hit-test. A singleton `services/Workspaces.qml` holds state (shown number, drag, toast) and does the move through `Hyprland.dispatch`. `workspaces/WorkspacePanel.qml` is its own layer window; the pill (`components/WorkspaceIndicator.qml`) publishes its cells' screen rectangles to the service, and the drag in the panel hit-tests those rectangles by geometry (a layer-surface drag cannot use `DropArea` across windows).

**Tech Stack:** Quickshell 0.3.2 (`Quickshell.Hyprland`, `IpcHandler`), QML, plain JS, `qmltestrunner`.

**Spec:** `docs/superpowers/specs/2026-11-17-workspace-preview-move-design.md`. Prototype: `prototypes/workspaces/index.html`.

## Global Constraints

- The running shell is the user's real desktop and hot-reloads on every save: save each QML file once, in a working state. (The shell may not hot-reload at all; if a change does not show, ask before restarting it.)
- No commits unless the user asks (project rule). Skip the commit step of the skill.
- Never move, close or focus the user's own windows in a test: use one throwaway Ghostty (`ghostty --gtk-single-instance=false --class=com.tk421.wstest`), find it with `hyprctl clients -j` by class, kill it by PID. `grim` only a region inside the panel; window titles can be private.
- Window titles come from outside: `textFormat: Text.PlainText` everywhere. Small text: `renderType: Text.CurveRendering`. Text `pixelSize` integers only. No property name may start with an uppercase letter.
- Style: ink `Theme.imperial.ink`, hairline `Theme.imperial.hairline`, Orbitron only for the panel title, Geist sentence case, graphite only; the blue accent stays on the active underline. Use `components/Icon.qml` for icons.
- Workspace 6 (desktop widgets), special workspaces (negative ids) and the widget terminals (class starting `com.tk421.widget.`) are never targets or tiles. Silent move: `follow = false`.
- New singletons go in `services/qmldir`. Dropdown-style panels are not involved; this panel is a plain window in `shell.qml`.

## Review Focus

- A window with an empty title or class (shows the class, then "Window"; never blank).
- A window on a special workspace (id <= 0): not previewed, not movable.
- Undo after the window was closed: does nothing, no error.
- The number list changes while the panel is open (a workspace empties, 9 disappears): the open preview falls back to the nearest listed number, no stale tile.
- A drag released outside every number, or over the source number: nothing moves, the tile returns.
- The shell reloads mid-drag: no stuck `dragging` state (state resets on load).

---

### Task 1: Pure logic

**Files:**
- Create: `workspaces/logic.js`
- Test: `tests/qml/tst_workspacelogic.qml` (run: `/usr/lib/qt6/bin/qmltestrunner -input tests/qml/tst_workspacelogic.qml`)

**Interfaces — Produces** (`.pragma library`, imported as `import "../../workspaces/logic.js" as Logic`):
- `normalizeAddress(a: string): string` adds `0x` when missing.
- `moveCommand(address: string, ws: int, follow: bool): string` returns the Lua expression, e.g. `hl.dsp.window.move({ window = "address:0x55d2", workspace = 3, follow = false })`; with `follow` true the `follow` key is omitted.
- `isTarget(n: int, from: int): bool` true for integers 1 to 10, not 6, not `from`.
- `numbers(occupied: int[], active: int): int[]` sorted union of 1 to 4, every occupied id in 5 to 10 except 6, and `active` when it is 5 to 10 except 6.
- `previewWindows(wins: object[], n: int): object[]` wins are `{ address, ws, cls, title, pinned, floating, x, y, w, h }`; returns those on `n` (id > 0, class not starting `com.tk421.widget.`) plus every pinned one, each with `movable` (false when pinned) and `label` (title, else class, else "Window") and `mark` (first letter of class or title, uppercase, else "?").
- `tileRect(win: object, screenW: int, screenH: int): object` fractions `{ x, y, w, h }` clamped to 0..1.
- `cellAt(px: real, py: real, rects: object, from: int): int` rects is `{ "<n>": { x, y, w, h } }` in screen coordinates; returns the number whose rect contains the point and `isTarget(n, from)`, else 0.

- [ ] **Step 1: Write the failing tests** in `tests/qml/tst_workspacelogic.qml` (`TestCase { name: "WorkspaceLogic" }`, style of `tests/qml/tst_reslogic.qml`), one test per behaviour: `test_normalizeAddress_adds_0x_once`, `test_moveCommand_silent_has_follow_false`, `test_moveCommand_following_omits_follow`, `test_isTarget_rejects_6_source_zero_and_11`, `test_numbers_always_has_1_to_4`, `test_numbers_adds_occupied_and_active_but_never_6`, `test_previewWindows_filters_by_workspace_and_widget_class`, `test_previewWindows_pinned_on_every_workspace_not_movable`, `test_previewWindows_empty_title_falls_back_to_class_then_Window`, `test_previewWindows_ignores_special_workspace`, `test_tileRect_clamps_to_the_screen`, `test_cellAt_hits_a_target_and_misses_source_and_gaps`. Assert exact values from the signatures above.
- [ ] **Step 2: Run, expect FAIL** (module missing).
- [ ] **Step 3: Implement `workspaces/logic.js`** with the signatures above. Pure, no QML imports.
- [ ] **Step 4: Run, expect all PASS.**

### Task 2: Service, move and IPC

**Files:**
- Create: `services/Workspaces.qml`
- Modify: `services/qmldir` (append `singleton Workspaces Workspaces.qml`, assert it is added once)

**Interfaces — Consumes:** Task 1 logic. **Produces** (singleton `Workspaces`):
- `property int shown: 0` (preview number, 0 = closed), `property bool dragging`, `property var cellRects: ({})`, `property var undoInfo: null` (`{ address, label, from, to }`).
- `readonly property var windows` built from `Hyprland.toplevels.values` as the launcher does (`launcher/Launcher.qml:98-106`): `{ address, ws: t.workspace?.id ?? 0, cls: t.lastIpcObject?.class ?? "", title: t.title, pinned: t.lastIpcObject?.pinned ?? false, floating, x, y, w, h }` from `lastIpcObject.at/size`; call `Hyprland.refreshToplevels()` when the panel opens.
- `function moveWindow(address: string, to: int, from: int, label: string): void` dispatches `Logic.moveCommand(address, to, false)` through `Hyprland.dispatch`, sets `undoInfo`, starts a 5 s timer that clears it.
- `function undo(): void` dispatches the reverse move (`to` back to `from`) and clears `undoInfo`.
- `function setCellRect(n: int, x: real, y: real, w: real, h: real): void`.
- Open/close with the resources-panel rule: `function hover(n: int)` opens after 120 ms (0 ms when already open); `function leave()` closes 180 ms later unless `dragging` or `pointerInside` (set by the panel).
- `IpcHandler { target: "workspaces" }`: `status(): string` (shown, count of windows per number, dragging, undo; **no titles**), `open(n: int): void`, `close(): void`, `move(address: string, n: int): void` (uses the current workspace of that window as `from`).

- [ ] **Step 1:** Add the singleton and qmldir line (one save each). Reload check: `qs log` of the latest start has no new `WARN|ERROR`.
- [ ] **Step 2: Verify the move on a throwaway window.** Open the test Ghostty, read its address, run `qs ipc -p /home/tk421/.config/quickshell/shell.qml call workspaces move <address> 3`, check with `hyprctl clients -j` that it is on workspace 3 and that `hyprctl activeworkspace` did not change; move it back with `move <address> <original>`. Kill the test window by PID.
- [ ] **Step 3: Verify `status`** prints the counts without titles and `close` resets `shown` to 0.

### Task 3: The pill publishes its cells

**Files:**
- Modify: `components/WorkspaceIndicator.qml`

**Interfaces — Consumes:** `Workspaces.hover/leave/setCellRect/shown/dragging`, `Logic.numbers`. 

- [ ] **Step 1:** Replace the fixed 4 slots by `Logic.numbers(occupiedIds, activeId)`, where `occupiedIds` come from `Hyprland.workspaces.values`; keep the label look (Orbitron 12 Black, underline for the active one). Cells are 28 x 22 with an 8 px radius `surfaceAlt` chip while previewed (`Workspaces.shown === n`), a 3 px faint dot when the workspace holds windows (`Workspaces.windows`), and the drag states from the prototype (`prototypes/workspaces/index.html`: source dimmed, hovered target lifted).
- [ ] **Step 2:** Each cell has a `HoverHandler` calling `Workspaces.hover(n)` / `Workspaces.leave()` and publishes its screen rectangle with `Workspaces.setCellRect` (from `mapToItem(null, ...)`; the bar window starts at the screen origin, check this by comparing with `hyprctl layers -j`) on `Component.onCompleted`, on `xChanged/widthChanged` of the pill and when the number list changes. A click on a cell still does nothing new.
- [ ] **Step 3: Verify:** `workspaces open 2` then `workspaces status` shows 2; hovering with `hyprctl dispatch 'hl.dsp.cursor.move({ x = ..., y = 14 })'` plus a uinput nudge (see CLAUDE.md) sets `shown`. Pill still shows the same four numbers and the underline on the active one.

### Task 4: The preview panel (read only)

**Files:**
- Create: `workspaces/WorkspacePanel.qml`, `workspaces/TileView.qml` (one tile)
- Modify: `shell.qml` (add `import "workspaces"` and `WorkspacePanel {}` after `ResourcePanel {}`, exact-match edit asserting one match)

**Interfaces — Consumes:** `Workspaces.shown/windows`, `Logic.previewWindows/tileRect`, screen size from the `PanelWindow`'s `screen`. **Produces:** `TileView { property var win; property real mapW; property real mapH }`.

- [ ] **Step 1:** `PanelWindow` modelled on `resources/ResourcePanel.qml`: namespace `tk421-workspaces`, layer Top, `margins.top: 40`, `margins.left: 262` aligned under the pill (read the real pill x from `Workspaces.cellRects`, not a constant), 440 px panel, `mask: Region { item: panel }`, visible while `Workspaces.shown > 0` or fading. Ink panel, hairline, radius 18, header `WORKSPACE n` (Orbitron 10, letter spacing 1.6) and "N windows" / "Empty", the screen map (aspect = screen, grid fade), tiles from `previewWindows`, pinned ones dashed with the pin icon, empty text "Nothing here yet / Drop a window on this number to start it", footer hint "Drag a window onto a number to move it". Pointer inside the panel sets `Workspaces.pointerInside`.
- [ ] **Step 2:** Add the namespace to the blur rule in `~/.config/hypr/hyprland.lua` only if the panel looks translucent; otherwise leave Hyprland alone.
- [ ] **Step 3: Verify:** `workspaces open 1`, `grim -g "<panel region>" <scratchpad file>` and read the image: header, tiles where the windows are, PiP dashed with the pin. Check `qs log` for new `WARN|ERROR`.

### Task 5: Drag, drop, toast and Undo

**Files:**
- Modify: `workspaces/TileView.qml`, `workspaces/WorkspacePanel.qml`

**Interfaces — Consumes:** `Workspaces.cellRects/moveWindow/undo/undoInfo/dragging`, `Logic.cellAt`.

- [ ] **Step 1 (the risk, do it first as a spike):** movable tiles get a `MouseArea` that, after 5 px of travel, sets `Workspaces.dragging = true`, shows a ghost tile following the pointer inside the panel window, and on every move computes the screen position (panel margins + `mapToItem`) and `Logic.cellAt(...)`; the pill highlights that number through a `Workspaces.dragTarget` property. **Check that the pointer keeps being delivered outside the panel (the press grab)** by moving it up onto the pill with a virtual uinput mouse. If it is not, stop and use the fallback from the spec (one window holding both the pill extension and the panel) before going on.
- [ ] **Step 2:** On release over a target: `Workspaces.moveWindow(address, target, shown, label)`, the ghost flies to the number and the number pulses; elsewhere the tile returns and nothing moves. Pinned tiles never start a drag. Reset `dragging` and `dragTarget` on load and on `Component.onDestruction`.
- [ ] **Step 3:** Toast row under the pill (same ink, hairline, radius 14): "`<label>` moved to workspace N" (`Text.PlainText`) and an Undo button calling `Workspaces.undo()`; it hides when `undoInfo` clears.
- [ ] **Step 4: Verify on the throwaway Ghostty only:** open the preview of its workspace, drag its tile onto another number with a virtual uinput mouse, confirm with `hyprctl clients -j` it moved and `hyprctl activeworkspace` did not change; click Undo, confirm it returned; drop on the source number and on empty space, confirm nothing moved. Kill the test window by PID. Leave `workspaces status` at `shown=0`.

### Task 6: Docs

**Files:**
- Modify: `CLAUDE.md` (add a `workspaces/` bullet in Architecture, exact-match insertion; mention the IPC `workspaces`, the numbers rule, the pinned PiP, the "never move real windows in a test" rule, the dock being commented out in `shell.qml`, and the `pip-follow` rule in `hypr/hyprland.lua`), `docs/superpowers/specs/2026-11-17-workspace-preview-move-design.md` (note the spike result of Task 5 Step 1).

- [ ] **Step 1:** Write both edits. **Step 2:** `cd /home/tk421/Development/quickshell && /usr/lib/qt6/bin/qmltestrunner -input tests/qml/tst_workspacelogic.qml` passes, and the latest shell start has no new `WARN|ERROR`.
