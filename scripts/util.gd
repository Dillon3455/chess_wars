class_name Util
extends RefCounted
## Shared helpers/constants used across board, minimap and HUD.

const VISION := 6

static func cheb(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))