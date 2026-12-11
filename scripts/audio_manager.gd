extends Node

# Persistent audio service shared by menu, intro, all stages and ending.
# BGM, room ambience and one-shot SFX are kept on independent players so
# environmental sounds can sit quietly under the music.
const BGM_PATHS: Dictionary = {
	"menu": "res://assets/audio/bgm/menu.ogg",
	"intro": "res://assets/audio/bgm/intro.ogg",
	"stage1": "res://assets/audio/bgm/stage1.ogg",
	"stage2": "res://assets/audio/bgm/stage2.ogg",
	"stage3": "res://assets/audio/bgm/stage3.ogg",
	"ending": "res://assets/audio/bgm/ending.ogg"
}

const BGM_VOLUME_DB: Dictionary = {
	# Menu can be a little more present because it has no dialogue or gameplay SFX.
	"menu": -17.0,
	# Intro and stages are intentionally restrained so typing, footsteps and pickups stay clear.
	"intro": -29.0,
	"stage1": -27.0,
	"stage2": -26.0,
	"stage3": -27.0,
	"ending": -24.0
}

const AMBIENCE_PATHS: Dictionary = {
	"stage1": "res://assets/audio/ambience/control_deck.ogg",
	"stage2": "res://assets/audio/ambience/generator_room.ogg",
	"stage3": "res://assets/audio/ambience/core_chamber.ogg"
}

const ENVIRONMENT_EVENTS: Dictionary = {
	"stage1": ["terminal_beep", "terminal_beep", "wind_gust"],
	"stage2": ["electrical_arc", "electrical_arc", "generator_clunk", "terminal_beep"],
	"stage3": ["core_pulse", "core_pulse", "wind_gust", "electrical_arc"]
}

const SFX_PATHS: Dictionary = {
	"ui_click": "res://assets/audio/sfx/ui_click.ogg",
	"pickup": "res://assets/audio/sfx/pickup.ogg",
	"code_correct": "res://assets/audio/sfx/code_correct.ogg",
	"code_wrong": "res://assets/audio/sfx/code_wrong.ogg",
	"door_open": "res://assets/audio/sfx/door_open.ogg",
	"craft": "res://assets/audio/sfx/craft.ogg",
	"hazard": "res://assets/audio/sfx/hazard.ogg",
	"scan": "res://assets/audio/sfx/scan.ogg",
	"fuse_install": "res://assets/audio/sfx/fuse_install.ogg",
	"puzzle_fail": "res://assets/audio/sfx/puzzle_fail.ogg",
	"puzzle_success": "res://assets/audio/sfx/puzzle_success.ogg",
	"victory": "res://assets/audio/sfx/victory.ogg",
	"typing": "res://assets/audio/sfx/typing.ogg",
	"footstep": "res://assets/audio/sfx/footstep.wav",
	"electrical_arc": "res://assets/audio/sfx/electrical_arc.ogg",
	"wind_gust": "res://assets/audio/sfx/wind_gust.ogg",
	"generator_clunk": "res://assets/audio/sfx/generator_clunk.ogg",
	"core_pulse": "res://assets/audio/sfx/core_pulse.ogg",
	"terminal_beep": "res://assets/audio/sfx/terminal_beep.ogg"
}

var music_player: AudioStreamPlayer
var ambience_player: AudioStreamPlayer
var sfx_players: Array[AudioStreamPlayer] = []
var current_music: String = ""
var current_environment: String = ""
var music_volume_db: float = -26.0
var ambience_volume_db: float = -31.0
var sfx_volume_db: float = -3.0
var _stream_cache: Dictionary = {}
var _next_sfx_player: int = 0
var _rng := RandomNumberGenerator.new()
var _ambient_event_timer: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	var master_bus := AudioServer.get_bus_index("Master")
	if master_bus >= 0:
		AudioServer.set_bus_mute(master_bus, false)

	music_player = AudioStreamPlayer.new()
	music_player.name = "BackgroundMusicPlayer"
	music_player.bus = "Master"
	music_player.volume_db = music_volume_db
	music_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(music_player)

	ambience_player = AudioStreamPlayer.new()
	ambience_player.name = "RoomAmbiencePlayer"
	ambience_player.bus = "Master"
	ambience_player.volume_db = ambience_volume_db
	ambience_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(ambience_player)

	for index in range(12):
		var player := AudioStreamPlayer.new()
		player.name = "SFXPlayer_%02d" % index
		player.bus = "Master"
		player.volume_db = sfx_volume_db
		player.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(player)
		sfx_players.append(player)

	# Preload streams to avoid a silent first interaction when a scene starts.
	for track_id in BGM_PATHS.keys():
		_load_audio(str(BGM_PATHS[track_id]))
	for ambience_id in AMBIENCE_PATHS.keys():
		_load_audio(str(AMBIENCE_PATHS[ambience_id]))
	for sound_id in SFX_PATHS.keys():
		_load_audio(str(SFX_PATHS[sound_id]))
	print("[AudioManager] Ready: %d BGM + %d ambience + %d SFX streams loaded." % [BGM_PATHS.size(), AMBIENCE_PATHS.size(), SFX_PATHS.size()])


