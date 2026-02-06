# Login.gd
extends Control

@onready var username_input = $VBoxContainer/UsernameInput
@onready var password_input = $VBoxContainer/PasswordInput
@onready var status_label = $VBoxContainer/StatusLabel

func _ready():
	status_label.text = ""
	username_input.grab_focus()
	
	# Make password field secret
	password_input.secret = true

func _on_LoginButton_pressed():
	var username = username_input.text.strip_edges()
	var password = password_input.text
	
	if username.length() < 3:
		status_label.text = "❌ Username must be at least 3 characters"
		return
	
	if password.length() == 0:
		status_label.text = "❌ Please enter your password"
		return
	
	status_label.text = "Logging in..."
	
	var result = await NetworkManager.login(username, password)
	
	if result.get("success", false) or result.has("token"):
		# Save auth data
		UserData.username = username
		UserData.user_id = result.get("user_id", "")
		UserData.coins = result.get("coins", 100)
		UserData.level = result.get("level", 1)
		UserData.auth_token = result.get("token", "")
		
		status_label.text = "✅ Welcome back, %s!" % username
		
		# Auto-redirect to main menu after 1 second
		await get_tree().create_timer(1.0).timeout
		get_tree().change_scene_to_file("res://MainMenu.tscn")
	else:
		var error_msg = result.get("error", result.get("detail", "Login failed"))
		status_label.text = "❌ " + error_msg
		
		# Clear password on failed attempt
		password_input.text = ""
		password_input.grab_focus()

func _on_BackButton_pressed():
	get_tree().change_scene_to_file("res://MainMenu.tscn")

# Allow Enter key to submit
func _on_PasswordInput_text_submitted(new_text):
	_on_LoginButton_pressed()
