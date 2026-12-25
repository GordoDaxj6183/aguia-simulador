extends Node
func _ready() -> void:
	var a := OS.get_cmdline_user_args()[0]
	for k in ["real", "filme"]:
		var t := Time.get_ticks_msec(); var r: Array = load("res://scripts/sfx.gd").synth(k, 5); print(k, " ", Time.get_ticks_msec() - t, " ms ", (r[0] as AudioStreamWAV).get_length(), " s"); (r[0] as AudioStreamWAV).save_to_wav(a + "/grito_" + k + ".wav")
	get_tree().quit()
