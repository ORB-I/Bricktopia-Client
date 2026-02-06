# UserData.gd
# Static class for storing player data - NO AUTOLOAD NEEDED
class_name UserData

# Static variables (shared across all scenes)
static var username: String = ""
static var user_id: String = ""
static var coins: int = 0
static var level: int = 1
static var auth_token: String = ""
static var current_room: String = ""
static var photon_room: String = ""
static var is_host: bool = false

static func join_room(room_data: Dictionary):
	current_room = room_data.get("room_id", "")
	photon_room = room_data.get("photon_room", "")
	is_host = room_data.get("is_host", false)

static func leave_room():
	current_room = ""
	photon_room = ""
	is_host = false
	
static func is_in_room() -> bool:
	"""Check if player is currently in a multiplayer room"""
	return current_room != "" and photon_room != ""

# Save data from server response
static func save_from_response(response: Dictionary, entered_username: String) -> void:
	username = entered_username
	user_id = response.get("user_id", "")
	coins = response.get("coins", 100)
	level = response.get("level", 1)
	auth_token = response.get("token", "")
	
	print("✅ UserData saved:")
	print("  Username: ", username)
	print("  User ID: ", user_id)
	print("  Coins: ", coins)
	print("  Level: ", level)

# Clear all data (for logout)
static func clear() -> void:
	username = ""
	user_id = ""
	coins = 0
	level = 1
	auth_token = ""
	print("UserData cleared")

# Get all data as dictionary
static func get_data() -> Dictionary:
	return {
		"username": username,
		"user_id": user_id,
		"coins": coins,
		"level": level,
		"auth_token": auth_token
	}

# Check if user is logged in
static func is_logged_in() -> bool:
	return user_id != "" and username != ""
