###################################################
# Part of GDSiON tests                            #
# Copyright (c) 2024 Yuri Sizov and contributors  #
# Provided under MIT                              #
###################################################

extends "res://CheckScript.gd"

const DEFINITION := "#@0{0 0 0\n0 63 00 00 28 00 00 1 0 04 0 0 0 0 0}\n"
# What follows the definition, and whether the envelope restarts on each note.
# As in MML, only "@er1" turns that on.
const CASES := { "": false, "@er;": false, "@er0;": false, "@er1;": true }


func check_envelope_reset() -> void:
	for written: String in CASES:
		var expected: bool = CASES[written]
		var voice := SiONVoice.new()
		voice.set_by_mml(DEFINITION + written)
		var saved := voice.get_mml(0)
		check("'%s' is saved as %s" % [written, _word(expected)], _resets(saved) == expected)

		var reloaded := SiONVoice.new()
		reloaded.set_by_mml(saved)
		check("'%s' is still %s after loading it again" % [written, _word(expected)],
				_resets(reloaded.get_mml(0)) == expected)


func _resets(saved: String) -> bool:
	return "@er1" in saved.get_slice("}", 1)


func _word(reset: bool) -> String:
	return "on" if reset else "off"
