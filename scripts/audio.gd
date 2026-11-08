extends Node
## Менеджер звуков. Автозагрузка. play(name), play_rand(names), play_3d(pos, name).

const POOL_2D := 12
const POOL_3D := 24

const MUSIC_TRACKS := [
	"Ian-Aisling-Pure-Vibrance.mp3",
	"Simon-Folwar-My-Little-World.mp3",
]
const MUSIC_VOLUME_DB := -10.0

var _music_player: AudioStreamPlayer
var _music_index := 0

var _pool_2d: Array[AudioStreamPlayer] = []
var _pool_3d: Array[AudioStreamPlayer3D] = []
var _idx_2d := 0
var _idx_3d := 0
var _cache: Dictionary = {}


func _ready() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.volume_db = MUSIC_VOLUME_DB
	_music_player.finished.connect(_play_next_music)
	add_child(_music_player)
	call_deferred("_play_next_music")
	for i in POOL_2D:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool_2d.append(p)
	for i in POOL_3D:
		var p3 := AudioStreamPlayer3D.new()
		p3.max_distance = 40.0
		p3.unit_size = 8.0
		add_child(p3)
		_pool_3d.append(p3)


func _play_next_music() -> void:
	if MUSIC_TRACKS.is_empty():
		return
	var name: String = MUSIC_TRACKS[_music_index]
	_music_index = (_music_index + 1) % MUSIC_TRACKS.size()
	var s := _get_stream(name)
	if s == null:
		return
	_music_player.stream = s
	_music_player.play()


func _get_stream(name: String) -> AudioStream:
	if _cache.has(name):
		return _cache[name]
	var path := "res://Assets/%s" % name
	if not ResourceLoader.exists(path):
		push_warning("[Audio] missing: " + path)
		return null
	var s: AudioStream = load(path)
	_cache[name] = s
	return s


func play(name: String, volume_db := 0.0) -> void:
	var s := _get_stream(name)
	if s == null:
		return
	var p := _pool_2d[_idx_2d]
	_idx_2d = (_idx_2d + 1) % POOL_2D
	p.stream = s
	p.volume_db = volume_db
	p.play()


func play_rand(names: Array, volume_db := 0.0) -> void:
	if names.is_empty():
		return
	play(names[randi() % names.size()], volume_db)


func play_3d(pos: Vector3, name: String, volume_db := 0.0) -> void:
	var s := _get_stream(name)
	if s == null:
		return
	var p := _pool_3d[_idx_3d]
	_idx_3d = (_idx_3d + 1) % POOL_3D
	p.stream = s
	p.global_position = pos
	p.volume_db = volume_db
	p.play()


func play_3d_rand(pos: Vector3, names: Array, volume_db := 0.0) -> void:
	if names.is_empty():
		return
	play_3d(pos, names[randi() % names.size()], volume_db)
