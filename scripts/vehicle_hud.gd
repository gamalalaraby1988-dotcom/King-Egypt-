extends Control
## واجهة قيادة لمس: قيادة بالضغط، فرامل مستقلة، رجوع للخلف بالسحب لأسفل.
## الأزرار مؤقتة مرسومة برمجيًا ويمكن استبدالها بأيقونات لاحقًا.

var vehicle: CharacterBody3D
var drive_touch := -1
var brake_touch := -1
var steering_touch := -1
var steering_value := 0.0
var drive_rect := Rect2()
var brake_rect := Rect2()
var steering_rect := Rect2()
var reverse_start := Vector2.ZERO
var reverse_active := false
var external_brake_pressed := false
var _ui_scale := 1.0
var _network_send_accumulator := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var layer := get_parent() as CanvasLayer
	if is_instance_valid(layer):
		vehicle = layer.get_parent() as CharacterBody3D
	_update_layout()
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_update_layout()
		queue_redraw()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_clear_controls()

func _process(_delta: float) -> void:
	if not visible:
		# لا تسمح ببقاء أي أمر قيادة عالق إذا أُخفيت الواجهة أثناء لمس أحد الأزرار.
		if drive_touch != -1 or brake_touch != -1 or steering_touch != -1 or reverse_active or absf(steering_value) > 0.001:
			_clear_controls()
		return
	if is_instance_valid(vehicle):
		if _is_online_local_driver():
			_network_send_accumulator += _delta
			if _network_send_accumulator >= 0.05:
				_network_send_accumulator = 0.0
				var throttle := -1.0 if reverse_active else (1.0 if drive_touch != -1 else 0.0)
				_send_online_drive_input(throttle, brake_touch != -1 or external_brake_pressed, steering_value)
			return
		vehicle.call("set_drive", drive_touch != -1)
		vehicle.call("set_brake", brake_touch != -1 or external_brake_pressed)
		vehicle.call("set_reverse", reverse_active)
		vehicle.call("set_steering", steering_value)

func _update_layout() -> void:
	var s := get_viewport_rect().size
	var short_side := maxf(1.0, minf(s.x, s.y))
	_ui_scale = clampf(short_side / 720.0, 0.58, 1.0)
	var margin := 18.0 * _ui_scale
	var drive_size := 100.0 * _ui_scale
	var brake_size := 78.0 * _ui_scale
	var steer_width := 142.0 * _ui_scale
	var steer_height := 112.0 * _ui_scale
	drive_rect = Rect2(Vector2(s.x - margin - drive_size - brake_size * 0.25, s.y - margin - drive_size), Vector2(drive_size, drive_size))
	brake_rect = Rect2(Vector2(s.x - margin - brake_size, s.y - margin - brake_size), Vector2(brake_size, brake_size))
	steering_rect = Rect2(Vector2(margin, s.y - margin - steer_height), Vector2(steer_width, steer_height))

func _layout() -> void:
	_update_layout()

func _draw() -> void:
	_layout()
	var is_arabic := _is_arabic_language()
	_draw_button(drive_rect, "قيادة" if is_arabic else "DRIVE", Color(0.055, 0.045, 0.03, 0.88))
	_draw_button(brake_rect, "فرامل" if is_arabic else "BRAKE", Color(0.12, 0.045, 0.035, 0.90))
	_draw_button(steering_rect, "توجيه" if is_arabic else "STEER", Color(0.055, 0.045, 0.03, 0.82))
	if reverse_active:
		var reverse_label := "رجوع للخلف" if is_arabic else "REVERSE"
		draw_string(ThemeDB.fallback_font, drive_rect.position + Vector2(8, -10), reverse_label, HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(12, roundi(16.0 * _ui_scale)), Color("#f0c66b"))

func _draw_button(rect: Rect2, label: String, color: Color) -> void:
	draw_rounded_rect(rect, color, 22.0 * _ui_scale)
	var font_size := maxi(12, roundi(18.0 * _ui_scale))
	var width := ThemeDB.fallback_font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(ThemeDB.fallback_font, rect.position + Vector2((rect.size.x - width) * 0.5, rect.size.y * 0.56), label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("#f5d58b"))

func draw_rounded_rect(rect: Rect2, color: Color, radius: float) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color("#c99b45")
	style.set_border_width_all(maxi(1, roundi(2.0 * _ui_scale)))
	style.set_corner_radius_all(roundi(radius))
	draw_style_box(style, rect)

func _input(event: InputEvent) -> void:
	# لا تستقبل واجهة القيادة أي لمسات أثناء إخفائها أو خارج حالة القيادة.
	if not visible:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_press(event.index, event.position)
		else:
			_release(event.index)
	elif event is InputEventScreenDrag:
		if event.index == drive_touch:
			var drag_delta: Vector2 = event.position - reverse_start
			reverse_active = drag_delta.y > 65.0
		elif event.index == steering_touch:
			var center := steering_rect.position.x + steering_rect.size.x / 2.0
			steering_value = clampf((event.position.x - center) / 65.0, -1.0, 1.0)
		queue_redraw()

func _press(index: int, pos: Vector2) -> void:
	_layout()
	if drive_rect.has_point(pos) and drive_touch == -1:
		drive_touch = index
		reverse_start = pos
	elif brake_rect.has_point(pos) and brake_touch == -1:
		brake_touch = index
	elif steering_rect.has_point(pos) and steering_touch == -1:
		steering_touch = index
		var center := steering_rect.position.x + steering_rect.size.x / 2.0
		steering_value = clampf((pos.x - center) / 65.0, -1.0, 1.0)
	queue_redraw()

func set_external_brake(pressed: bool) -> void:
	external_brake_pressed = pressed


func _clear_controls() -> void:
	drive_touch = -1
	brake_touch = -1
	steering_touch = -1
	reverse_active = false
	external_brake_pressed = false
	steering_value = 0.0
	if is_instance_valid(vehicle):
		if _is_online_local_driver():
			_send_online_drive_input(0.0, true, 0.0)
		else:
			vehicle.call("set_drive", false)
			vehicle.call("set_brake", false)
			vehicle.call("set_reverse", false)
			vehicle.call("set_steering", 0.0)
	_network_send_accumulator = 0.0
	queue_redraw()

func _release(index: int) -> void:
	if index == drive_touch:
		drive_touch = -1
		reverse_active = false
	if index == brake_touch:
		brake_touch = -1
	if index == steering_touch:
		steering_touch = -1
		steering_value = 0.0
	queue_redraw()

func _is_online_local_driver() -> bool:
	if not is_instance_valid(vehicle) or not bool(vehicle.get_meta("shared_vehicle_local_driver", false)):
		return false
	var mode_manager := get_node_or_null("/root/GameModeManager")
	return is_instance_valid(mode_manager) and mode_manager.has_method("is_online_ready") and bool(mode_manager.call("is_online_ready"))

func _send_online_drive_input(throttle: float, braking: bool, steering: float) -> void:
	var server := get_node_or_null("/root/AuthoritativeGameServer")
	if is_instance_valid(server) and server.has_method("send_shared_vehicle_drive_input"):
		server.call("send_shared_vehicle_drive_input", throttle, braking, steering)


func _is_arabic_language() -> bool:
	var language_node := get_node_or_null("/root/CityLanguage")
	if is_instance_valid(language_node) and language_node.has_method("get_language"):
		return str(language_node.call("get_language")) == "ar"
	return true
