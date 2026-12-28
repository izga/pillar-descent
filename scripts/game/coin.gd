class_name Coin
extends Area3D

signal collected(at: Vector3)

@export var spin_speed := 3.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	var mesh: MeshInstance3D = $Visual/Mesh
	mesh.material_override = Candy.material(Color("ffb81c"), 0.9, 0.12)
	var face: MeshInstance3D = mesh.duplicate()
	face.scale = Vector3(0.68, 1.25, 0.68)
	face.material_override = Candy.material(Color("ffe066"), 0.9, 0.2)
	$Visual.add_child(face)


func _process(delta: float) -> void:
	$Visual.rotate_y(spin_speed * delta)


func _on_body_entered(body: Node3D) -> void:
	if body is Ball and not is_queued_for_deletion():
		collected.emit(global_position)
		queue_free()
