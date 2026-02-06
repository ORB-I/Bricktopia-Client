# MainMenu.gd
extends Control

@onready var status_label = $VBoxContainer/StatusLabel

func _ready():
	status_label.text = ""
	# Optional: Check if already logged in
	if UserData.is_logged_in():
		status_label.text = "Welcome back, " + UserData.username + "!"

func _on_SignUpButton_pressed():
	get_tree().change_scene_to_file("res://SignUp.tscn")

func _on_LoginButton_pressed():
	get_tree().change_scene_to_file("res://Login.tscn")

func _on_PlayButton_pressed():
	if UserData.is_logged_in():
		get_tree().change_scene_to_file("res://Lobby.tscn")
	else:
		status_label.text = "Please sign up or log in first!"


func _on_StartGameButton_pressed() -> void:
	pass # Replace with function body.
