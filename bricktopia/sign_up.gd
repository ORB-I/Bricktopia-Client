# SignUp.gd
extends Control

@onready var username_input = $VBoxContainer/UsernameInput
@onready var status_label = $VBoxContainer/StatusLabel
var http_request = HTTPRequest.new()

func _ready():
	add_child(http_request)
	http_request.request_completed.connect(_on_request_completed)
	status_label.text = ""
	username_input.grab_focus()  # Focus on input field

func _on_CreateAccountButton_pressed():
	var username = username_input.text.strip_edges()
	
	status_label.text = "Creating account..."
	var result = await NetworkManager.signup(username)
	
	if result.get("success", false):
		# Save to UserData
		UserData.save_from_response(result, username)
		status_label.text = "✅ " + result.get("message", "Account created!")
	else:
		status_label.text = "❌ " + result.get("error", result.get("message", "Failed"))

func _on_request_completed(result, response_code, headers, body):
	if result == HTTPRequest.RESULT_SUCCESS:
		var json = JSON.new()
		if json.parse(body.get_string_from_utf8()) == OK:
			var response = json.get_data()
			
			if response.get("success", false):
				# Save to UserData static class
				UserData.save_from_response(response, username_input.text)
				
				var coins = response.get("coins", 100)
				status_label.text = "✅ Account created!\nWelcome, %s!\nYou start with %d coins." % [username_input.text, coins]
				
				# Auto-redirect to game after 2 seconds
				await get_tree().create_timer(2.0).timeout
				get_tree().change_scene_to_file("res://GameWorld.tscn")
			else:
				status_label.text = "❌ " + response.get("message", "Account creation failed")
		else:
			status_label.text = "❌ Server error (invalid JSON)"
	else:
		status_label.text = "❌ Connection failed (code: %d)" % result

func _on_BackButton_pressed():
	get_tree().change_scene_to_file("res://MainMenu.tscn")

# Allow Enter key to submit
func _on_UsernameInput_text_submitted(new_text):
	_on_CreateAccountButton_pressed()
