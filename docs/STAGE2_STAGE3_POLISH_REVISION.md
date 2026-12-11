# Stage 2 / Stage 3 polish revision

## Stage 2 electric barrier
- Reduced the electric hazard sprite's long dimension from 960 to 211 world units.
- Kept the ElectricHazard node position and vertical orientation unchanged.
- Matched its visible sprite and Area2D trigger shape to a 211-unit height, aligned with the doorway blocker.

## Pickups in Stage 2 and Stage 3
- Item pickups no longer open a modal dialogue box.
- They now behave like Stage 1: pickup sound and score/inventory update remain, with a short non-modal toast at the bottom of the screen.
- The E keycap temporarily hides during the toast and returns with the nearby object's prompt afterward.

## Fuse scan recovery in Stage 2
- The scanned Fuse changes to its Compatible / Incompatible result image and the scan result banner appears.
- The Fuse is immediately removed from further interaction, stays visible briefly, then fades out and is removed from the ground.
- Compatible Fuse inventory, scoring, and energy costs remain unchanged.

## Stage 3 HUD and world labels
- Reset Stage 3 HUD vertical offsets from +79 to 0, matching the Stage 1 / Stage 2 CanvasLayer layout. Dialogue frame, prompts, and HUD controls are no longer pushed down.
- Removed automatically-added world labels such as CORE DIAGNOSTICS, LIVE ELECTRICAL HAZARD, CORE STABILIZATION LEVERS, and PRIMARY REACTOR.

No pickup counts, recipe requirements, scan costs, Fuse distribution, puzzle sequence, or victory conditions were changed.

## Validation
- Checked changed scripts for duplicate function names and balanced delimiters.
- Checked the requested scene/script changes and the Stage 2 hazard dimensions.
- The project uses Godot 4.7 / GL Compatibility. A live engine run was not available in this environment, so please test the changed scenes in the Godot editor.
