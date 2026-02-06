# NetworkManager.gd - UPDATED VERSION
# Static class for all backend API calls
class_name NetworkManager

static var BASE_URL = "https://bricktopia-auth.up.railway.app"

# ===== AUTH ENDPOINTS =====
static func signup(username: String, password: String) -> Dictionary:
	"""Create a new player account"""
	return await _post_request(BASE_URL + "/auth/signup", {
		"username": username,
		"password": password
	}, false)

static func login(username: String, password: String) -> Dictionary:
	"""Login to existing account"""
	return await _post_request(BASE_URL + "/auth/login", {
		"username": username,
		"password": password
	}, false)

# NOTE: These endpoints don't exist in your current backend
# static func get_my_profile() -> Dictionary:  # REMOVED
# static func get_player_profile(player_id: String) -> Dictionary:  # REMOVED
# static func verify_token() -> Dictionary:  # REMOVED

# ===== GAME ENDPOINTS =====
static func create_room() -> Dictionary:
	"""Create a new game room - NO PARAMETERS NEEDED"""
	return await _post_request(BASE_URL + "/game/create-room", {
		"player_id": UserData.user_id
	})

static func join_room(room_code: String) -> Dictionary:
	"""Join an existing game room - REMOVED player_id parameter"""
	return await _post_request(BASE_URL + "/game/join-room", {
		"room_id": room_code,
		"player_id": UserData.user_id
	})

static func send_game_action(action: String, data: Dictionary = {}) -> Dictionary:
	"""Send a game action (move, shoot, etc.)"""
	return await _post_request(BASE_URL + "/game/game-action", {
		"action": action,
		"data": data,
		"player_id": UserData.user_id
	})

static func get_room_info(room_id: String) -> Dictionary:
	"""Get current room information"""
	return await _get_request(BASE_URL + "/game/room/" + room_id)

static func list_rooms() -> Dictionary:
	"""Get all available public rooms"""
	return await _get_request(BASE_URL + "/game/rooms/list", false)

static func quick_join() -> Dictionary:
	"""Join any available room or create new one"""
	return await _post_request(BASE_URL + "/game/rooms/quick-join", {})

# NOTE: These don't exist in your backend yet
# static func leave_room() -> Dictionary:  # REMOVED
# static func get_game_health() -> Dictionary:  # REMOVED

# ===== UTILITY FUNCTIONS =====
static func _post_request(url: String, data: Dictionary, use_auth: bool = true) -> Dictionary:
	"""Make a POST request to the backend"""
	var http = HTTPRequest.new()
	var scene_tree = Engine.get_main_loop()
	if scene_tree is SceneTree:
		scene_tree.root.add_child(http)
	
	var headers = ["Content-Type: application/json"]
	
	# Add auth header if needed and token exists
	if use_auth and UserData.auth_token != "":
		headers.append("Authorization: Bearer " + UserData.auth_token)
	
	var body = JSON.stringify(data)
	
	var error = http.request(url, headers, HTTPClient.METHOD_POST, body)
	if error != OK:
		http.queue_free()
		return {"success": false, "error": "Request failed to send"}
	
	var result = await http.request_completed
	http.queue_free()
	
	return _parse_http_result(result)

static func _get_request(url: String, use_auth: bool = true) -> Dictionary:
	"""Make a GET request to the backend"""
	var http = HTTPRequest.new()
	var scene_tree = Engine.get_main_loop()
	if scene_tree is SceneTree:
		scene_tree.root.add_child(http)
	
	var headers = []
	
	# Add auth header if needed and token exists
	if use_auth and UserData.auth_token != "":
		headers.append("Authorization: Bearer " + UserData.auth_token)
	
	var error = http.request(url, headers if headers.size() > 0 else PackedStringArray())
	if error != OK:
		http.queue_free()
		return {"success": false, "error": "Request failed to send"}
	
	var result = await http.request_completed
	http.queue_free()
	
	return _parse_http_result(result)

static func _parse_http_result(result: Array) -> Dictionary:
	"""Parse HTTP request result into a consistent format"""
	var result_code = result[0]
	var response_code = result[1]
	var headers = result[2]
	var body = result[3]
	
	if result_code != HTTPRequest.RESULT_SUCCESS:
		return {"success": false, "error": "Network error", "code": result_code}
	
	var json = JSON.new()
	var parse_error = json.parse(body.get_string_from_utf8())
	
	if parse_error != OK:
		return {
			"success": false, 
			"error": "Invalid JSON response",
			"raw_response": body.get_string_from_utf8()
		}
	
	var response = json.get_data()
	
	if response is Dictionary:
		response["http_status"] = response_code
		
		# Handle 401 Unauthorized
		if response_code == 401:
			response["success"] = false
			if "detail" in response:
				response["error"] = response["detail"]
			else:
				response["error"] = "Unauthorized - please login again"
		elif response_code >= 400:
			response["success"] = false
			if "detail" in response:
				response["error"] = response["detail"]
		elif response_code >= 200 and response_code < 300:
			if "success" not in response:
				response["success"] = true
	
	return response if response is Dictionary else {"success": false, "error": "Invalid response format"}

static func is_online() -> bool:
	"""Check if backend is reachable"""
	var result = await _get_request(BASE_URL + "/health", false)
	return result.get("success", false)

static func get_api_status() -> Dictionary:
	"""Get detailed API status"""
	var result = await _get_request(BASE_URL + "/", false)
	if result.get("success", false):
		return result
	else:
		return {
			"success": false,
			"error": "API not responding"
		}

# ===== PHOTON INTEGRATION HELPERS =====
static func get_photon_room_name(room_code: String) -> String:
	"""Generate Photon room name from room code"""
	return "brick_" + room_code

static func validate_room_code(code: String) -> bool:
	"""Validate room code format"""
	return code.length() == 6 and code.is_valid_filename()

# NEW: Enhanced error handling
static func handle_network_error(error_result: Dictionary) -> String:
	"""Convert network error to user-friendly message"""
	var error_msg = error_result.get("error", "Unknown error")
	var http_status = error_result.get("http_status", 0)
	
	match http_status:
		0:
			return "Network connection failed. Check your internet."
		400:
			return "Bad request: " + error_msg
		401:
			return "Session expired. Please login again."
		404:
			return "Room not found. Check the code."
		500:
			return "Server error. Try again later."
		_:
			return error_msg
