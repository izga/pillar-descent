class_name Coin
extends Area3D

signal collected

@export var spin_speed := 3.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	$Visual.rotate_y(spin_speed * delta)


func _on_body_entered(body: Node3D) -> void:
	if body is Ball:
		collected.emit()
		queue_free()
