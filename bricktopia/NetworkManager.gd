# NetworkManager.gd
# Static class for all backend API calls
class_name NetworkManager

static var BASE_URL = "https://bricktopia-auth.up.railway.app"

# ===== AUTH ENDPOINTS =====
static func signup(username: String) -> Dictionary:
	"""Create a new player account"""
	return await _post_request(BASE_URL + "/auth/signup", {
		"username": username
	})

static func login(username: String) -> Dictionary:
	"""Login to existing account"""
	return await _post_request(BASE_URL + "/auth/login", {
		"username": username
	})

static func get_player_profile(player_id: String) -> Dictionary:
	"""Get player profile data"""
	return await _get_request(BASE_URL + "/auth/player/" + player_id)

# ===== GAME ENDPOINTS =====
static func create_room(player_id: String) -> Dictionary:
	"""Create a new game room"""
	return await _post_request(BASE_URL + "/game/create-room", {
		"player_id": player_id
	})

static func join_room(room_code: String, player_id: String) -> Dictionary:
	"""Join an existing game room"""
	return await _post_request(BASE_URL + "/game/join-room", {
		"room_id": room_code,
		"player_id": player_id
	})

static func send_game_action(player_id: String, action: String, data: Dictionary = {}) -> Dictionary:
	"""Send a game action (move, shoot, etc.)"""
	return await _post_request(BASE_URL + "/game/game-action", {
		"player_id": player_id,
		"action": action,
		"data": data
	})

static func get_room_info(room_id: String) -> Dictionary:
	"""Get current room information"""
	return await _get_request(BASE_URL + "/game/room/" + room_id)

static func get_game_health() -> Dictionary:
	"""Check game service health"""
	return await _get_request(BASE_URL + "/game/health")

# ===== UTILITY FUNCTIONS =====
static func _post_request(url: String, data: Dictionary) -> Dictionary:
	"""Make a POST request to the backend"""
	var http = HTTPRequest.new()
	# Create a temporary node for the request
	var scene_tree = Engine.get_main_loop()
	if scene_tree is SceneTree:
		scene_tree.root.add_child(http)
	
	var headers = ["Content-Type: application/json"]
	var body = JSON.stringify(data)
	
	var error = http.request(url, headers, HTTPClient.METHOD_POST, body)
	if error != OK:
		http.queue_free()
		return {"success": false, "error": "Request failed to send"}
	
	var result = await http.request_completed
	http.queue_free()
	
	return _parse_http_result(result)

static func _get_request(url: String) -> Dictionary:
	"""Make a GET request to the backend"""
	var http = HTTPRequest.new()
	var scene_tree = Engine.get_main_loop()
	if scene_tree is SceneTree:
		scene_tree.root.add_child(http)
	
	var error = http.request(url)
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
	
	# Add HTTP status code to response
	if response is Dictionary:
		response["http_status"] = response_code
		if "success" not in response:
			response["success"] = (response_code >= 200 and response_code < 300)
	
	return response if response is Dictionary else {"success": false, "error": "Invalid response format"}

# ===== HELPER FUNCTIONS =====
static func is_online() -> bool:
	"""Check if backend is reachable"""
	var result = await _get_request(BASE_URL + "/health")
	return result.get("success", false)

static func get_api_status() -> Dictionary:
	"""Get detailed API status"""
	var result = await _get_request(BASE_URL + "/")
	if result.get("success", false):
		return result
	else:
		return {
			"success": false,
			"error": "API not responding",
			"endpoints": {
				"auth": "offline",
				"game": "offline"
			}
		}

# ===== PHOTON INTEGRATION HELPERS =====
static func get_photon_room_name(room_code: String) -> String:
	"""Generate Photon room name from room code"""
	return "brick_" + room_code

static func validate_room_code(code: String) -> bool:
	"""Validate room code format"""
	return code.length() == 6 and code.is_valid_filename()
