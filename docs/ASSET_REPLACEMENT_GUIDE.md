# Asset Replacement Guide

## Stage 1 open service hatch image

After code `0427` is accepted, `scripts/stage1.gd` loads:

`res://assets/backgrounds/stage1_control_deck_open_placeholder.png`

This image is a temporary open-hatch mockup. When the final matching background is supplied, replace this file with that image and keep the same filename and **1684 × 937** dimensions. The closed-state background remains `stage1_control_deck.png`.

## Animated electricity

The transparent 4 × 2, 8-frame sheet is:

`assets/animations/electric_arc_spritesheet.png`

Each frame is **256 × 160** pixels. `scripts/electric_hazard.gd` slices the sheet at runtime and creates a looping `AnimatedSprite2D`. The Area2D and CollisionShape2D nodes remain responsible for damage, so replacing the visual sheet does not require changing collision logic. Keep the same sheet dimensions/frame layout or adjust `FRAME_SIZE` and the frame count in the script.

## Stage 3 background

`assets/backgrounds/stage3_core_chamber.png` is the generated Core Chamber map. It is displayed at 1.5 scale to fit the Stage 3 world. If replacing it with new artwork, preserve the same map composition or reposition the lever, terminal, core, and hazard nodes in `scenes/Stage3.tscn`.

## Item / terminal / lever icons

All reusable item icons live in `assets/items/`. The two lever-state images are `lever_off.png` and `lever_on.png`; both were refreshed as matching metallic cyan control levers. Supply Terminal and Core Diagnostic Terminal icons are separate transparent PNG files. Keep filenames unchanged when replacing designs, or update the paths in the relevant stage scripts and scenes.

## Updated transparent item art — December 1, 2026

Inventory and terminal artwork has been refreshed to a metallic, cyan-blue sci-fi style with transparent PNG backgrounds. Current names are:

- `copper_wire.png`, `alloy_parts.png`, `static_patch.png`, `energy_cell.png`, `medkit.png`
- `insulation_gloves.png`, `diagnostic_scanner.png`
- `fuse_unscanned.png`, `fuse_compatible.png`, `fuse_incompatible.png`
- `supply_terminal.png`, `fabrication_terminal.png`, `core_diagnostic_terminal.png`

`Power Isolator` is no longer used: the crafted tool is `Insulation Gloves`. `Medical Patch` is now `Static Patch`; its exchange into a Medkit remains the same. Keep the filenames and transparency when replacing these art assets.

## Electric hazards

The 4 × 2 electric arc sheet remains 8 frames at 256 × 160 pixels per frame, with crisp branching cyan-white lightning, bright core filaments, soft glow and transparent surroundings. Stage 2 uses it on the vertical service-route hazard. Stage 3 also places an electric hazard directly below the Core Diagnostic Terminal; the player must interact with that hazard while carrying Insulation Gloves before the terminal can be scanned.
