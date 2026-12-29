class_name BaseCake
extends Node3D
## The big soft cake at the bottom. Only for looks: the Base body decides wins.

var _slab := MeshInstance3D.new()
var _trim: Array[MeshInstance3D] = []
var _cherries: Array[MeshInstance3D] = []


func _ready() -> void:
	add_child(_slab)
	for i in 16:
		var angle := i * TAU / 16.0
		var cherry := i % 4 == 0
		var mesh := SphereMesh.new()
		mesh.radius = 0.33
		mesh.height = 0.66
		mesh.radial_segments = 16
		mesh.rings = 8
		var blob := MeshInstance3D.new()
		blob.mesh = mesh
		blob.position = Vector3(sin(angle) * 2.85, 0.1, cos(angle) * 2.85)
		blob.scale = Vector3(1, 0.8, 1)
		blob.material_override = Candy.material(Color("fffaf0"), 0.2, 0.05)
		_slab.add_child(blob)
		if cherry:
			var red := MeshInstance3D.new()
			red.mesh = mesh
			red.scale = Vector3.ONE * 0.62
			red.position = blob.position + Vector3(0, 0.34, 0)
			red.material_override = Candy.material(Color("e8203a"), 0.9)
			red.set_meta("home", red.position)
			_slab.add_child(red)
			_cherries.append(red)
	# The slice builder leaves a hole for the rod. Cream fills the rest of it.
	var middle := CylinderMesh.new()
	middle.top_radius = 1.6
	middle.bottom_radius = 1.6
	middle.height = 0.3
	middle.radial_segments = 32
	var filling := MeshInstance3D.new()
	filling.mesh = middle
	filling.position.y = -0.14
	filling.material_override = Candy.material(Color("fffaf0"), 0.2, 0.05)
	_slab.add_child(filling)
	var plate := CylinderMesh.new()
	plate.top_radius = 4.2
	plate.bottom_radius = 3.4
	plate.height = 0.25
	plate.radial_segments = 48
	var dish := MeshInstance3D.new()
	dish.mesh = plate
	dish.position.y = -1.35
	dish.material_override = Candy.material(Color("f3f0ff"), 0.6)
	add_child(dish)


func set_theme(theme: Dictionary) -> void:
	for red in _cherries:
		red.position = red.get_meta("home")
		red.scale = Vector3.ONE * 0.62
		red.show()
	# A full ring made by the slice builder in two halves, scaled up.
	var batch: Array[ArrayMesh] = []
	for half in 2:
		var piece := PieceData.make(PieceData.Type.PLATFORM, half * 180.0, 180.0)
		batch.append(ArcBuilder.build_mesh(piece, TowerTheme.color(theme, "icing", 0), TowerTheme.color(theme, "sponge"), TowerTheme.color(theme, "cream")))
	for old in _trim:
		old.queue_free()
	_trim.clear()
	for mesh in batch:
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.scale = Vector3(1.45, 3.6, 1.45)
		node.material_override = Candy.material()
		_slab.add_child(node)
		_trim.append(node)


func wobble() -> void:
	scale = Vector3(1.08, 0.55, 1.08)
	create_tween().tween_property(self, "scale", Vector3.ONE, 1.1).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## The cherry nearest to Plop jumps off the cake: onto his head, or into his
## mouth when he already wears a hat. It also clears the view of his face.
func toss_cherry(plop: Plop) -> void:
	var red := _cherries[0]
	for other in _cherries:
		if other.global_position.distance_to(plop.global_position) < red.global_position.distance_to(plop.global_position):
			red = other
	var from := red.position
	var bare: bool = SaveGame.worn.hat == "none"
	var fly := func(t: float) -> void:
		var to := _slab.to_local(plop.global_position) + Vector3(0, 0.35 if bare else 0.0, 0)
		red.position = from.lerp(to, t) + Vector3(0, sin(t * PI) * 1.3, 0)
		red.scale = Vector3.ONE * lerpf(0.62, 0.35, t)
	var tween := create_tween()
	tween.tween_method(fly, 0.0, 1.0, 0.5)
	tween.tween_callback(func() -> void:
		red.hide()
		plop.squash(2.5)
		Sound.play("pop")
		if bare:
			plop.wear("cherry"))
