class_name Hats
## The wardrobe. Hats are only for looks: they never change how Plop moves.

const LIST: Array[Dictionary] = [
	{"id": "none", "name": "Au Naturel", "price": 0},
	{"id": "party", "name": "Party Animal", "price": 40},
	{"id": "cherry", "name": "Cherry on Top", "price": 80},
	{"id": "propeller", "name": "Propeller Head", "price": 130},
	{"id": "cone", "name": "Under Construction", "price": 180},
	{"id": "donut", "name": "Glazed and Confused", "price": 210},
	{"id": "chef", "name": "Le Chef", "price": 240},
	{"id": "duck", "name": "Duck Friend", "price": 300},
	{"id": "candle", "name": "Birthday Plop", "price": 340},
	{"id": "tophat", "name": "Sir Plop", "price": 380},
	{"id": "viking", "name": "Plop the Terrible", "price": 460},
	{"id": "icecream", "name": "Brain Freeze", "price": 500},
	{"id": "unicorn", "name": "Plopicorn", "price": 550},
	{"id": "halo", "name": "Totally Innocent", "price": 650},
	{"id": "frog", "name": "Frog Prince", "price": 750},
	{"id": "crown", "name": "King of Cake", "price": 900},
]


## Builds a hat for a ball of radius 1, standing on top of it.
static func build(id: String) -> Node3D:
	var root := Node3D.new()
	match id:
		"party":
			_cone(root, 0.5, 0.0, 1.0, "ff4f8b", Vector3(0, 0.45, 0))
			_cone(root, 0.36, 0.24, 0.16, "ffe14d", Vector3(0, 0.38, 0))
			_ball(root, 0.16, "fff7d6", Vector3(0, 0.98, 0))
		"cherry":
			_ball(root, 0.42, "e8203a", Vector3(0, 0.3, 0))
			_cone(root, 0.045, 0.035, 0.6, "4c8c2b", Vector3(0.1, 0.85, 0), Vector3(0, 0, -20))
			_ball(root, 0.18, "5cb338", Vector3(0.33, 1.08, 0), Vector3(1.4, 0.4, 0.8))
		"propeller":
			_ball(root, 0.66, "3d7bff", Vector3(0, -0.12, 0), Vector3(1, 0.75, 1))
			_cone(root, 0.05, 0.05, 0.3, "ffe14d", Vector3(0, 0.48, 0))
			var blades := Node3D.new()
			blades.name = "Spin"
			blades.position.y = 0.64
			root.add_child(blades)
			_ball(blades, 0.4, "ff4545", Vector3(0.4, 0, 0), Vector3(1, 0.12, 0.35))
			_ball(blades, 0.4, "ffd935", Vector3(-0.4, 0, 0), Vector3(1, 0.12, 0.35))
		"cone":
			_cone(root, 0.72, 0.72, 0.1, "ff7a1f", Vector3(0, -0.02, 0))
			_cone(root, 0.5, 0.1, 1.05, "ff7a1f", Vector3(0, 0.5, 0))
			_cone(root, 0.4, 0.27, 0.32, "ffffff", Vector3(0, 0.52, 0))
		"chef":
			_cone(root, 0.52, 0.56, 0.45, "ffffff", Vector3(0, 0.12, 0))
			for i in 5:
				var a := i * TAU / 5.0
				_ball(root, 0.36, "ffffff", Vector3(sin(a) * 0.38, 0.55, cos(a) * 0.38))
			_ball(root, 0.42, "ffffff", Vector3(0, 0.72, 0))
		"duck":
			_ball(root, 0.42, "ffdf2e", Vector3(0, 0.22, 0), Vector3(1.25, 0.8, 1))
			_ball(root, 0.29, "ffdf2e", Vector3(0.05, 0.68, 0.12))
			_ball(root, 0.14, "ff8a1f", Vector3(0.05, 0.62, 0.42), Vector3(1.2, 0.5, 1.1))
			_ball(root, 0.055, "1a1022", Vector3(-0.08, 0.78, 0.36))
			_ball(root, 0.055, "1a1022", Vector3(0.19, 0.78, 0.36))
		"tophat":
			_cone(root, 0.85, 0.85, 0.07, "2b2140", Vector3(0, 0.0, 0))
			_cone(root, 0.5, 0.58, 0.85, "2b2140", Vector3(0, 0.44, 0))
			_cone(root, 0.53, 0.54, 0.18, "ff4f8b", Vector3(0, 0.14, 0))
		"viking":
			_ball(root, 0.7, "a9b3c4", Vector3(0, -0.12, 0), Vector3(1, 0.8, 1))
			_cone(root, 0.72, 0.72, 0.12, "c98a3c", Vector3(0, -0.05, 0))
			for s: float in [-1.0, 1.0]:
				_cone(root, 0.2, 0.13, 0.4, "fff3dc", Vector3(s * 0.78, 0.12, 0), Vector3(0, 0, s * -65))
				_cone(root, 0.13, 0.0, 0.5, "fff3dc", Vector3(s * 1.02, 0.42, 0), Vector3(0, 0, s * -12))
		"unicorn":
			_cone(root, 0.2, 0.0, 1.0, "ffd76a", Vector3(0, 0.38, 0.25), Vector3(20, 0, 0))
			var colors := ["ff6fa3", "ffb347", "ffe14d", "62d98b", "58a8ff", "b07bff"]
			for i in colors.size():
				_ball(root, 0.24, colors[i], Vector3(0.12 * sin(i * 2.0), 0.16 - i * 0.13, -0.1 - i * 0.16))
		"halo":
			var ring := TorusMesh.new()
			ring.inner_radius = 0.42
			ring.outer_radius = 0.58
			_mesh(root, ring, "fff08a", Vector3(0, 0.55, 0), Vector3(12, 0, 0), Vector3.ONE, 0.6)
		"donut":
			var bun := TorusMesh.new()
			bun.inner_radius = 0.2
			bun.outer_radius = 0.66
			_mesh(root, bun, "ff8fbd", Vector3(0, 0.12, 0), Vector3(8, 0, 0))
			for i in 9:
				var a := i * TAU / 9.0
				_ball(root, 0.055, Candy.SPRINKLES[i % 4], Vector3(sin(a) * 0.43, 0.36, cos(a) * 0.43), Vector3(1.6, 0.7, 0.8))
		"candle":
			_cone(root, 0.6, 0.56, 0.3, "fff3dc", Vector3(0, 0.04, 0))
			_cone(root, 0.13, 0.13, 0.7, "4fc9ff", Vector3(0, 0.5, 0))
			_ball(root, 0.13, "ff8a1f", Vector3(0, 0.98, 0), Vector3(0.8, 1.5, 0.8))
			_ball(root, 0.07, "fff08a", Vector3(0, 0.95, 0.08), Vector3(0.8, 1.4, 0.8))
		"icecream":
			_ball(root, 0.5, "ffb3cf", Vector3(0, 0.12, 0), Vector3(1.1, 0.8, 1.1))
			_ball(root, 0.4, "c9ffe6", Vector3(0.05, 0.55, 0))
			_cone(root, 0.36, 0.02, 0.8, "e0a050", Vector3(0.1, 1.1, 0), Vector3(0, 0, -10))
		"frog":
			_ball(root, 0.6, "5cc94a", Vector3(0, 0.02, 0), Vector3(1.15, 0.7, 1))
			for s: float in [-1.0, 1.0]:
				_ball(root, 0.2, "5cc94a", Vector3(s * 0.36, 0.42, 0.18))
				_ball(root, 0.14, "ffffff", Vector3(s * 0.36, 0.46, 0.28))
				_ball(root, 0.07, "1a1022", Vector3(s * 0.36, 0.47, 0.39))
			_cone(root, 0.18, 0.24, 0.2, "ffd84d", Vector3(0, 0.5, -0.05))
		"crown":
			_cone(root, 0.55, 0.6, 0.4, "ffb31a", Vector3(0, 0.1, 0))
			_cone(root, 0.58, 0.58, 0.14, "b0338f", Vector3(0, -0.02, 0))
			for i in 6:
				var a := i * TAU / 6.0
				var at := Vector3(sin(a) * 0.52, 0.42, cos(a) * 0.52)
				_cone(root, 0.16, 0.0, 0.42, "ffb31a", at)
				_ball(root, 0.09, ["ff4f6b", "4fc9ff"][i % 2], at + Vector3(0, 0.22, 0))
	return root


static func _ball(parent: Node3D, radius: float, color: String, at: Vector3, scale := Vector3.ONE) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 20
	mesh.rings = 10
	_mesh(parent, mesh, color, at, Vector3.ZERO, scale)


static func _cone(parent: Node3D, bottom: float, top: float, height: float, color: String, at: Vector3, turn := Vector3.ZERO) -> void:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = height
	mesh.radial_segments = 24
	mesh.rings = 1
	_mesh(parent, mesh, color, at, turn)


static func _mesh(parent: Node3D, mesh: Mesh, color: String, at: Vector3, turn := Vector3.ZERO, scale := Vector3.ONE, glow := 0.0) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = Candy.material(Color(color), 0.4, glow)
	node.position = at
	node.rotation_degrees = turn
	node.scale = scale
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
