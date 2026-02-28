extends Control
class_name Protocol

const TSHIRT_GRID = preload("res://assets/tshirt_grid.png")
const USER_ICON = preload("res://assets/user.png")

var board: Board
var rival1: Rival = null
var rival2: Rival = null
var my_params: Dictionary = {}

@onready var resign_btn: Button = $MarginContainer/VBoxContainer/Tail/Half1/ResignBtn
@onready var new_game_btn: Button = $MarginContainer/VBoxContainer/Tail/Half1/NewGameBtn
@onready var undo_btn: Button = $MarginContainer/VBoxContainer/Tail/Half2/UndoBtn
@onready var menu_btn: Button = $MarginContainer/VBoxContainer/Tail/Half2/MenuBtn
@onready var first_btn: Button = $MarginContainer/VBoxContainer/Navigator/FirstBtn
@onready var prev_move_btn: Button = $MarginContainer/VBoxContainer/Navigator/PrevMoveBtn
@onready var prev_step_btn: Button = $MarginContainer/VBoxContainer/Navigator/PrevStepBtn
@onready var next_step_btn: Button = $MarginContainer/VBoxContainer/Navigator/NextStepBtn
@onready var next_move_btn: Button = $MarginContainer/VBoxContainer/Navigator/NextMoveBtn
@onready var last_btn: Button = $MarginContainer/VBoxContainer/Navigator/LastBtn
@onready var move_grid: MoveGrid = $MarginContainer/VBoxContainer/Panel2/ScrollContainer/MoveGrid
@onready var shirt1: TextureRect = $MarginContainer/VBoxContainer/Head/Half1/Player1Box/Shirt1
@onready var avatar1: TextureRect = $MarginContainer/VBoxContainer/Head/Half1/Player1Box/Avatar1
@onready var name1: Label = $MarginContainer/VBoxContainer/Head/Half1/Player1Box/Info1/Name1
@onready var rating1: Label = $MarginContainer/VBoxContainer/Head/Half1/Player1Box/Info1/Rating1
@onready var shirt2: TextureRect = $MarginContainer/VBoxContainer/Head/Half2/Player2Box/Shirt2
@onready var avatar2: TextureRect = $MarginContainer/VBoxContainer/Head/Half2/Player2Box/Avatar2
@onready var name2: Label = $MarginContainer/VBoxContainer/Head/Half2/Player2Box/Info2/Name2
@onready var rating2: Label = $MarginContainer/VBoxContainer/Head/Half2/Player2Box/Info2/Rating2

func _ready():
	add_to_group("protocol")
	setup_player_info()
	update()

static func get_protocol() -> Protocol:
	return GameTypes.get_singleton_from_group("protocol") as Protocol

func init(r1: Rival, r2: Rival, params: Dictionary = {}):
	rival1 = r1
	rival2 = r2
	my_params = params

func update_board() -> bool:
	if not is_instance_valid(board) or not board.is_inside_tree():
		board = Board.get_board()
	return board != null

func update():
	undo_btn.disabled = false
	first_btn.disabled = false
	last_btn.disabled = false
	prev_move_btn.disabled = false
	prev_step_btn.disabled = false
	next_step_btn.disabled = false
	next_move_btn.disabled = false

	if not update_board():
		return

	undo_btn.disabled = is_undo_disabled()
	first_btn.disabled = board.ihistory == 0
	last_btn.disabled = board.ihistory == -1
	prev_move_btn.disabled = board.ihistory == 0
	prev_step_btn.disabled = board.ihistory == 0
	next_step_btn.disabled = board.ihistory == -1
	next_move_btn.disabled = board.ihistory == -1

	move_grid.update()

	var state = board.engine.get_game_state()
	var is_resign = board.player1 == GameTypes.Agent.NONE and board.player2 == GameTypes.Agent.NONE
	var is_finished = state.status != board.engine.GAME_IN_PROGRESS or is_resign
	var is_ai_vs_ai = rival1 != null and rival2 != null

	var show_game_btns = is_finished or is_ai_vs_ai
	resign_btn.visible = not show_game_btns
	undo_btn.visible = not show_game_btns
	new_game_btn.visible = show_game_btns
	menu_btn.visible = show_game_btns
	resign_btn.disabled = is_resign_disabled()

