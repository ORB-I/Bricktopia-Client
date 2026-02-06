# SignUp.gd
extends Control

@onready var username_input = $VBoxContainer/UsernameInput
@onready var password_input = $VBoxContainer/PasswordInput
@onready var confirm_password_input = $VBoxContainer/ConfirmPasswordInput
@onready var status_label = $VBoxContainer/StatusLabel

func _ready():
	status_label.text = ""
	username_input.grab_focus()
	
	# Make password fields secret
	password_input.secret = true
	confirm_password_input.secret = true

func _on_CreateAccountButton_pressed():
	var username = username_input.text.strip_edges()
	var password = password_input.text
	var confirm_password = confirm_password_input.text
	
	# Validation
	if username.length() < 3:
		status_label.text = "❌ Username must be at least 3 characters"
		return
	
	if password.length() < 3:
		status_label.text = "❌ Password must be at least 3 characters"
		return
	
	if password != confirm_password:
		status_label.text = "❌ Passwords don't match"
		return
	
	status_label.text = "Creating account..."
	
	var result = await NetworkManager.signup(username, password)
	
	if result.get("success", false) or result.has("token"):
		# Save auth data
		UserData.username = username
		UserData.user_id = result.get("user_id", "")
		UserData.coins = result.get("coins", 100)
		UserData.level = result.get("level", 1)
		UserData.auth_token = result.get("token", "")
		
		status_label.text = "✅ Account created!\nWelcome, %s!" % username
		
		# Auto-redirect to main menu after 1 second
		await get_tree().create_timer(1.0).timeout
		get_tree().change_scene_to_file("res://MainMenu.tscn")
	else:
		var error_msg = result.get("error", result.get("detail", "Account creation failed"))
		if error_msg is Array:
			error_msg = str(error_msg)
			status_label.text = "❌ " + str(error_msg)

func _on_BackButton_pressed():
	get_tree().change_scene_to_file("res://MainMenu.tscn")

# Allow Enter key to submit
func _on_ConfirmPasswordInput_text_submitted(new_text):
	_on_CreateAccountButton_pressed()
