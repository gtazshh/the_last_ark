# Intro briefing image + Stage 2/3 dialogue consistency

## Why the updated Intro briefing image did not appear

The Intro code previously loaded only:

- `res://assets/intro/intro_06_stage01_briefing_en.png`
- then `res://assets/intro/intro_06_stage01_briefing.png` as fallback

The replacement shown in the user's File Explorer screenshot is named `intro_06_stage01_briefing_en.jpg`. The extension mismatch meant the running project continued to load the old PNG.

The revised `scripts/intro.gd` now checks in this order:

1. `assets/intro/intro_06_stage01_briefing_en.jpg`
2. `assets/intro/intro_06_stage01_briefing_en.jpeg`
3. `assets/intro/intro_06_stage01_briefing_en.png`
4. `assets/intro/intro_06_stage01_briefing.jpg`
5. `assets/intro/intro_06_stage01_briefing.png`

The chosen path is printed to the Godot Output panel as `[INTRO] Loading final briefing artwork: ...`.

### To use your updated bright JPG

1. Copy the actual JPG image file (not the `.import` sidecar) into `assets/intro/`.
2. Name it exactly `intro_06_stage01_briefing_en.jpg`.
3. Open the project in Godot and wait for the FileSystem import to finish. If it still shows an old preview, right-click that JPG in Godot's FileSystem dock and choose **Reimport**.
4. Run Intro and inspect the Output panel. The selected path should end in `intro_06_stage01_briefing_en.jpg`.

Important: a `.jpg.import` file is only Godot import metadata; it is not the image artwork. Replace the `.jpg` itself. The actual updated JPG was not attached in this turn, so this project includes the path-resolution fix and retains the old PNG as a fallback until the replacement JPG is placed in the folder.

## Stage 2 and Stage 3 dialogue

Both stages now use the same `assets/ui/dialogue_slim.png` texture as Stage 1, with the same bottom-center size and offsets, speaker label style, body text style, and font colors:

- Frame: 1020 × 241 layout, bottom centered.
- Speaker: 17 px Space Mono, cyan.
- Body: 16 px Space Mono, pale blue-white.
- Typewriter speed: 0.018 seconds per character.
- Typing sound: the same `AudioManager.play_typing_tick()` as Stage 1.
- After the line finishes, the dialogue holds for 2 seconds then fades out over 0.22 seconds.

A left click while the text is typing reveals the full current line immediately and prevents any further typing ticks for that line. The dialogue then follows the same hold/fade timing as Stage 1. The old separate Continue panel has been removed from Stage 2 and Stage 3 dialogue.

The Stage 2/3 player-death flow retains a persistent dialogue with a dedicated Return to Main Menu button inside the new frame.
