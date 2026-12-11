# Ending sequence — final supplied artwork and Intro dialogue system

The ending slideshow now uses the three final images supplied in `Downloads.rar`, stored in `assets/ending/`:

1. `ending_01_systems_restored.jpg` — the repaired reactor room, with Prof. Dylan looking at the restored core.
2. `ending_02_survivors_safe.jpg` — survivors gathered in the ship's observation lounge.
3. `ending_03_new_horizon.jpg` — Prof. Dylan at the observation window, looking toward Earth and the Ark's next destination.

## Dialogue sequence

- Frame 1: Prof. Dylan, using the same `BriefingDialogueUI` portrait frame (`dialogue_dylan.png`) as Intro.
- Frame 2: Ship AI, using the same standard `DialogueUI` frame (`dialogue_large.png`) as Intro.
- Frame 3: Prof. Dylan, again using the Intro portrait frame.

The typewriter runs at the Intro's default speed, plays `AudioManager.play_typing_tick()` every third visible character, and uses the same two-click rule: first click reveals the full current sentence; the next click advances to the next image/dialogue. Click, touch, Enter, or Space are accepted.

After the third dialogue is fully visible, the next click fades back to Main Menu. Campaign unlocks are preserved.

## Stage 2 opening speaker

The opening Stage 2 briefing now uses `SHIP AI` and therefore the standard stage dialogue frame. It no longer opens with Prof. Dylan's portrait frame.
