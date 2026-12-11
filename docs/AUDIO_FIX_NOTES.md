# Audio revision — November 30, 2026

This revision replaces the prior background music and softens selected interface sounds. All new music and effects are original procedural audio composed/synthesized specifically for The Last Ark.

## Music

- `menu.ogg`: livelier, more energetic futuristic electronic menu theme.
- `intro.ogg`: tense cinematic suspense score for the intro/briefing.
- `stage1.ogg`: restrained sci-fi control-deck exploration score.
- `stage2.ogg`: rhythmic industrial-electronic generator-room score.
- `stage3.ogg`: spacious, mysterious reactor-core score.
- `ending.ogg`: warm, emotional and hopeful end-credit/epilogue score.

All tracks loop. `ending.gd` now selects `ending` rather than reusing Stage 3 music.

## Room tone and environmental events

Three additional looping room ambience tracks are mixed under stage music:

- Stage 1: low control-deck ventilation/machinery hum.
- Stage 2: generator vibration and industrial airflow.
- Stage 3: resonant core-room hum and airy movement.

`AudioManager` starts the matching ambience automatically when a stage BGM is selected. It also schedules irregular, low-volume ambient one-shots: terminal beeps / ventilation in Stage 1; electrical arcs, generator clunks and terminal beeps in Stage 2; core pulses, air movement and electrical crackles in Stage 3. Door movement is not randomized: the heavy steel-door sound is played only by actual door/gate interactions.

The generator-clunk effect plays when all four compatible Fuses are installed. A resonant core pulse plays when the Core Activation Console is activated.

## Updated SFX mix

- Pickup and UI click are now soft, short confirmation clicks.
- Typing is a muted tactile tick, set above the very quiet intro BGM so dialogue characters remain audible.
- Door open is a heavier sliding steel blast-door sound.
- Hazard is an electrical snap/crackle.
- Added one-shots: `electrical_arc`, `wind_gust`, `generator_clunk`, `core_pulse`, `terminal_beep`.
- Other gameplay SFX and footsteps are retained.

## Mixer defaults (rebalanced December 1, 2026)

Per-track BGM levels:

- Menu: -17 dB.
- Intro: -29 dB.
- Stage 1: -27 dB.
- Stage 2: -26 dB.
- Stage 3: -27 dB.
- Ending: -24 dB.

Shared players:

- Room ambience: -31 dB.
- SFX: -3 dB baseline; footsteps keep their existing -5 dB offset.
- Pickup: an additional -3 dB attenuation for a softer collection click.
- Typing: -6 dB offset on top of the SFX baseline, keeping it audible above intro music.

## Validation

AudioManager paths are checked against the files in `assets/audio`. A Godot runtime playback test could not be performed in this environment; listen in the Godot editor/game and adjust the per-track levels if your target speakers/headphones need a different balance.
