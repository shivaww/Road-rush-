extends RefCounted

# Single input interface. The HUD / scheme layer writes raw values here;
# race logic and car physics read only through the getters.
enum Scheme { BUTTONS, WHEEL, TILT, GYRO }

var scheme: int = Scheme.BUTTONS
var sensitivity: float = 1.0
var _steer: float = 0.0
var _throttle: bool = false
var _brake: bool = false


func set_steer(v: float) -> void:
	_steer = clampf(v, -1.0, 1.0)


func set_throttle(v: bool) -> void:
	_throttle = v


func set_brake(v: bool) -> void:
	_brake = v


func get_steer() -> float:
	return _steer


func get_throttle() -> bool:
	return _throttle


func get_brake() -> bool:
	return _brake


func recenter() -> void:
	_steer = 0.0


func release_all() -> void:
	_throttle = false
	_brake = false
	_steer = 0.0
