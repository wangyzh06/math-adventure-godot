extends Node
## 音频管理：BGM 循环、SFX 池、角色配音与 BGM 自动闪避（Auto-Ducking）。

const BGM_DB := -12.0
const SFX_DB := -5.0
const VOICE_DB := -1.0

var _bgm_player: AudioStreamPlayer
var _voice_player: AudioStreamPlayer
var _sfx_pool: Array = []
var _sfx_idx := 0
var _cache: Dictionary = {}
var _bgm_name := ""
var _duck_tween: Tween
var _bgm_tween: Tween


func _ready() -> void:
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.bus = "Master"
	_bgm_player.volume_db = BGM_DB
	add_child(_bgm_player)
	_voice_player = AudioStreamPlayer.new()
	_voice_player.bus = "Master"
	_voice_player.volume_db = VOICE_DB
	add_child(_voice_player)
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		p.volume_db = SFX_DB
		add_child(p)
		_sfx_pool.append(p)
	GameState.changed.connect(_on_state_changed)


func _stream(path: String) -> AudioStream:
	if _cache.has(path):
		return _cache[path]
	var s: AudioStream = null
	if ResourceLoader.exists(path):
		s = load(path)
	_cache[path] = s
	return s


func play_bgm(name: String) -> void:
	_bgm_name = name
	if not GameState.bgm_enabled:
		_bgm_player.stop()
		return
	var path := "res://assets/audio/bgm_%s.mp3" % name
	var s := _stream(path)
	if s == null:
		return
	if s is AudioStreamMP3:
		s.loop = true
	if _bgm_player.playing and _bgm_player.stream == s:
		return
	_bgm_player.stream = s
	_bgm_player.volume_db = -34.0
	_bgm_player.play()
	if _bgm_tween != null and _bgm_tween.is_valid():
		_bgm_tween.kill()
	_bgm_tween = create_tween()
	_bgm_tween.tween_property(_bgm_player, "volume_db", BGM_DB, 0.8)


func stop_bgm() -> void:
	_bgm_name = ""
	if _bgm_tween != null and _bgm_tween.is_valid():
		_bgm_tween.kill()
	_bgm_tween = create_tween()
	_bgm_tween.tween_property(_bgm_player, "volume_db", -50.0, 0.4)
	_bgm_tween.tween_callback(_bgm_player.stop)


func _on_state_changed() -> void:
	if not GameState.bgm_enabled:
		if _bgm_player.playing:
			_bgm_player.stop()
	elif _bgm_name != "" and not _bgm_player.playing:
		play_bgm(_bgm_name)


func play_sfx(name: String, pitch: float = 1.0, volume_db: float = 0.0) -> void:
	if not GameState.sfx_enabled:
		return
	var path := "res://assets/audio/%s.wav" % name
	var s := _stream(path)
	if s == null:
		return
	var p: AudioStreamPlayer = _sfx_pool[_sfx_idx]
	_sfx_idx = (_sfx_idx + 1) % _sfx_pool.size()
	p.stream = s
	p.pitch_scale = pitch
	p.volume_db = SFX_DB + volume_db
	p.play()


func play_voice(prefix: String, line: String) -> void:
	if not GameState.voice_enabled:
		return
	var path := "res://assets/audio/v_%s_%s.mp3" % [prefix, line]
	var s := _stream(path)
	if s == null:
		return
	_voice_player.stream = s
	_voice_player.play()
	var dur: float = 1.6
	if s is AudioStreamMP3:
		dur = s.get_length()
	duck_bgm(dur + 0.2)


func duck_bgm(seconds: float) -> void:
	if _bgm_tween != null and _bgm_tween.is_valid():
		_bgm_tween.kill()
	if not _bgm_player.playing:
		return
	_bgm_tween = create_tween()
	_bgm_tween.tween_property(_bgm_player, "volume_db", -26.0, 0.15)
	_bgm_tween.tween_interval(max(0.2, seconds))
	_bgm_tween.tween_property(_bgm_player, "volume_db", BGM_DB, 0.5)
