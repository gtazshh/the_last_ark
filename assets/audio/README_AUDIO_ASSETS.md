# The Last Ark — Audio Asset Map

This project uses original procedural audio created for this revision. The music and room ambience are separate so the room tone can sit quietly under the score.

## Background music (looping)

| File | Use / mood |
|---|---|
| `assets/audio/bgm/menu.ogg` | Lively, bright futuristic synth score for the main menu; confident pulse and electronic arpeggios. |
| `assets/audio/bgm/intro.ogg` | Tense cinematic underscore for story intro and briefing. |
| `assets/audio/bgm/stage1.ogg` | Restrained control-deck exploration score with subtle diagnostic tones. |
| `assets/audio/bgm/stage2.ogg` | Rhythmic industrial-electronic generator-room score. |
| `assets/audio/bgm/stage3.ogg` | Spacious, mysterious, glowing reactor-core score. |
| `assets/audio/bgm/ending.ogg` | Warm, emotional and hopeful ending score. |

All BGM tracks loop in `AudioManager`.

## Room ambience (looping under stage music)

| File | Use |
|---|---|
| `assets/audio/ambience/control_deck.ogg` | Low ventilation and control-deck machinery hum. |
| `assets/audio/ambience/generator_room.ogg` | Deeper generator vibration and industrial airflow. |
| `assets/audio/ambience/core_chamber.ogg` | Resonant reactor hum with airy, spacious movement. |

Ambience is mixed very quietly under the music (default -31 dB) and selected automatically when each stage BGM starts.

## One-shot sound effects

| File / AudioManager ID | Use |
|---|---|
| `pickup.ogg` / `pickup` | Soft, short confirmation click when collecting an item. |
| `typing.ogg` / `typing` | Very quiet, muted key tick for typewriter dialogue. `play_typing_tick()` attenuates it further. |
| `ui_click.ogg` / `ui_click` | Soft interface click. |
| `door_open.ogg` / `door_open` | Heavy sliding steel door / gate movement. |
| `hazard.ogg` / `hazard` | Electrical snap when the player contacts a live hazard. |
| `electrical_arc.ogg` / `electrical_arc` | Occasional electrical crackle in the Generator Complex and Core Chamber. |
| `wind_gust.ogg` / `wind_gust` | Soft air movement / ventilation gust in rooms. |
| `generator_clunk.ogg` / `generator_clunk` | Mechanical engagement when all four generator Fuses are installed. |
| `core_pulse.ogg` / `core_pulse` | Resonant energy pulse when the Core is activated. |
| `terminal_beep.ogg` / `terminal_beep` | Quiet distant terminal feedback. |

Other gameplay SFX from the project are retained: keypad feedback, crafting, scanning, Fuse installation, puzzle success/failure, victory, and footsteps.

## Scene routing

- Main menu → `menu`
- Intro / briefing → `intro`
- Stage 1 → `stage1` + Control Deck ambience
- Stage 2 → `stage2` + Generator Room ambience
- Stage 3 → `stage3` + Core Chamber ambience
- Ending → `ending`

`AudioManager` also schedules low-volume room events at irregular intervals while a stage is active. The door-opening sound remains tied to actual door/gate interactions rather than playing randomly.

## Replacing audio later

Keep the same file names and folders if you replace any track with your own recording. OGG Vorbis is recommended for BGM and ambience. Godot imports new files automatically when the project is opened in the editor. The Master bus volume controls the overall mix. Per-track BGM levels are menu -17 dB, intro -29 dB, Stage 1 -27 dB, Stage 2 -26 dB, Stage 3 -27 dB, and ending -24 dB. Room ambience is -31 dB, the SFX baseline is -3 dB, pickup has a further -3 dB attenuation, and typing uses a -6 dB offset so the typewriter remains audible over the intro score.
