extends Control

var player1_index: int = 0
var user1: TextureButton
var engine1: TextureButton
var atlas1: AtlasTexture
var tshirt1: TextureButton

var player2_index: int = 1
var user2: TextureButton
var engine2: TextureButton
var atlas2: AtlasTexture
var tshirt2: TextureButton

var alpha_min: float
var alpha_max: float
var left_first: bool = true
var random_btn: TextureButton

var board: Board

@onready var penalty_value: HSlider = find_child("PenaltyValue", true, false)
@onready var goal_value: HSlider = find_child("GoalValue", true, false)
@onready var width_value: SpinBox = find_child("WidthValue", true, false)
@onready var height_value: SpinBox = find_child("HeightValue", true, false)
@onready var start_btn: Button = find_child("StartBtn", true, false)
@onready var error_label: Label = find_child("ErrorLabel", true, false)

func _ready():
	var grid_texture = preload("res://assets/tshirt_grid.png")

	random_btn = find_child("RandomBtn", true, false)

	atlas1 = AtlasTexture.new()
	atlas1.atlas = grid_texture
	atlas1.region = Rect2(0, 0, 64, 80)

	atlas2 = AtlasTexture.new()
	atlas2.atlas = grid_texture
	atlas2.region = Rect2(64, 80, 64, 80)

	user1 = find_child("User1", true, false)
	engine1 = find_child("Engine1", true, false)
	tshirt1 = find_child("TShirt1", true, false)

	user2 = find_child("User2", true, false)
	engine2 = find_child("Engine2", true, false)
	tshirt2 = find_child("TShirt2", true, false)

	tshirt1.texture_normal = atlas1
	tshirt2.texture_normal = atlas2

	var group1 = ButtonGroup.new()
	var group2 = ButtonGroup.new()

	user1.button_group = group1
	engine1.button_group = group1

	user2.button_group = group2
	engine2.button_group = group2

	alpha_min = min(user1.modulate.a, engine1.modulate.a, user2.modulate.a, engine2.modulate.a)
	alpha_max = max(user1.modulate.a, engine1.modulate.a, user2.modulate.a, engine2.modulate.a)

	update_board()

func _on_user_1_toggled(toggled_on: bool) -> void:
	user1.modulate.a = alpha_max if toggled_on else alpha_min

func _on_engine_1_toggled(toggled_on: bool) -> void:
	engine1.modulate.a = alpha_max if toggled_on else alpha_min

func _on_user_2_toggled(toggled_on: bool) -> void:
	user2.modulate.a = alpha_max if toggled_on else alpha_min

func _on_engine_2_toggled(toggled_on: bool) -> void:
	engine2.modulate.a = alpha_max if toggled_on else alpha_min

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
	var player1_type = GameTypes.Agent.USER if user1.button_pressed else GameTypes.Agent.AI
	var player2_type = GameTypes.Agent.USER if user2.button_pressed else GameTypes.Agent.AI

	if not left_first:
		var temp = player1_type
		player1_type = player2_type
		player2_type = temp

	if random_btn.button_pressed:
		if randf() < 0.5:
			var temp = player1_type
			player1_type = player2_type
			player2_type = temp

	DesktopMain.new_game(player1_type, player2_type)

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


func _on_visibility_changed() -> void:
	update_board()
