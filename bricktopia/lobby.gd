extends Control

@onready var room_code_input = $VBoxContainer/HBoxContainer/RoomCodeInput
@onready var status_label = $VBoxContainer/StatusLabel
@onready var player_list_label = $VBoxContainer/PlayerListLabel
@onready var start_game_button = $VBoxContainer/StartGameButton
@onready var copy_code_button = $VBoxContainer/CopyCodeButton

var refresh_timer = Timer.new()
var is_in_room = false
var current_room_id = ""
var last_player_count = 0

func _ready():
	add_child(refresh_timer)
	refresh_timer.timeout.connect(_refresh_room_status)
	refresh_timer.wait_time = 2.0
	
	start_game_button.visible = false
	copy_code_button.visible = false
	
	if UserData.is_logged_in():
		status_label.text = "Logged in as: " + UserData.username
	else:
		status_label.text = "Please login first!"
		player_list_label.text = ""

func _on_CreateRoomButton_pressed():
	print("=== CREATE ROOM BUTTON PRESSED ===")
	print("1. UserData.is_logged_in(): ", UserData.is_logged_in())
	print("2. UserData.user_id: '", UserData.user_id, "'")
	print("3. UserData.auth_token: '", UserData.auth_token, "'")
	print("4. UserData.username: '", UserData.username, "'")
	
	if not UserData.is_logged_in():
		status_label.text = "❌ Please login first"
		print("❌ ERROR: User not logged in!")
		return
	
	status_label.text = "Creating room..."
	print("5. Sending create room request...")
	
	# FIXED: No parameter needed
	var result = await NetworkManager.create_room()
	print("6. Create room result: ", result)
	
	if result.get("success", false):
		print("✅ SUCCESS! Room created")
		var room_code = result.get("room_id", "")
		var photon_room = result.get("photon_room", "")
		var players = result.get("players", [])
		
		print("7. Room code: ", room_code)
		print("8. Photon room: ", photon_room)
		print("9. Players: ", players)
		
		UserData.join_room({
			"room_id": room_code,
			"photon_room": photon_room,
			"is_host": true
		})
		
		current_room_id = room_code
		is_in_room = true
		
		status_label.text = "✅ Room created!\nCode: %s" % room_code
		copy_code_button.visible = true
		start_game_button.visible = true
		start_game_button.text = "Start Game (Host)"
		
		refresh_timer.start()
		_update_player_list(players)
		
	else:
		print("❌ ERROR: Room creation failed")
		var error_msg = NetworkManager.handle_network_error(result)
		status_label.text = "❌ " + error_msg
		print("Error details: ", result)

func _on_JoinRoomButton_pressed():
	var room_code = room_code_input.text.strip_edges().to_lower()
	
	if not UserData.is_logged_in():
		status_label.text = "❌ Please login first"
		return
	
	if room_code.length() != 6:
		status_label.text = "❌ Room code must be 6 characters"
		return
	
	status_label.text = "Joining room..."
	
	# FIX: Join room needs player_id in the request body
	var result = await NetworkManager.join_room(room_code)
	
	if result.get("success", false):
		var photon_room = result.get("photon_room", "")
		var players = result.get("players", [])
		
		UserData.join_room({
			"room_id": room_code,
			"photon_room": photon_room,
			"is_host": false
		})
		
		current_room_id = room_code
		is_in_room = true
		
		status_label.text = "✅ Joined room!"
		copy_code_button.visible = true
		start_game_button.visible = false
		
		refresh_timer.start()
		_update_player_list(players)
		
	else:
		status_label.text = "❌ " + NetworkManager.handle_network_error(result)

func _refresh_room_status():
	if not is_in_room or not UserData.is_in_room() or current_room_id == "":
		refresh_timer.stop()
		is_in_room = false
		start_game_button.visible = false
		copy_code_button.visible = false
		return
	
	var result = await NetworkManager.get_room_info(current_room_id)
	
	if result.get("success", false):
		var players = result.get("players", [])
		var room_state = result.get("state", {})
		
		# FIX: Check if players array exists
		if players is Array:
			if players.size() != last_player_count:
				_update_player_list(players)
				
				if players.size() > last_player_count:
					status_label.text = "✅ Player joined!"
				elif players.size() < last_player_count:
					status_label.text = "⚠️ Player left"
				
				await get_tree().create_timer(1.0).timeout
				status_label.text = "Room: " + current_room_id
				
				last_player_count = players.size()
			
			# FIX: Check if game started
			if room_state is Dictionary and room_state.get("started", false):
				status_label.text = "🎮 Game starting..."
				await get_tree().create_timer(2.0).timeout
				get_tree().change_scene_to_file("res://GameWorld.tscn")
			
	else:
		status_label.text = "❌ Room no longer exists"
		_leave_room_cleanup()

func _update_player_list(players: Array):
	if not players is Array:
		player_list_label.text = "No players in room"
		return
	
	if players.size() == 0:
		player_list_label.text = "No players in room"
		return
	
	var player_text = "Players (%d/8):\n" % players.size()
	
	for i in range(players.size()):
		var player_id = players[i]
		var player_display = "Player %d" % (i + 1)
		
		# FIX: Convert to string for comparison
		if str(player_id) == str(UserData.user_id):
			player_display = "👤 You"
		
		# FIX: First player in array is host
		if i == 0:
			player_display += " 👑"
		
		player_text += "• " + player_display + "\n"
	
	player_list_label.text = player_text

func _on_StartGameButton_pressed():
	if not UserData.is_host:
		return
	
	status_label.text = "Starting game..."
	
	# FIX: send_game_action needs player_id parameter
	var result = await NetworkManager.send_game_action("start_game", {})
	
	if result.get("success", false):
		status_label.text = "✅ Game started! Loading..."
		await get_tree().create_timer(2.0).timeout
		get_tree().change_scene_to_file("res://GameWorld.tscn")
	else:
		status_label.text = "❌ " + NetworkManager.handle_network_error(result)

func _on_CopyCodeButton_pressed():
	if current_room_id != "":
		DisplayServer.clipboard_set(current_room_id)
		status_label.text = "✅ Code copied to clipboard!"
		await get_tree().create_timer(1.0).timeout
		status_label.text = "Room: " + current_room_id

func _on_BackButton_pressed():
	_leave_room_cleanup()
	get_tree().change_scene_to_file("res://MainMenu.tscn")

func _leave_room_cleanup():
	refresh_timer.stop()
	
	# TODO: Implement leave_room endpoint in backend
	# NetworkManager.leave_room(current_room_id)
	
	UserData.leave_room()
	is_in_room = false
	current_room_id = ""
	last_player_count = 0
	start_game_button.visible = false
	copy_code_button.visible = false
	player_list_label.text = ""

func _on_RoomCodeInput_text_submitted(new_text):
	_on_JoinRoomButton_pressed()

func _notification(what):
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_visible_in_tree():
		if is_in_room:
			_refresh_room_status()
