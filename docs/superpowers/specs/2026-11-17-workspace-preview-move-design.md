# Workspace preview and move window (design)

Date: 2026-11-17. Prototype (approved by the user): `prototypes/workspaces/index.html`. Scope of this first round: **move a window to another workspace with the mouse**, which needs the hover preview as its surface. Size: a small feature, one new service, one panel window, one edit to the pill.

## Intent

The user watches video and wants windows out of the way without the keyboard. Today only `SUPER+SHIFT+1..9` moves the active window. The dock was the first idea for a menu and the user switched it off, so the surface is the bar's workspace pill (`components/WorkspaceIndicator.qml`).

## Goals

- Hovering a number in the pill opens a preview of that workspace: the windows where they really sit on the screen, as tiles (app mark and title).
- Dragging a tile onto another number moves that window there. **Silent**: the user stays on the current workspace. A toast offers Undo for 5 s.
- The pinned Picture-in-Picture window shows on every preview, dashed with a pin, and cannot be moved.

## Non-goals and anti-goals

- No live thumbnails in this round (see Open risk). No change to the keyboard binds. No dock work.
- It must never move a window by accident: a drop only counts on another number, a drag needs 5 px of travel first, and Undo exists.
- Workspace 6 (desktop widgets) and special workspaces are never targets.

## Approaches considered

1. **Dock menu with number chips**: cheap, but the user removed the dock. Dropped.
2. **Drag in the pill's preview (chosen)**: natural, and the preview is wanted anyway (the user's item 1).
3. **Menu in the bar with a list of windows and numbers**: no drag, but no preview either, so it solves less. Dropped.

## Decisions (the user approved the prototype; the three open ones below are my calls, correct me)

- **Numbers shown:** 1 to 4 always (as today), plus any other workspace that holds windows (9 and 10 today), only while it does. *My call.*
- **Tiles, not screenshots.** *My call.*
- **Workspace 6 excluded as a target.** *My call.*
- Preview opens 120 ms after the pointer reaches a number, closes 180 ms after it leaves the pill and the panel (same rule as the resources panel). Panel floats 6 px under the pill, ink fill, 1 px hairline, radius 18, Orbitron only for the title, graphite only.

## How it gets built (from the research, source-verified, not yet run)

- Move: `Hyprland.dispatch('hl.dsp.window.move({ window = "address:0x<addr>", workspace = <n>, follow = false })')`. `follow = false` is the silent move; without it Hyprland switches workspace and moves the cursor. Same-workspace moves are a silent no-op. A new number creates the workspace.
- Window list: `Hyprland.toplevels` (address, workspace id) with `lastIpcObject` for position, size, `floating`, `pinned`, `class`, `title`; refresh on open because `lastIpcObject` can be stale. The launcher's `@` mode already iterates it this way.
- The command string, the screen-to-tile mapping and the target list (which numbers, excluding 6 and special) go in a pure `workspaces/logic.js` with `tests/qml/tst_workspacelogic.qml`.
- State (hovered number, drag, toast, `moveWindow`) in one singleton `services/Workspaces.qml`, added to `services/qmldir`. The panel is its own window (namespace `tk421-workspaces`, added to the Hyprland blur rule only if needed) and the pill reads the singleton to light its numbers.
- Titles come from outside: `Text.PlainText`, never rich text.

## Open risk (the first thing to test)

The drag starts in the panel window and the numbers live in the bar window. Plain Qt drag does not cross layer surfaces, but a pressed pointer keeps being delivered to the surface where the press began. So the plan is to hit-test the numbers by geometry (the cell rectangles are known) instead of a `DropArea`. If that fails in a quick spike, the fallback is one window that holds both the pill extension and the panel.

**Spike result (2026-11-17, passed):** with a virtual mouse and one throwaway window, a tile dragged from the panel window onto the bar's number 4 gave `dragging=true target=4`, the drop moved the window silently (the active workspace did not change) and Undo returned it. A drop on the source number or on empty space moved nothing. The fallback was not needed.

Live thumbnails (`ScreencopyView`) need the `hyprland-toplevel-export` protocol, not confirmed here; a later round, with the tile as the fallback.

## Test plan

- Pure logic by `qmltestrunner`. Real checks only on a throwaway window: open a spare terminal, move it between workspaces with the IPC, never move the user's own windows. Add IPC `workspaces`: `status`, `open <n>`, `close`, `move <address> <n>` for this.
- `grim` only a region inside the panel, after `workspaces status` shows it open (window titles can be private).

## Addendum 2026-11-17: live windows in a bigger preview (prototype `prototypes/workspaces/live.html`, approved)

Why: the user's workspaces each hold one near-fullscreen window, so a card with a title was not informative. The preview now shows the windows' content.
- Panel 660 px wide (map 632 x 267), height from its content. Each tile is a live `ScreencopyView` of the window's toplevel (confirmed to work for windows on other workspaces); live only while the panel is open; fallback card (mark + title) when there is no capture. Title chip on hover, pin badge on the PiP. The drag ghost is a miniature capture.
- **Finding:** a captured window with transparency makes the panel translucent (windows behind it showed through); fixed with `layer.enabled: true` on every `ScreencopyView`, verified by pixel luminance (max 55 -> 10).
- Deferred minor from the final review resolved: the window height follows the panel.

