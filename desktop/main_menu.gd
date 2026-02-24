extends Control

func _on_new_game_btn_pressed():
	var rival = Rival.choose()
	var scene = DesktopMain.set_scene("res://desktop/new_game_dlg.tscn")
	scene.init(null, rival)

func _on_exit_btn_pressed():
	DesktopMain.set_scene("res://desktop/exit_dlg.tscn")
