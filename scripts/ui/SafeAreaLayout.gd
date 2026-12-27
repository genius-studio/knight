class_name SafeAreaLayout
extends RefCounted


static func is_mobile_os() -> bool:
	var n := OS.get_name()
	return n == "Android" or n == "iOS"


static func apply_safe_margins(ctrl: Control, viewport: Viewport, extra_margin: Vector2 = Vector2.ZERO) -> void:
	if ctrl == null or viewport == null:
		return
	var left := extra_margin.x
	var top := extra_margin.y
	var right := extra_margin.x
	var bottom := extra_margin.y

	if is_mobile_os() and DisplayServer.get_name() != "headless":
		var win_sz := Vector2(DisplayServer.window_get_size())
		var safe := DisplayServer.get_display_safe_area()
		var vp_sz := viewport.get_visible_rect().size
		if win_sz.x > 1.0 and win_sz.y > 1.0 and safe.size.x > 1 and safe.size.y > 1:
			var sx := vp_sz.x / win_sz.x
			var sy := vp_sz.y / win_sz.y
			left += maxf(0.0, float(safe.position.x) * sx)
			top += maxf(0.0, float(safe.position.y) * sy)
			right += maxf(0.0, (win_sz.x - float(safe.position.x + safe.size.x)) * sx)
			bottom += maxf(0.0, (win_sz.y - float(safe.position.y + safe.size.y)) * sy)

	ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	ctrl.offset_left = left
	ctrl.offset_top = top
	ctrl.offset_right = -right
	ctrl.offset_bottom = -bottom
