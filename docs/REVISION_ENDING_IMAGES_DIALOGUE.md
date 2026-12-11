# Final Ending Images and Dialogue Revision

Source artwork: the three supplied images from `Downloads.rar` (December 1, 2026).

## Assets copied into `assets/ending/`

- `ending_01_systems_restored.jpg` — Professor Dylan standing before the restored core reactor.
- `ending_02_survivors_safe.jpg` — survivors gathering in the observation lounge; Earth is visible through the windows.
- `ending_03_new_horizon.jpg` — Professor Dylan looking through the observation window toward Earth and the Ark's destination.

All three images are 1344 x 756 (16:9).

## Ending dialogue sequence

1. Prof. Dylan / `BriefingDialogueUI` / `dialogue_dylan.png`: reactor and critical systems are stable again.
2. Ship AI / `DialogueUI` / `dialogue_large.png`: life support is restored and survivors are safe in the observation lounge.
3. Prof. Dylan / `BriefingDialogueUI` / `dialogue_dylan.png`: looks out toward Earth and speaks about the Ark's new destination and the survivors' future.

The dialog panel nodes and frame placement are copied from `Intro.tscn`. Both label groups use Space Mono, the same typewriter interval as Intro (0.025 seconds by default), and `AudioManager.play_typing_tick()` every third visible character. The first click (or Enter/Space) during typing reveals the full line; the next click advances the image/dialogue. After the final line, the next click returns to `MainMenu.tscn` without resetting stage unlocks.

## Stage 2 opening

The opening Stage 2 briefing now identifies the speaker as `SHIP AI` and uses the standard stage dialogue style. It no longer selects the Dylan portrait frame.
