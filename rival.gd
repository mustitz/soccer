class_name Rival
extends Resource

const AVATARS_GRID = preload("res://assets/avatars_grid.png")
const AVATAR_SIZE = 96

@export var id: String
@export var name: String
@export var bio: String
@export var avatar: Texture2D
@export var rating: int
@export var ai_settings: Dictionary = {
	"AI": "mcts",
	"qthink": 9000000,
	"C": 1.1
}

static var _rivals: Dictionary = {}  # id -> Rival
static var _initialized: bool = false

static var _cols: int = -1
static var _rows: int = -1

static func _ensure_initialized():
	if _initialized:
		return
	_initialized = true
	_populate()

static func register(rival: Rival) -> void:
	if rival.id in _rivals:
		push_warning("Rival '%s' already exists, skipping" % rival.id)
		return
	_rivals[rival.id] = rival

static func get_all() -> Array:
	_ensure_initialized()
	return _rivals.values()

static func choose() -> Rival:
	var all = get_all()
	if all.is_empty():
		return null
	return all[randi() % all.size()]

static func _init_size():
	if _cols < 0:
		var size = AVATARS_GRID.get_size()
		_cols = int(size.x / AVATAR_SIZE)
		_rows = int(size.y / AVATAR_SIZE)

static func get_avatar(x: int, y: int) -> Texture2D:
	_init_size()

	if x < 0 or x >= _cols or y < 0 or y >= _rows:
		print("Avatar coords out of range: (%d, %d), valid: [0-%d, 0-%d]" % [x, y, _cols-1, _rows-1])
		return null

	var atlas = AtlasTexture.new()
	atlas.atlas = AVATARS_GRID
	atlas.region = Rect2(x * AVATAR_SIZE, y * AVATAR_SIZE, AVATAR_SIZE, AVATAR_SIZE)
	return atlas

static func _populate() -> void:
	var r1 = Rival.new()
	r1.id = "rookie"
	r1.name = "Rookie"
	r1.bio = "Beginner player, easy to beat"
	r1.avatar = get_avatar(0, 3)
	r1.rating = 1000
	r1.ai_settings = {"AI": "dev_0003", "qthink": 3000000, "C": 1.0}
	register(r1)

	var r2 = Rival.new()
	r2.id = "amateur"
	r2.name = "Amateur"
	r2.bio = "Decent skills, good practice"
	r2.avatar = get_avatar(1, 2)
	r2.rating = 1200
	r2.ai_settings = {"AI": "dev_0027", "qthink": 5000000, "C": 1.0}
	register(r2)

	var r3 = Rival.new()
	r3.id = "expert"
	r3.name = "Expert"
	r3.bio = "Strong opponent, tough challenge"
	r3.avatar = get_avatar(3, 1)
	r3.rating = 1500
	r3.ai_settings = {"AI": "dev_0027", "qthink": 9000000, "C": 1.1}
	register(r3)

	var r4 = Rival.new()
	r4.id = "master"
	r4.name = "Master"
	r4.bio = "Top player, very difficult to win"
	r4.avatar = get_avatar(3, 0)
	r4.rating = 1800
	r4.ai_settings = {"AI": "dev_0027", "qthink": 15000000, "C": 1.2}
	register(r4)
