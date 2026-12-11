# Stage 2 / Stage 3 — Control Room and Electric Hazard Node Guide

## Stage 2: opening the West Wing / Control Room route

The player enters from the lower part of the Generator Complex.

1. Move through the safe upper passage into the Storage Room.
2. Interact with `WorldObjects/SupplyTerminal` (`kind = 11`) to craft **Insulation Gloves** and the **Diagnostic Scanner**.
3. Return to the live cable barrier. The E prompt belongs to `WorldObjects/InsulationGlovesPoint` (`kind = 7`).
4. Press E while the gloves are owned. `_use_insulation_gloves()` validates all required nodes before changing anything.
5. The successful interaction disables these three parts:
   - `WorldObjects/InsulationGlovesPoint`: disables the one-time interaction trigger.
   - `WorldObjects/ElectricHazard`: hides the animated electrical arc and disables its damage Area2D / CollisionShape2D.
   - `WorldBounds/ElectricHazardBlocker/CollisionShape2D`: removes the physical wall so the player can cross.
6. The west-wing passage is now safe and the Control Room can be entered. Continue to scan Fuse candidates and repair the Generator.

`ElectricHazard` is not the door itself: it represents the live cable's visible arc and damage field. `ElectricHazardBlocker` is the separate solid collision that physically prevents walking through the cable. Both must be disabled, or the player either keeps taking damage or remains blocked.

The `WorldObjects/DiagnosticsTerminal` node is a separate generator-room diagnostics interaction. It does not replace the gloves gate. The Supply Terminal is where the gloves are crafted.

## Stage 3: opening the Core Diagnostic Terminal

The Core Diagnostic Terminal is a different room objective in Stage 3.

1. Find `WorldObjects/TerminalHazardControl` (`kind = 15`) directly below the Core Diagnostic Terminal.
2. Use E while carrying Insulation Gloves.
3. The script validates and disables:
   - `WorldObjects/CoreTerminalElectricHazard` and its damage CollisionShape2D.
   - `WorldBounds/CoreTerminalHazardBlocker/CollisionShape2D`, which is the physical blocker.
   - `WorldObjects/TerminalHazardControl`, which is the one-time interaction area.
4. `WorldObjects/CoreDiagnosticTerminal` (`kind = 12`) becomes available. Use E to scan the core; the Diagnostic Scanner still costs 20 Energy.

The intended electrical hazards in this project are the Stage 2 West Wing gate and the Stage 3 hazard directly below the Core Diagnostic Terminal. No extra Stage 3 left/right electric hazards are required.

## Dialogue sizing

- The Stage 1 opening dialogue was shortened. The override number is not spoken in UI text; it remains a visual clue on the in-world Maintenance Note and remains the keypad's internal expected code.
- The Stage 2 opening is a shorter Prof. Dylan briefing and uses `dialogue_dylan.png` with the same bottom portrait-frame height as Intro.
- The Stage 3 opening was shortened to a compact objective briefing.
