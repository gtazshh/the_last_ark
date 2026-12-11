# Stage 3 Lever Visuals — Editor Guide

Each Stage 3 lever now has two separate Sprite2D nodes under `LeverVisualRoot`. The game no longer swaps a texture on one Sprite2D; it toggles visibility between the two nodes. This lets you align the OFF and ON artwork independently in the 2D editor.

## Scene Tree

For each of the four levers (`LeverAuxiliary`, `LeverCooling`, `LeverMainGenerator`, `LeverCoreConnection`):

```text
LeverAuxiliary (Area2D)
├── LeverVisualRoot (Node2D)
│   ├── LeverOffSprite (Sprite2D)  # visible at start / after reset
│   └── LeverOnSprite  (Sprite2D)  # visible after activation
└── CollisionShape2D
```

The same structure is used for the other three lever nodes.

## How to edit each state

1. Open `scenes/Stage3.tscn`.
2. Expand `WorldObjects` and the lever you want to edit.
3. Select `LeverOffSprite` to move/scale the OFF state.
4. Select `LeverOnSprite` to move/scale the ON state independently.
5. In the Inspector, adjust **Transform → Position** and **Transform → Scale**. You can also drag the selected sprite in the 2D viewport.
6. Leave `LeverOffSprite.visible = true` and `LeverOnSprite.visible = false` in the editor; the script handles switching at runtime.

`LeverVisualRoot` is a shared alignment origin. Move the root to move both states together; adjust the individual child Sprite2D transforms to fine-tune the difference between ON and OFF artwork.

## Runtime behavior

- Correct activation: OFF becomes hidden, ON becomes visible.
- Wrong sequence / reset: ON becomes hidden, OFF becomes visible.
- Lever positions, scales, collision shapes, prompts, sequence, and gameplay requirements are otherwise unchanged.
