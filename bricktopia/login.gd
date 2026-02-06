extends Control

@onready var username_input = $VBoxContainer/UsernameInput
@onready var status_label = $VBoxContainer/StatusLabel

func _ready():
	status_label.text = ""
	username_input.grab_focus()  # Auto-focus on username field

func _on_LoginButton_pressed():
	var username = username_input.text.strip_edges()
	
	if username == "":
		status_label.text = "❌ Please enter a username"
		return
	
	status_label.text = "Logging in..."
	
	# Use NetworkManager ONLY
	var result = await NetworkManager.login(username)
	
	if result.get("success", false):
		# Save user data
		UserData.save_from_response(result, username)
		
		var message = result.get("message", "Welcome back!")
		var coins = result.get("coins", 100)
		var level = result.get("level", 1)
		
		status_label.text = "✅ %s\n💰 Coins: %d | ⭐ Level: %d" % [message, coins, level]
		
		# Optional: Auto-redirect after 2 seconds
		await get_tree().create_timer(2.0).timeout
		get_tree().change_scene_to_file("res://MainMenu.tscn")  # Or GameWorld when ready
		
	else:
		# Show error
		var error_msg = result.get("error", result.get("message", "Login failed"))
		status_label.text = "❌ " + error_msg

func _on_BackButton_pressed():
	get_tree().change_scene_to_file("res://MainMenu.tscn")

# Allow Enter key to submit
func _on_UsernameInput_text_submitted(new_text):
	_on_LoginButton_pressed()
