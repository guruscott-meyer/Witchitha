extends Node
## §14.6: a hard cap of 120 live projectiles, oldest despawned, owned by one pool.

const MAX_LIVE := 120

var _container: Node3D
var _free: Array[Projectile] = []
var _live: Array[Projectile] = []


func _ready() -> void:
	_container = Node3D.new()
	_container.name = "ProjectilePool"
	add_child(_container)


func acquire() -> Projectile:
	while _live.size() >= MAX_LIVE and not _live.is_empty():
		var oldest: Projectile = _live[0]
		if is_instance_valid(oldest):
			oldest.deactivate()
		else:
			_live.erase(oldest)

	var projectile: Projectile
	if not _free.is_empty():
		projectile = _free.pop_back()
	elif _container != null:
		projectile = Projectile.new()
		_container.add_child(projectile)
	else:
		return null
	_live.append(projectile)
	return projectile


func release(projectile: Projectile) -> void:
	_live.erase(projectile)
	if not _free.has(projectile):
		_free.append(projectile)


func live_count() -> int:
	return _live.size()


func live() -> Array[Projectile]:
	return _live.duplicate()
