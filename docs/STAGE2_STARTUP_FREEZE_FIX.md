# Stage 2 startup freeze — root cause and repair

## Root cause found in the uploaded `Game.rar`

`scenes/Stage2.tscn` had the root `CanvasLayer` set to `visible = false`. Meanwhile, `scripts/stage2.gd` opens the Ship AI briefing in `_ready()` and `_refresh_controls()` disables player movement while that dialogue is open. Because the CanvasLayer was hidden, the dialogue and its `CONTINUE` button were also invisible. The player was therefore correctly locked by a modal dialog that could not be seen or dismissed. This exactly explains the screenshot: the player appears at the spawn point, with no HUD or briefing visible.

## Repair applied

- Set `Stage2/CanvasLayer.visible = true` in `scenes/Stage2.tscn`.
- Added a defensive visibility assignment for both `CanvasLayer` and `CanvasLayer/HUD` at the start of `stage2.gd::_ready()` before the initial dialogue is opened.
- Kept the initial Ship AI briefing and its `CONTINUE` flow. After the player presses Continue, `_close_dialogue()` refreshes modal state and re-enables movement.

## Additional Level Select correction

Directly selecting Stage 2 from the menu used to start it with an empty inventory, even though its recipes rely on materials normally carried over from Stage 1. Stage 2's map has two Copper Wire and two Alloy Parts pickups, which alone are insufficient for both required tools. Direct Level Select now starts Stage 2 with 1 Copper Wire and 1 Alloy Part; collecting the four map materials then provides the 3+3 materials needed for Insulation Gloves and Diagnostic Scanner.

Direct Level Select Stage 3 now grants Insulation Gloves and Diagnostic Scanner, the two tools normally carried over from Stage 2. Direct Level Select Stage 1 starts with an empty supply inventory. Lives and Energy reset to their normal maximums for a standalone stage run.

The new `GameState.prepare_level_select()` is called only when a stage is launched from the menu's Level Select panel. Normal Continue transitions from Stage 1 to Stage 2 and Stage 2 to Stage 3 remain unchanged and keep carried resources/tools. Unlock flags are not reset.

## Checks performed

- Verified Stage 2 CanvasLayer is visible in the scene file and forced visible at runtime.
- Verified the dialogue panel includes a Continue button connected to `_close_dialogue()`.
- Verified all `res://` references resolve to files in the project.
- Checked delimiters and duplicate function names in the edited GDScript files.
- ZIP archive integrity checked after packaging.

A Godot runtime playtest was not possible in this environment because the Godot executable is not installed. Please run the included project in Godot 4.7 to confirm the in-game appearance and movement.
