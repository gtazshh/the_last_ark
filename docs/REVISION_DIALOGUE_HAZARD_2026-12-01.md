# Dialogue, Stage 2 hazard, and Stage 3 hazard revision — 1 Dec 2026

## Stage 1
- Removed `0427` from the opening objective UI, objective button, and pre-note keypad hint. The code remains the real in-game solution and is only disclosed after the player reads the Maintenance Note.
- Shortened the initial Ship AI briefing.
- Shortened Professor Dylan's Access Card and note interactions.
- Professor Dylan dialogue now uses `assets/ui/dialogue_dylan.png` with text positioned in the right-hand dialogue area, matching the portrait layout used in Intro.

## Stage 2
- Shortened the initial briefing and explicitly explained that Insulation Gloves disable the live cable barrier that opens the west-wing Control Room route.
- Fixed the runtime error when using Insulation Gloves: the script previously referenced `WorldObjects/BarrierVisual`, but that node does not exist in `Stage2.tscn`. The ElectricHazard node owns its animated visual, so its collision/monitoring and the actual physical blocker are now disabled safely without referencing a missing node.
- Prompt row uses `BoxContainer.ALIGNMENT_CENTER` for its `alignment` property.
- Professor Dylan portrait dialogue uses `dialogue_dylan.png` and Intro-like text layout when the speaker is Prof. Dylan.

## Stage 3
- Shortened the initial briefing.
- Kept the only hazard that blocks the Core Diagnostic Terminal: `CoreTerminalElectricHazard`, controlled by `TerminalHazardControl` and the `CoreTerminalHazardBlocker` collider.
- Removed the unrelated `ElectricHazardLeft` and `ElectricHazardRight` nodes.
- Professor Dylan portrait dialogue layout is also supported here.

## Intro
- Shortened the three Professor Dylan briefing pages.
- Removed the explicit `0427` from Intro instructions. The player must read the Maintenance Note in Stage 1 to discover the code.

## Verification notes
- Scene and script references were checked statically. Godot was not available for a runtime playtest in this environment.
## Follow-up polish
- Stage 1 opening text is shortened. The numeric override is no longer spoken by Prof. Dylan or displayed in mission/objective UI; it remains readable on the physical Maintenance Note asset and remains the code checked by the keypad.
- Stage 2 opening instructions are shortened and spoken by Prof. Dylan using the `dialogue_dylan.png` portrait frame.
- Stage 3 opening instructions are shortened.
- Stage 2 glove use validates the interaction control, physical blocker, electric hazard Area2D, and hazard CollisionShape before marking the route safe. A missing node now gives a visible error dialogue and leaves the gate active rather than partially opening it.
- Stage 3 terminal hazard uses the same all-or-nothing validation and disables its physical blocker, damage Area2D, collision shape, and interaction control before unlocking the diagnostic terminal.
