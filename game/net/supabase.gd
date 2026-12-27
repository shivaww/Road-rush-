extends Node

signal auth_ready(ok: bool, msg: String)
signal leaderboard_loaded(rows: Array)
signal account_deleted(ok: bool, msg: String)


func is_configured() -> bool:
	return Config.SUPABASE_URL != "" and Config.SUPABASE_ANON_KEY != ""


func ensure_guest_session() -> void:
	if not is_configured():
		auth_ready.emit(false, "Offline mode")
		return
	if Save.refresh_token != "":
		_refresh_session()
	else:
		_anonymous_signup()


func _anonymous_signup() -> void:
	var req := HTTPRequest.new()
	add_child(req)
	req.request_completed.connect(func(_r: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
		req.queue_free()
		if code >= 200 and code < 300:
			var data: Variant = JSON.parse_string(body.get_string_from_utf8())
			if data is Dictionary and data.has("access_token"):
				Save.access_token = str(data["access_token"])
				Save.refresh_token = str(data.get("refresh_token", ""))
				if data.has("user") and data["user"] is Dictionary:
					Save.user_id = str(data["user"].get("id", ""))
				Save.save_session()
				_upsert_profile()
				auth_ready.emit(true, "")
				return
		auth_ready.emit(false, "No internet. Solo still works.")
	)
	var headers: PackedStringArray = [
		"apikey: " + Config.SUPABASE_ANON_KEY,
		"Content-Type: application/json",
	]
	req.request(Config.SUPABASE_URL + "/auth/v1/signup", headers, HTTPClient.METHOD_POST, "{}")


func _refresh_session() -> void:
	var req := HTTPRequest.new()
	add_child(req)
	req.request_completed.connect(func(_r: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
		req.queue_free()
		if code >= 200 and code < 300:
			var data: Variant = JSON.parse_string(body.get_string_from_utf8())
			if data is Dictionary and data.has("access_token"):
				Save.access_token = str(data["access_token"])
				Save.refresh_token = str(data.get("refresh_token", Save.refresh_token))
				Save.save_session()
				auth_ready.emit(true, "")
				return
		_anonymous_signup()
	)
	var headers: PackedStringArray = [
		"apikey: " + Config.SUPABASE_ANON_KEY,
		"Content-Type: application/json",
	]
	var payload: String = JSON.stringify({"refresh_token": Save.refresh_token})
	req.request(Config.SUPABASE_URL + "/auth/v1/token?grant_type=refresh_token", headers, HTTPClient.METHOD_POST, payload)


func _upsert_profile() -> void:
	if not is_configured() or Save.access_token == "" or Save.user_id == "":
		return
	var req := HTTPRequest.new()
	add_child(req)
	req.request_completed.connect(func(_r: int, _c: int, _h: PackedStringArray, _b: PackedByteArray) -> void:
		req.queue_free()
	)
	var headers: PackedStringArray = [
		"apikey: " + Config.SUPABASE_ANON_KEY,
		"Authorization: Bearer " + Save.access_token,
		"Content-Type: application/json",
		"Prefer: resolution=merge-duplicates",
	]
	var safe_name: String = Save.player_name.strip_edges()
	if safe_name.length() < 3:
		safe_name = "Driver"
	safe_name = safe_name.left(16)
	var payload: String = JSON.stringify({"id": Save.user_id, "name": safe_name})
	req.request(Config.SUPABASE_URL + "/rest/v1/profiles", headers, HTTPClient.METHOD_POST, payload)


func submit_solo_time(time_ms: int) -> void:
	if not is_configured() or Save.access_token == "" or Save.user_id == "":
		return
	if time_ms < 140000 or time_ms > 360000:
		return
	var req := HTTPRequest.new()
	add_child(req)
	req.request_completed.connect(func(_r: int, _c: int, _h: PackedStringArray, _b: PackedByteArray) -> void:
		req.queue_free()
	)
	var headers: PackedStringArray = [
		"apikey: " + Config.SUPABASE_ANON_KEY,
		"Authorization: Bearer " + Save.access_token,
		"Content-Type: application/json",
	]
	var payload: String = JSON.stringify({"user_id": Save.user_id, "time_ms": time_ms})
	req.request(Config.SUPABASE_URL + "/rest/v1/race_times", headers, HTTPClient.METHOD_POST, payload)


func fetch_top_20() -> void:
	if not is_configured() or Save.access_token == "":
		leaderboard_loaded.emit([])
		return
	var req := HTTPRequest.new()
	add_child(req)
	req.request_completed.connect(func(_r: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
		req.queue_free()
		if code >= 200 and code < 300:
			var data: Variant = JSON.parse_string(body.get_string_from_utf8())
			if data is Array:
				leaderboard_loaded.emit(data)
				return
		leaderboard_loaded.emit([])
	)
	var headers: PackedStringArray = [
		"apikey: " + Config.SUPABASE_ANON_KEY,
		"Authorization: Bearer " + Save.access_token,
	]
	var url: String = Config.SUPABASE_URL + "/rest/v1/race_times?select=time_ms,profiles(name)&order=time_ms.asc&limit=20"
	req.request(url, headers, HTTPClient.METHOD_GET)


func delete_account() -> void:
	if Save.access_token == "":
		Save.clear_session()
		account_deleted.emit(true, "Local session cleared.")
		return
	var req := HTTPRequest.new()
	add_child(req)
	req.request_completed.connect(func(_r: int, code: int, _h: PackedStringArray, _b: PackedByteArray) -> void:
		req.queue_free()
		if code >= 200 and code < 300:
			Save.clear_session()
			account_deleted.emit(true, "Account deleted.")
		else:
			account_deleted.emit(false, "Could not delete account right now.")
	)
	var headers: PackedStringArray = [
		"Authorization: Bearer " + Save.access_token,
	]
	req.request(Config.SERVER_HTTP_URL + "/account", headers, HTTPClient.METHOD_DELETE)
