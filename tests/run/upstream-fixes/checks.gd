###################################################
# Part of GDSiON tests                            #
# Copyright (c) 2024 Yuri Sizov and contributors  #
# Provided under MIT                              #
###################################################

# Run by ../upstream-fixes.gd, one group per process. Prints "CHECK ok|fail <label>".
extends SceneTree


# A fault that only logs an engine error must still fail, so errors are counted.
class ErrorCounter extends Logger:
	var count := 0

	func _log_error(_function: String, _file: String, _line: int, _code: String,
			_rationale: String, _editor_notify: bool, error_type: int,
			_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type != ERROR_TYPE_WARNING:
			count += 1


func _initialize() -> void:
	await process_frame

	var driver := SiONDriver.create()
	root.add_child(driver)
	await process_frame

	var check_group := OS.get_cmdline_user_args()[0]
	if check_group == "render":
		_check_pitch_bend(driver)
		_check_amplitude_modulation(driver)
	else:
		driver.stream()
		driver.set_stream_event_enabled(true)
		if check_group == "stream":
			_check_note_arguments(driver)
			_check_exception_mode(driver)
		else:
			await _check_revoice(driver)
		driver.stop()
		# Leave the driver's own signal before freeing it.
		await process_frame

	root.remove_child(driver)
	driver.free()
	quit()


func _check(label: String, passed: bool) -> void:
	print("CHECK %s %s" % ["ok" if passed else "fail", label])


# Sign changes in a window of mono samples; proportional to the pitch of a simple tone.
func _crossings(samples: PackedFloat64Array, from: int) -> float:
	var count := 0
	for i in range(from + 1, from + 8000):
		if (samples[i - 1] < 0.0) != (samples[i] < 0.0):
			count += 1
	return count


# PR 41: a bend must slide over its length (the step overflowed 32 bits, so it jumped).
func _check_pitch_bend(driver: SiONDriver) -> void:
	var unbent := driver.render("%6@0 t60 o5 l4 c1;", 44100 * 3, 1)
	var bent := driver.render("%6@0 t60 o5 l4 c2*<c2;", 44100 * 3, 1)
	var early := _crossings(bent, 100) / maxf(_crossings(unbent, 100), 1.0)
	var late := _crossings(bent, 99225) / maxf(_crossings(unbent, 99225), 1.0)
	_check("the bend starts near the first note (ratio %.2f)" % early, early < 1.2)
	_check("the bend ends an octave up (ratio %.2f)" % late, absf(late - 2.0) < 0.05)


# PR 41: only operators with amplitude modulation switched on may be modulated.
func _check_amplitude_modulation(driver: SiONDriver) -> void:
	# The last number of each operator line is its modulation setting: 0 is off.
	var off := """#OPN@1{2 7
15 09 00 05 01 27 0 02 5 0
15 00 00 05 15 31 0 02 0 0
15 00 00 05 00 27 0 02 0 0
13 03 00 08 00 00 0 02 7 0};
"""
	var on := off.replace("02 5 0\n", "02 5 3\n").replace("02 0 0\n", "02 0 3\n").replace("02 7 0}", "02 7 3}")
	# Both renders use the modulating code path; only the depth differs.
	var shallow := "%6@1 o5 @lfo20,2 ma1 l1 c;"
	var deep := "%6@1 o5 @lfo20,2 ma64 l1 c;"
	_check("modulation leaves a voice that has it off alone",
			driver.render(off + shallow, 44100, 1) == driver.render(off + deep, 44100, 1))
	_check("modulation still reaches a voice that has it on",
			driver.render(on + shallow, 44100, 1) != driver.render(on + deep, 44100, 1))


# PR 40: track id, delay and quantize were passed in the wrong order.
func _check_note_arguments(driver: SiONDriver) -> void:
	var voice := SiONVoice.new()
	var held := driver.note_on(60, voice, 4.0, 0.0, 0.0, 5)
	_check("note_on uses the track id", held.get_track_id() == 5)
	var bent := driver.note_on_with_bend(60, 72, 1.0, voice, 4.0, 0.0, 0.0, 7)
	_check("note_on_with_bend uses the track id", bent.get_track_id() == 7)


# PR 39: the conflict mode is settable, and shifting without a step must not spin forever.
func _check_exception_mode(driver: SiONDriver) -> void:
	var exposed := driver.has_method("set_note_on_exception_mode")
	_check("note_on_exception_mode is exposed", exposed)
	# Without the binding the loop below could not be reached (or left), so report and stop.
	var refused := false
	if exposed:
		driver.set("note_on_exception_mode", 3) # Shift.
		var voice := SiONVoice.new()
		driver.note_on(60, voice, 4.0, 1.0, 0.0, 9)
		refused = driver.note_on(60, voice, 4.0, 1.0, 0.0, 9) == null
	_check("shift without quantize is refused", refused)


# PR 39: giving a playing track a voice of another kind indexed past a buffer.
func _check_revoice(driver: SiONDriver) -> void:
	var errors := ErrorCounter.new()
	OS.add_logger(errors)
	# Overwrite mode, so the second note takes over the first one's track.
	driver.set("note_on_exception_mode", 2)

	var fm := SiONVoice.new()
	var track_id := 0
	var survived := 0
	for module in [SiONDriver.MODULE_KS, SiONDriver.MODULE_PCM, SiONDriver.MODULE_SAMPLE]:
		var other := SiONVoice.create(module)
		track_id += 1
		var first := driver.note_on(60, fm, 0.0, 0.0, 0.0, track_id)
		# Right after a buffer is processed, every channel's index sits at its end.
		for i in 4:
			await driver.streaming
		var second := driver.note_on(60, other, 0.0, 0.0, 0.0, track_id)
		_check("the sounding track is re-voiced, module %d" % module, second == first)
		for i in 4:
			await driver.streaming
		survived += 1

	_check("survived changing the voice of a sounding track", survived == 3)
	_check("no engine errors while re-voicing", errors.count == 0)
	OS.remove_logger(errors)
