extends Node
func _ready() -> void:
	for f in DirAccess.get_files_at("res://scripts"): if f.ends_with(".gd"): load("res://scripts/" + f)
	for f in DirAccess.get_files_at("res://dev"): if f.ends_with(".gd"): load("res://dev/" + f)
	print("CHK FIM"); get_tree().quit()
