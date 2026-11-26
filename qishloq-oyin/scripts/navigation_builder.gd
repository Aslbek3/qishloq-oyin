class_name VillageNavigation
extends NavigationRegion3D
## Yer ustida yurish uchun navigatsiya mesh'ini ish vaqtida yasaydi.
## Binolar, quduq, toshlar va daraxtlar to'siq sifatida kesib tashlanadi.


## polygons: Array[PackedVector2Array] (dunyo XZ koordinatasida), circles: Array[Vector3(x, z, radius)]
func bake(terrain: VillageTerrain, polygons: Array, circles: Array) -> void:
	var nm := NavigationMesh.new()
	nm.cell_size = 0.5
	nm.cell_height = 0.25
	nm.agent_radius = 0.5
	nm.agent_height = 1.75
	nm.agent_max_climb = 0.5
	nm.agent_max_slope = 45.0

	var src := NavigationMeshSourceGeometryData3D.new()
	src.add_faces(terrain.get_nav_faces(), Transform3D.IDENTITY)

	for poly in polygons:
		var pts: PackedVector2Array = poly
		var verts := PackedVector3Array()
		for p in pts:
			verts.append(Vector3(p.x, 0.0, p.y))
		var y := terrain.height_at(pts[0].x, pts[0].y) - 1.0
		src.add_projected_obstruction(verts, y, 5.0, true)

	for c in circles:
		var cv: Vector3 = c
		var verts := PackedVector3Array()
		for i in range(8):
			var a := TAU * i / 8.0
			verts.append(Vector3(cv.x + cos(a) * cv.z, 0.0, cv.y + sin(a) * cv.z))
		src.add_projected_obstruction(verts, terrain.height_at(cv.x, cv.y) - 1.0, 5.0, true)

	NavigationServer3D.bake_from_source_geometry_data(nm, src)
	navigation_mesh = nm
