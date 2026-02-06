extends Control

@onready var room_code_input = $VBoxContainer/HBoxContainer/RoomCodeInput
@onready var status_label = $VBoxContainer/StatusLabel
@onready var player_list_label = $VBoxContainer/PlayerListLabel
@onready var start_game_button = $VBoxContainer/StartGameButton

# Polling system
var refresh_timer = Timer.new()
var is_in_room = false
var current_room_id = ""
var last_player_count = 0

func _ready():
	# Setup refresh timer
	add_child(refresh_timer)
	refresh_timer.timeout.connect(_refresh_room_status)
	refresh_timer.wait_time = 2.0  # Update every 2 seconds
	
	# Hide start button initially (only host can see it)
	start_game_button.visible = false
	
	# Show current player if logged in
	if UserData.is_logged_in():
		status_label.text = "Logged in as: " + UserData.username
	else:
		status_label.text = "Please login first!"
		player_list_label.text = ""

func _on_CreateRoomButton_pressed():
	if not UserData.is_logged_in():
		status_label.text = "❌ Please login first"
		return
	
	status_label.text = "Creating room..."
	
	var result = await NetworkManager.create_room(UserData.user_id)
	
	if result.get("success", false):
		var room_code = result.get("room_id", "")
		var photon_room = result.get("photon_room", "")
		var players = result.get("players", [])
		
		# Save room info
		UserData.join_room({
			"room_id": room_code,
			"photon_room": photon_room,
			"is_host": true
		})
		
		current_room_id = room_code
		is_in_room = true
		
		status_label.text = "✅ Room created!\nCode: %s\nShare this with friends!" % room_code
		
		# Show start button for host
		start_game_button.visible = true
		start_game_button.text = "Start Game (Host)"
		
		# Start polling
		refresh_timer.start()
		
		# Initial player list update
		_update_player_list(players)
		
	else:
		status_label.text = "❌ " + result.get("error", "Failed to create room")

func _on_JoinRoomButton_pressed():
	var room_code = room_code_input.text.strip_edges().to_lower()
	
	if not UserData.is_logged_in():
		status_label.text = "❌ Please login first"
		return
	
	if room_code.length() != 6:
		status_label.text = "❌ Room code must be 6 characters"
		return
	
	status_label.text = "Joining room..."
	
	var result = await NetworkManager.join_room(room_code, UserData.user_id)
	
	if result.get("success", false):
		var photon_room = result.get("photon_room", "")
		var players = result.get("players", [])
		
		# Save room info
		UserData.join_room({
			"room_id": room_code,
			"photon_room": photon_room,
			"is_host": false
		})
		
		current_room_id = room_code
		is_in_room = true
		
		status_label.text = "✅ Joined room!"
		
		# Hide start button for non-host
		start_game_button.visible = false
		
		# Start polling
		refresh_timer.start()
		
		# Initial player list update
		_update_player_list(players)
		
	else:
		status_label.text = "❌ " + result.get("error", "Failed to join room")

func _refresh_room_status():
	if not is_in_room or not UserData.is_in_room() or current_room_id == "":
		# Stop polling if we left the room
		refresh_timer.stop()
		is_in_room = false
		start_game_button.visible = false
		return
	
	# Fetch latest room info from backend
	var result = await NetworkManager.get_room_info(current_room_id)
	
	if result.get("success", false):
		var players = result.get("players", [])
		var room_state = result.get("state", {})
		
		# Update player list if it changed
		if players.size() != last_player_count:
			_update_player_list(players)
			last_player_count = players.size()
			
			# Show notification
			if players.size() > last_player_count:
				status_label.text = "✅ Player joined!"
			elif players.size() < last_player_count:
				status_label.text = "⚠️ Player left"
			await get_tree().create_timer(1.0).timeout
			status_label.text = "Room: " + current_room_id
		
		# Check if game started
		if room_state.get("started", false):
			status_label.text = "🎮 Game starting..."
			await get_tree().create_timer(2.0).timeout
			get_tree().change_scene_to_file("res://GameWorld.tscn")
			
	else:
		# Room might have been deleted
		status_label.text = "❌ Room no longer exists"
		_leave_room_cleanup()

func _update_player_list(players: Array):
	if players.size() == 0:
		player_list_label.text = "No players in room"
		return
	
	var player_text = "Players (%d/8):\n" % players.size()
	
	for i in range(players.size()):
		var player_id = players[i]
		
		# Try to get player name (in real app, you'd fetch from server)
		var player_display = "Player %d" % (i + 1)
		
		# Check if this is the current user
		if player_id == UserData.user_id:
			player_display = "👤 You"
		
		# Add host crown for first player
		if i == 0 and UserData.is_host:
			player_display += " 👑"
		
		player_text += "• " + player_display + "\n"
	
	player_list_label.text = player_text

func _on_StartGameButton_pressed():
	if not UserData.is_host:
		return
	
	status_label.text = "Starting game..."
	
	# Send start game action to server
	var result = await NetworkManager.send_game_action(
		UserData.user_id,
		"start_game",
		{}
	)
	
	if result.get("success", false):
		status_label.text = "✅ Game started! Loading..."
		await get_tree().create_timer(2.0).timeout
		get_tree().change_scene_to_file("res://GameWorld.tscn")
	else:
		status_label.text = "❌ Failed to start game"

func _on_BackButton_pressed():
	_leave_room_cleanup()
	get_tree().change_scene_to_file("res://MainMenu.tscn")

func _leave_room_cleanup():
	# Stop polling
	refresh_timer.stop()
	
	# Leave room in backend (optional - could add endpoint)
	if is_in_room and current_room_id != "":
		print("Left room: ", current_room_id)
	
	# Clear room data
	UserData.leave_room()
	is_in_room = false
	current_room_id = ""
	last_player_count = 0
	start_game_button.visible = false
	player_list_label.text = ""

# Allow Enter key to join room
func _on_RoomCodeInput_text_submitted(new_text):
	_on_JoinRoomButton_pressed()

# Auto-refresh when scene becomes visible again
func _notification(what):
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_visible_in_tree():
		if is_in_room:
			_refresh_room_status()
