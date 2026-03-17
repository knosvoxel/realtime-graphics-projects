extends Node3D

signal interacted(body)

func _on_static_body_3d_interacted(body):
	emit_signal("interacted", body)
