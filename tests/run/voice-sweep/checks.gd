###################################################
# Part of GDSiON tests                            #
# Copyright (c) 2024 Yuri Sizov and contributors  #
# Provided under MIT                              #
###################################################

extends "res://CheckScript.gd"

const DEFINITION := "#@0{0 0 0\n0 63 00 00 28 00 00 1 0 04 0 0 0 0 0}\n"
const SONG := "\n%6@0 t120 o4 c2 r2;"


func check_sweep() -> void:
	for sweep: int in [-400, 400]:
		var voice := SiONVoice.new()
		voice.set_by_mml(DEFINITION + "q0 s0,0,%d;" % sweep)
		var saved := voice.get_mml(0)
		check("a sweep of %d is heard from the saved voice" % sweep, _moves(saved, sweep))

		var reloaded := SiONVoice.new()
		reloaded.set_by_mml(saved)
		check("a sweep of %d survives loading the saved voice" % sweep,
				_moves(reloaded.get_mml(0), sweep))

	var plain := SiONVoice.new()
	plain.set_by_mml(DEFINITION + "q0;")
	check("a voice without a sweep saves none", not "s," in plain.get_mml(0).get_slice("}", 1))


## Whether the note's pitch falls (negative sweep) or rises within its first 0.2 s.
func _moves(definition: String, sweep: int) -> bool:
	var samples := driver.render(definition + SONG, 8820, 1)
	var early := _pitch(samples, 0, 882)
	var late := _pitch(samples, 4410, 8820)
	if early <= 0.0 or late <= 0.0:
		return false
	return late < early * 0.7 if sweep < 0 else late > early * 1.4


## The pitch of a single tone in a stretch of samples, from its rising zero crossings.
func _pitch(samples: PackedFloat64Array, from: int, to: int) -> float:
	var rising := PackedInt32Array()
	for i in range(from + 1, to):
		if samples[i - 1] <= 0.0 and samples[i] > 0.0:
			rising.append(i)
	if rising.size() < 2:
		return 0.0
	return (rising.size() - 1) * 44100.0 / (rising[-1] - rising[0])
