# Stage HUD and Interaction Prompt Revision

## Removed progress panels

The large stage-progress/status strip shown in the supplied screenshot has been removed from all three gameplay stages:

- Stage 1: removed runtime `MissionProgressPanel` and the note / hatch / Access Card / supplies tracker.
- Stage 2: removed runtime status panel showing tool, hazard, Fuse scan, compatibility, and socket counts.
- Stage 3: removed runtime status panel showing hazard, scanner, lever count, and next action.

The regular HUD (Lives, Score, Energy, Inventory) and concise mission heading are retained. Gameplay conditions, puzzle rules, scores, and inventory requirements are unchanged.

## Bottom interaction prompt

Each stage now shows a consistent bottom-center prompt when the player approaches an interactable. The prompt contains a separate cyan `E` keycap and a contextual action instruction. The Stage 1 prompt in the supplied source was completely transparent and had `z_index = -100`; this has been corrected.

Examples include:

- Pick up Copper Wire / Alloy Parts / Static Patch / Energy Cell.
- Read the Maintenance Note.
- Enter the 4-digit maintenance code.
- Take the Access Card / unlock the upper security door.
- Open the Stage 2 Supply Terminal.
- Disable the electric barrier with Insulation Gloves.
- Scan Fuse candidates (20 Energy per scan).
- Install one Compatible Fuse in an empty socket (with remaining count).
- Disable the Stage 3 terminal hazard.
- Run the Core Diagnostic Scan.
- Activate the correct Core lever / proceed to Core Activation.

Prompts are context-aware. For example, Stage 1 explains that the note must be read before entering the code and updates the exit-door instruction when the Access Card and required materials are obtained. Stage 2 Fuse-socket prompts distinguish incomplete scans, missing Compatible Fuses, installed sockets, and available Fuse count. Stage 3 lever prompts identify the next correct lever or indicate a locked Core.

## Keypad guidance

The Stage 1 code form says: type the four digits from the note, Enter submits, and Esc cancels. Esc is wired to close the code panel.

## Controls

- `E`: perform the nearby prompted interaction.
- `I`: open / close Inventory.
- Code keypad: type the four digits, Enter to submit, Esc to cancel.

## Validation

Scripts and scene files were statically checked for removed progress-panel code, balanced delimiters, unique function declarations, valid `res://` paths, prompt keycap setup, and the visible Stage 1 prompt panel. A runtime playtest in Godot 4.7 is still recommended because the Godot executable is not available in this editing environment.
