# UserData.gd - AUTOLOAD VERSION
extends Node

var username: String = ""
var user_id: String = ""
var coins: int = 0
var level: int = 1
var auth_token: String = ""
var current_room: String = ""
var photon_room: String = ""
var is_host: bool = false

func join_room(room_data: Dictionary):
	current_room = room_data.get("room_id", "")
	photon_room = room_data.get("photon_room", "")
	is_host = room_data.get("is_host", false)
	print("Joined room: ", current_room, " (host: ", is_host, ")")

func leave_room():
	print("Left room: ", current_room)
	current_room = ""
	photon_room = ""
	is_host = false
	
func is_in_room() -> bool:
	return current_room != "" and photon_room != ""

func save_from_response(response: Dictionary, entered_username: String) -> void:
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
	print("  Auth token exists: ", auth_token != "")

func clear() -> void:
	username = ""
	user_id = ""
	coins = 0
	level = 1
	auth_token = ""
	current_room = ""
	photon_room = ""
	is_host = false
	print("UserData cleared")

func get_data() -> Dictionary:
	return {
		"username": username,
		"user_id": user_id,
		"coins": coins,
		"level": level,
		"auth_token": auth_token
	}

func is_logged_in() -> bool:
	var logged_in = user_id != "" and username != ""
	print("is_logged_in check: ", logged_in, " (user_id: '", user_id, "', username: '", username, "')")
	return logged_in
