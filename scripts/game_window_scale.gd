extends RefCounted

const REFERENCE_SIZE := Vector2i(1280, 800)


static func sync(window: Window) -> bool:
	if window == null or window.content_scale_mode != Window.CONTENT_SCALE_MODE_CANVAS_ITEMS \
			or window.content_scale_aspect != Window.CONTENT_SCALE_ASPECT_KEEP \
			or not is_equal_approx(window.content_scale_factor, 1.0):
		return false
	var actual := window.size
	if actual.x <= 0 or actual.y <= 0:
		return false
	var reference := Vector2i(mini(actual.x, REFERENCE_SIZE.x), mini(actual.y, REFERENCE_SIZE.y))
	if window.content_scale_size == reference:
		return false
	# Compact windows use their native pixel dimensions; larger windows retain
	# the existing reference resolution and aspect-preserving enlargement.
	window.content_scale_size = reference
	return true
