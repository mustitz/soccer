extends Control

var parent
var slot: int

@onready var flow: HFlowContainer = find_child("RivalsFlow", true, false)

const USER_ICON = preload("res://assets/user.png")

func init(parent, slot: int):
	self.parent = parent
	self.slot = slot

func _ready():
	if not is_instance_valid(flow):
		print("Error: RivalsFlow not found")
		return

	add_card(null, "User", USER_ICON)

	var rivals = Rival.get_all()
	for r in rivals:
		add_card(r, r.name, r.avatar, r.rating)

func add_card(rival: Rival, name: String, avatar: Texture2D, rating: int = 0):
	var vbox = VBoxContainer.new()
	vbox.set("theme_override_constants/separation", 5)

	var btn = TextureButton.new()
	btn.texture_normal = avatar
	btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	btn.ignore_texture_size = true
	btn.custom_minimum_size = Vector2(96, 96)
	btn.pressed.connect(_on_rival_selected.bind(rival))
	vbox.add_child(btn)

	var name_lbl = Label.new()
	name_lbl.text = name
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.theme_type_variation = "CardName"
	vbox.add_child(name_lbl)

	if rating > 0:
		var rating_lbl = Label.new()
		rating_lbl.text = str(rating)
		rating_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rating_lbl.theme_type_variation = "CardRating"
		vbox.add_child(rating_lbl)

	flow.add_child(vbox)

func _on_rival_selected(rival: Rival):
	parent.set_rival(slot, rival)
	queue_free()

func _on_back_btn_pressed():
	queue_free()