func set_ihistory(new_ihistory: int) -> void:
	board.ihistory = new_ihistory
	board.queue_redraw()
	update()

func is_undo_disabled() -> bool:
	var agent = board.get_current_agent()
	if agent != GameTypes.Agent.USER:
		return true

	var qsteps = board.history.size()
	if qsteps == 0:
		return true

	var state = board.engine.get_game_state()
	var player = GameTypes.Player.RED if state.active_player == 1 else GameTypes.Player.BLUE

	var last_step = board.history[qsteps - 1]
	return last_step.player != player

func is_resign_disabled() -> bool:
	var agent = board.get_current_agent()
	return agent != GameTypes.Agent.USER

func _on_resign_btn_pressed() -> void:
	if not update_board():
		return
	board.resign()

func _on_undo_btn_pressed() -> void:
	if not update_board():
		return
	board._cancel_move()

func _on_first_btn_pressed() -> void:
	if not update_board():
		return

	set_ihistory(0)

func _on_last_btn_pressed() -> void:
	if not update_board():
		return

	set_ihistory(-1)

func _on_prev_move_btn_pressed() -> void:
	if not update_board():
		return

	if board.ihistory == 0:
		push_error("Cannot go to previous move: already at first position")
		return

	var current_idx: int = board.ihistory - 1 if board.ihistory != -1 else board.history.size() - 1
	if current_idx < 0:
		push_error("Cannot go to previous move: history is empty")
		return

	var current_player: GameTypes.Player = board.history[current_idx].player

	while current_idx > 0 and board.history[current_idx - 1].player == current_player:
		current_idx -= 1

	set_ihistory(current_idx)

func _on_prev_step_btn_pressed() -> void:
	if not update_board():
		return

	if board.ihistory == 0:
		push_error("Cannot go to previous step: already at first position")
		return

	if board.ihistory == -1:
		set_ihistory(board.history.size() - 1)
	else:
		set_ihistory(board.ihistory - 1)

func _on_next_step_btn_pressed() -> void:
	if not update_board():
		return

	if board.ihistory == -1:
		push_error("Cannot go to next step: already at current position")
		return

	var new_ihistory: int = board.ihistory + 1
	if new_ihistory >= board.history.size():
		new_ihistory = -1

	set_ihistory(new_ihistory)

func _on_next_move_btn_pressed() -> void:
	if not update_board():
		return

	if board.ihistory == -1:
		push_error("Cannot go to next move: already at current position")
		return

	var current_idx: int = board.ihistory
	var current_player: GameTypes.Player = board.history[current_idx].player

	while current_idx < board.history.size() - 1 and board.history[current_idx + 1].player == current_player:
		current_idx += 1

	current_idx += 1
	if current_idx >= board.history.size():
		current_idx = -1

	set_ihistory(current_idx)

func create_tshirt(tshirt_index: int) -> AtlasTexture:
	var atlas = AtlasTexture.new()
	atlas.atlas = TSHIRT_GRID
	atlas.region = Rect2(tshirt_index * 64, tshirt_index * 80, 64, 80)
	return atlas

func setup_player_info():
	shirt1.texture = create_tshirt(GameTypes.RED_TSHIRT)
	avatar1.texture = rival1.avatar if rival1 else USER_ICON
	name1.text = rival1.name if rival1 else "User"
	rating1.text = str(rival1.rating) if rival1 else " -"

	shirt2.texture = create_tshirt(GameTypes.BLUE_TSHIRT)
	avatar2.texture = rival2.avatar if rival2 else USER_ICON
	name2.text = rival2.name if rival2 else "User"
	rating2.text = str(rival2.rating) if rival2 else " -"

func _on_new_game_btn_pressed() -> void:
	if update_board():
		board.stop_game()
	var scene = DesktopMain.set_scene("res://desktop/new_game_dlg.tscn")
	scene.init(rival1, rival2, my_params)

func _on_menu_btn_pressed() -> void:
	if update_board():
		board.clear_board()
	DesktopMain.set_scene("res://desktop/main_menu.tscn")