func _process(delta: float) -> void:
	if current_environment.is_empty():
		return
	_ambient_event_timer -= delta
	if _ambient_event_timer > 0.0:
		return
	var events: Array = ENVIRONMENT_EVENTS.get(current_environment, [])
	if events.is_empty():
		return
	var event_id := str(events[_rng.randi_range(0, events.size() - 1)])
	var offset := -13.0
	if event_id == "door_open":
		offset = -17.0
	elif event_id == "wind_gust":
		offset = -15.0
	elif event_id == "terminal_beep":
		offset = -16.0
	elif event_id == "core_pulse":
		offset = -15.0
	play_sfx(event_id, offset)
	_ambient_event_timer = _rng.randf_range(11.0, 21.0) if current_environment != "stage2" else _rng.randf_range(8.0, 16.0)


func _load_audio(audio_path: String) -> AudioStream:
	if _stream_cache.has(audio_path):
		return _stream_cache[audio_path] as AudioStream
	if not ResourceLoader.exists(audio_path):
		push_error("[AudioManager] Audio file not found: " + audio_path)
		return null
	var stream := ResourceLoader.load(audio_path) as AudioStream
	if stream == null:
		push_error("[AudioManager] Could not decode audio: " + audio_path)
		return null
	_stream_cache[audio_path] = stream
	return stream


func _set_room_ambience(environment_id: String) -> void:
	current_environment = environment_id
	_ambient_event_timer = _rng.randf_range(5.0, 9.0)
	if ambience_player == null:
		return
	if not AMBIENCE_PATHS.has(environment_id):
		ambience_player.stop()
		ambience_player.stream = null
		return
	var stream := _load_audio(str(AMBIENCE_PATHS[environment_id]))
	if stream == null:
		return
	if stream is AudioStreamOggVorbis:
		var vorbis_stream := stream as AudioStreamOggVorbis
		vorbis_stream.loop = true
	ambience_player.stop()
	ambience_player.stream = stream
	ambience_player.volume_db = ambience_volume_db
	ambience_player.play(0.0)
	print("[AudioManager] Room ambience started: ", environment_id)


func play_music(track_id: String, restart: bool = false) -> void:
	if music_player == null:
		push_warning("[AudioManager] Music player is not initialized yet.")
		return
	if not BGM_PATHS.has(track_id):
		push_warning("[AudioManager] Unknown BGM track: " + track_id)
		return
	if current_music == track_id and music_player.playing and not restart:
		return
	var audio_path := str(BGM_PATHS[track_id])
	var stream := _load_audio(audio_path)
	if stream == null:
		return
	if stream is AudioStreamOggVorbis:
		var vorbis_stream := stream as AudioStreamOggVorbis
		vorbis_stream.loop = true
	music_player.stop()
	music_player.stream = stream
	music_player.volume_db = float(BGM_VOLUME_DB.get(track_id, music_volume_db))
	music_player.stream_paused = false
	music_player.play(0.0)
	current_music = track_id
	_set_room_ambience(track_id if AMBIENCE_PATHS.has(track_id) else "")
	print("[AudioManager] BGM started: ", track_id)


func stop_music() -> void:
	if music_player != null:
		music_player.stop()
	if ambience_player != null:
		ambience_player.stop()
	current_music = ""
	current_environment = ""


func play_sfx(sound_id: String, volume_offset_db: float = 0.0) -> void:
	if not SFX_PATHS.has(sound_id):
		push_warning("[AudioManager] Unknown SFX: " + sound_id)
		return
	var stream := _load_audio(str(SFX_PATHS[sound_id]))
	if stream == null or sfx_players.is_empty():
		return
	var chosen := sfx_players[_next_sfx_player]
	_next_sfx_player = (_next_sfx_player + 1) % sfx_players.size()
	chosen.stop()
	chosen.stream = stream
	var sound_specific_offset := -3.0 if sound_id == "pickup" else 0.0
	chosen.volume_db = sfx_volume_db + volume_offset_db + sound_specific_offset
	chosen.pitch_scale = _rng.randf_range(0.96, 1.04) if sound_id == "typing" else ( _rng.randf_range(0.97, 1.03) if sound_id == "pickup" else 1.0)
	chosen.stream_paused = false
	chosen.play(0.0)


func play_typing_tick() -> void:
	# Quiet tactile tick; intro BGM is ducked substantially below this level.
	play_sfx("typing", -6.0)


func is_music_playing() -> bool:
	return music_player != null and music_player.playing
