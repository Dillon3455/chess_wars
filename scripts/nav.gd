class_name Nav
extends RefCounted
## Pure grid navigation helpers (BFS pathfinding + enemy stepping).
## A cell is walkable only if it is a platform (island) or a placed block;
## the void between islands is not walkable until bridged with blocks.
## `extra` lists cells that are about to become blocks (pending), so the
## player may step onto them before they resolve.

static func _type(o) -> String:
	if o is Actor:
		return o.kind
	if o is Dictionary:
		return o.get("type", "")
	return ""

static func _color(o) -> String:
	if o is Actor:
		return o.team
	if o is Dictionary:
		return o.get("color", "")
	return ""

static func in_bounds(size: int, c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < size and c.y < size

static func is_ground(grid: Array, platform: Array, size: int, c: Vector2i, extra: Array = []) -> bool:
	if not in_bounds(size, c):
		return false
	if platform[c.y][c.x]:
		return true
	if extra.has(c):
		return true
	var occ = grid[c.y][c.x]
	return occ != null and _type(occ) == "block"

static func passable(grid: Array, platform: Array, size: int, c: Vector2i, extra: Array = []) -> bool:
	if not is_ground(grid, platform, size, c, extra):
		return false
	var occ = grid[c.y][c.x]
	return occ == null or _type(occ) == "block"

static func goal_enterable(grid: Array, platform: Array, size: int, c: Vector2i, extra: Array = []) -> bool:
	if not is_ground(grid, platform, size, c, extra):
		return false
	var occ = grid[c.y][c.x]
	if occ == null or _type(occ) == "block":
		return true
	return _color(occ) != "white"

static func cheb(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))

static func dir_to(from: Vector2i, to: Vector2i) -> Vector2i:
	var dx := to.x - from.x
	var dy := to.y - from.y
	if dx == 0 and dy == 0:
		return Vector2i.ZERO
	if dx == 0:
		return Vector2i(0, signi(dy))
	if dy == 0:
		return Vector2i(signi(dx), 0)
	if absi(dx) == absi(dy):
		return Vector2i(signi(dx), signi(dy))
	return Vector2i.ZERO

static func find_path(grid: Array, platform: Array, size: int, start: Vector2i, goal: Vector2i, extra: Array = []) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if goal == start or not goal_enterable(grid, platform, size, goal, extra):
		return result
	var queue: Array[Vector2i] = [start]
	var came := {start: start}
	var dirs := [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]
	var head := 0
	while head < queue.size():
		var cur := queue[head]
		head += 1
		if cur == goal:
			var path: Array[Vector2i] = []
			var c := goal
			while c != start:
				path.push_front(c)
				c = came[c]
			return path
		for d: Vector2i in dirs:
			var nxt := cur + d
			if not in_bounds(size, nxt) or came.has(nxt):
				continue
			if d.x != 0 and d.y != 0:
				if not passable(grid, platform, size, cur + Vector2i(d.x, 0), extra) or not passable(grid, platform, size, cur + Vector2i(0, d.y), extra):
					continue
			if nxt == goal:
				if not goal_enterable(grid, platform, size, goal, extra):
					continue
			elif not passable(grid, platform, size, nxt, extra):
				continue
			came[nxt] = cur
			queue.append(nxt)
	return result

static func next_step(grid: Array, platform: Array, size: int, enemy: Vector2i, target: Vector2i) -> Vector2i:
	var queue: Array[Vector2i] = [enemy]
	var came := {enemy: enemy}
	var dirs := [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]
	var head := 0
	while head < queue.size():
		var cur := queue[head]
		head += 1
		if cur != enemy and cheb(cur, target) <= 1:
			var c := cur
			while came[c] != enemy:
				c = came[c]
			return c
		for d: Vector2i in dirs:
			var nxt := cur + d
			if not in_bounds(size, nxt) or came.has(nxt):
				continue
			if not passable(grid, platform, size, nxt):
				continue
			if d.x != 0 and d.y != 0:
				if not passable(grid, platform, size, cur + Vector2i(d.x, 0)) or not passable(grid, platform, size, cur + Vector2i(0, d.y)):
					continue
			came[nxt] = cur
			queue.append(nxt)
	return Vector2i(-1, -1)