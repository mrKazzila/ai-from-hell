extends SceneTree

const HOUSE_SCENE: PackedScene = preload("res://game/house/house.tscn")
const NAVIGATION_RESOURCE_PATH: String = "res://game/house/house_navigation.tres"
const NavigationGeometryValidator = preload("res://tests/navigation_geometry_validator.gd")


func _initialize() -> void:
	call_deferred("_bake_navigation")


func _bake_navigation() -> void:
	var house: Node2D = HOUSE_SCENE.instantiate() as Node2D
	root.add_child(house)
	await process_frame
	await physics_frame

	var geometry_validator: NavigationGeometryValidator = NavigationGeometryValidator.new()
	var navigation_polygon: NavigationPolygon = await geometry_validator.bake_from_house(self, house)
	if navigation_polygon == null:
		printerr("Navigation bake failed: House has no configured NavigationRegion2D")
		house.queue_free()
		quit(1)
		return

	var obstruction_count: int = geometry_validator.obstruction_count
	var save_error: Error = ResourceSaver.save(navigation_polygon, NAVIGATION_RESOURCE_PATH)
	print(
		"Navigation bake | obstructions=%d | polygons=%d | save=%s"
		% [obstruction_count, navigation_polygon.get_polygon_count(), error_string(save_error)]
	)
	house.queue_free()
	quit(0 if save_error == OK and obstruction_count > 0 and navigation_polygon.get_polygon_count() > 0 else 1)