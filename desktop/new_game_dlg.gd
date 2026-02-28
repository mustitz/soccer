extends Control

var player1_index: int = GameTypes.RED_TSHIRT
var player1: TextureButton
var atlas1: AtlasTexture
var tshirt1: TextureButton

var player2_index: int = GameTypes.BLUE_TSHIRT
var player2: TextureButton
var atlas2: AtlasTexture
var tshirt2: TextureButton

var left_first: bool = true
var random_btn: TextureButton

var rival1: Rival
var rival2: Rival
var my_params: Dictionary = {}

var board: Board

@onready var penalty_value: HSlider = find_child("PenaltyValue", true, false)
@onready var goal_value: HSlider = find_child("GoalValue", true, false)
@onready var width_value: SpinBox = find_child("WidthValue", true, false)
@onready var height_value: SpinBox = find_child("HeightValue", true, false)
@onready var start_btn: Button = find_child("StartBtn", true, false)
@onready var error_label: Label = find_child("ErrorLabel", true, false)
@onready var player1_text: Label = find_child("Player1Text", true, false)
@onready var player2_text: Label = find_child("Player2Text", true, false)

func _ready():
	var grid_texture = preload("res://assets/tshirt_grid.png")

	random_btn = find_child("RandomBtn", true, false)

	atlas1 = AtlasTexture.new()
	atlas1.atlas = grid_texture
	atlas1.region = Rect2(0, 0, 64, 80)

	atlas2 = AtlasTexture.new()
	atlas2.atlas = grid_texture
	atlas2.region = Rect2(64, 80, 64, 80)

	player1 = find_child("Player1", true, false)
	tshirt1 = find_child("TShirt1", true, false)

	player2 = find_child("Player2", true, false)
	tshirt2 = find_child("TShirt2", true, false)

	tshirt1.texture_normal = atlas1
	tshirt2.texture_normal = atlas2

	if rival1:
		player1.texture_normal = rival1.avatar
		player1_text.text = rival1.name
	else:
		player1_text.text = "User"

	if rival2:
		player2.texture_normal = rival2.avatar
		player2_text.text = rival2.name
	else:
		player2_text.text = "User"

	set_params(my_params)
	update_board()

func init(r1: Rival, r2: Rival, params: Dictionary = {}):
	rival1 = r1
	rival2 = r2
	my_params = params

func set_params(params: Dictionary):
	if params.has("random"):
		random_btn.button_pressed = params["random"]
	if params.has("left_first"):
		left_first = params["left_first"]
	if params.has("penalty"):
		penalty_value.value = params["penalty"]
	if params.has("goal"):
		goal_value.value = params["goal"]
	if params.has("width"):
		width_value.value = params["width"]
	if params.has("height"):
		height_value.value = params["height"]

func get_params() -> Dictionary:
	return {
		"random": random_btn.button_pressed,
		"left_first": left_first,
		"penalty": int(penalty_value.value),
		"goal": int(goal_value.value),
		"width": int(width_value.value),
		"height": int(height_value.value)
	}

func update_t_shirt():
	if random_btn.button_pressed:
		if left_first:
			atlas1.region = Rect2(player1_index * 64, player2_index * 80, 64, 80)
			atlas2.region = Rect2(player2_index * 64, player1_index * 80, 64, 80)
		else:
			atlas1.region = Rect2(player2_index * 64, player1_index * 80, 64, 80)
			atlas2.region = Rect2(player1_index * 64, player2_index * 80, 64, 80)
	else:
		if left_first:
			atlas1.region = Rect2(player1_index * 64, player1_index * 80, 64, 80)
			atlas2.region = Rect2(player2_index * 64, player2_index * 80, 64, 80)
		else:
			atlas1.region = Rect2(player2_index * 64, player2_index * 80, 64, 80)
			atlas2.region = Rect2(player1_index * 64, player1_index * 80, 64, 80)

func _on_t_shirt_1_pressed() -> void:
	left_first = !left_first
	update_t_shirt()

func _on_t_shirt_2_pressed() -> void:
	left_first = !left_first
	update_t_shirt()

func _on_random_btn_toggled(_toggled_on: bool) -> void:
	update_t_shirt()

func _on_start_btn_pressed() -> void:
	var as_is: bool = left_first
	if random_btn.button_pressed and randf() < 0.5:
		as_is = not as_is

	var params = get_params()

	if as_is:
		DesktopMain.new_game(rival1, rival2, params)
	else:
		DesktopMain.new_game(rival2, rival1, params)

func _on_rule_changed(_value: float) -> void:
	update_board()

func validate_params(penalty: int, goal: int, width: int, height: int) -> String:
	var width_lines: int = width + 1
	var height_lines: int = height + 1

	if goal + 3 > width_lines:
		return "Goal too wide for field width"

	if penalty >= width_lines >> 1:
		return "Penalty too large for field width"

	if penalty >= height_lines >> 1:
		return "Penalty too large for field height"

	return ""

func update_board() -> void:
	if not is_node_ready():
		return

	if not is_instance_valid(board) or not board.is_inside_tree():
		board = Board.get_board()

	if board == null:
		print("QAZWSX: update_board - board not found")
		return

	var penalty: int = int(penalty_value.value)
	var goal: int = int(goal_value.value)
	var width: int = int(width_value.value)
	var height: int = int(height_value.value)

	print("QAZWSX: update_board - penalty=", penalty, " goal=", goal, " width=", width, " height=", height)

	var error_msg = validate_params(penalty, goal, width, height)
	if error_msg != "":
		error_label.text = error_msg
		start_btn.disabled = true
		return

	board.board_width = width
	board.board_height = height
	board.goal_width = goal
	board.free_kick_len = penalty
	var result = board.new_game()
	if result != 0:
		error_label.text = "Invalid parameters (error %d)" % result
		start_btn.disabled = true
		return

	error_label.text = ""
	start_btn.disabled = false
	board.update_size()


const USER_ICON = preload("res://assets/user.png")

func pick_rival(slot: int):
	var scene = load("res://desktop/rival_dlg.tscn")
	var dlg = scene.instantiate()
	add_child(dlg)
	dlg.init(self, slot)

func _on_player1_pressed():
	pick_rival(1)

func _on_player2_pressed():
	pick_rival(2)

func set_rival(slot: int, rival: Rival):
	var btn = player1 if slot == 1 else player2
	var lbl = player1_text if slot == 1 else player2_text

	if slot == 1:
		rival1 = rival
	else:
		rival2 = rival

	btn.texture_normal = rival.avatar if rival else USER_ICON
	lbl.text = rival.name if rival else "User"

func _on_visibility_changed() -> void:
	update_board()
