###################################################
# Part of GDSiON tests                            #
# Copyright (c) 2024 Yuri Sizov and contributors  #
# Provided under MIT                              #
###################################################

extends "res://CheckScript.gd"


# A wrong number of values used to be reported and then read anyway.
func check_voices() -> void:
	var bad := {
		"#@": "1 2 3 4", "#OPL@": "1", "#OPM@": "0 0 1 2 3", "#OPN@": "2 7 15 09",
		"#OPX@": "1", "#MA@": "1 2", "#AL@": "1 2",
	}
	for command: String in bad:
		var errors_before := messages.errors.size()
		var voice := SiONVoice.new()
		var result := voice.set_by_mml("%s0{%s};" % [command, bad[command]])
		check("%s with too few values is refused" % command, result == -1)
		check("%s with too few values says why" % command, messages.errors.size() > errors_before)

	var words := SiONVoice.new()
	check("a definition with no numbers is refused", words.set_by_mml("#OPN@0{abc};") == -1)
	check("a refused voice still plays as a plain voice",
			words.get_mml(0) == SiONVoice.new().get_mml(0))
	var good := SiONVoice.new()
	check("a good definition still loads",
			good.set_by_mml("#AL@3{0 0 1 0 63 0 0 63 0};") == 3)
	check("an empty definition is still accepted", SiONVoice.new().set_by_mml("#@2{};") == 2)


func check_song() -> void:
	var audio := driver.render("#OPN@1{2 7 15};\n%6@1 o5 c;", 22050, 1)
	check("a song with a malformed voice still renders", peak(audio) > 0.01)
	check("and reports it", not messages.errors.is_empty())


# Nothing after '$' takes time, so looping it would never return.
func check_empty_loops() -> void:
	for mml: String in ["%6@0 $;", "%6@0 o5 c16 $;", "%6@0 $ v12;", "$;"]:
		var errors_before := messages.errors.size()
		var audio := driver.render(mml, 22050, 1)
		check("'%s' returns" % mml, audio.size() == 22050)
		check("'%s' says why" % mml, messages.errors.size() > errors_before)


func check_real_loops() -> void:
	# A sixteenth at the default 120 BPM is 5512 samples, so this must repeat to reach the end.
	var looped := driver.render("%6@0 o5 $ c16;", 44100, 1)
	check("a loop with a note keeps sounding", peak(looped, 30000) > 0.01)
	var rest_loop := driver.render("%6@0 o5 $ [c16 r16]2;", 44100, 1)
	check("a loop made of repeats keeps sounding", peak(rest_loop, 30000) > 0.01)
	check("neither is reported", messages.errors.is_empty())


func check_unknown_text() -> void:
	var audio := driver.render("%6@0 o5 c h d;", 22050, 1)
	check("unrecognized text does not stop the song", peak(audio) > 0.01)
	check("it is warned about, by name",
			messages.warnings.size() == 1 and messages.warnings[0].contains("'h'"))
	messages.warnings.clear()
	driver.render("%6@0 o5 c d z", 22050, 1)
	check("text at the very end is warned about too",
			messages.warnings.size() == 1 and messages.warnings[0].contains("'z'"))
	messages.warnings.clear()
	driver.render("// a comment with h\n#TITLE{x};\n%6@0 /* h */ o5 l8 [c d]2 $ e&e r^16 < f+ > v10 (2 q6 @v80 p4 k3 t90 @lfo20 ma32 mp8;\n", 22050, 1)
	check("comments, directives and commands are not warned about", messages.warnings.is_empty())
	check("and nothing above is an error", messages.errors.is_empty())


# The built-in timer is a '$' loop of its own, and waits in a different way from a note.
func check_timer() -> void:
	driver.set_timer_interval(1)
	var fired: Array[int] = [0]
	driver.timer_interval.connect(func() -> void: fired[0] += 1)
	driver.stream()
	driver.set_stream_event_enabled(true)
	for i in 14:
		await driver.streaming
	check("the built-in timer keeps firing (%d times)" % fired[0], fired[0] > 2)
	check("and is not reported", messages.errors.is_empty())
	# This used to leave a loop of no length, which never returned.
	driver.set_timer_interval(0)
	for i in 4:
		await driver.streaming
	check("switching the timer off while playing returns", true)
	driver.stop()
	await process_frame
