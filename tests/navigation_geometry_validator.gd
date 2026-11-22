extends RefCounted

var obstruction_count: int = 0
var _operation_complete: bool = false


func bake_from_house(scene_tree: SceneTree, house: Node2D) -> NavigationPolygon:
	var navigation_region: NavigationRegion2D = house.get_node_or_null("NavigationRegion2D") as NavigationRegion2D
	if navigation_region == null or navigation_region.navigation_polygon == null:
		return null

	var navigation_polygon: NavigationPolygon = navigation_region.navigation_polygon.duplicate(true) as NavigationPolygon
	var source_geometry: NavigationMeshSourceGeometryData2D = NavigationMeshSourceGeometryData2D.new()
	_operation_complete = false
	NavigationServer2D.parse_source_geometry_data(
		navigation_polygon,
		source_geometry,
		house,
		Callable(self, "_on_operation_complete")
	)
	await _wait_for_operation(scene_tree)
	obstruction_count = source_geometry.get_obstruction_outlines().size()
	source_geometry.add_traversable_outline(
		PackedVector2Array([Vector2(32.0, 32.0), Vector2(928.0, 32.0), Vector2(928.0, 480.0), Vector2(32.0, 480.0)])
	)

	_operation_complete = false
	NavigationServer2D.bake_from_source_geometry_data(
		navigation_polygon,
		source_geometry,
		Callable(self, "_on_operation_complete")
	)
	await _wait_for_operation(scene_tree)
	return navigation_polygon


func geometry_signature(navigation_polygon: NavigationPolygon) -> Array[String]:
	var polygon_signatures: Array[String] = []
	var vertices: PackedVector2Array = navigation_polygon.get_vertices()
	for polygon_index: int in range(navigation_polygon.get_polygon_count()):
		var point_signatures: Array[String] = []
		for vertex_index: int in navigation_polygon.get_polygon(polygon_index):
			var point: Vector2 = vertices[vertex_index]
			point_signatures.append("%.3f,%.3f" % [point.x, point.y])
		point_signatures.sort()
		polygon_signatures.append(";".join(point_signatures))
	polygon_signatures.sort()
	return polygon_signatures


func _on_operation_complete() -> void:
	_operation_complete = true


func _wait_for_operation(scene_tree: SceneTree) -> void:
	while not _operation_complete:
		await scene_tree.process_frame