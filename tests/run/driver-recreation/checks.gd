###################################################
# Part of GDSiON tests                            #
# Copyright (c) 2024 Yuri Sizov and contributors  #
# Provided under MIT                              #
###################################################

# Run by ../driver-recreation.gd. Prints "CHECK ok|fail <label>".
extends SceneTree

# A four-operator voice, so that each driver asks for several FM operators.
const SONG := """#OPN@1{2 7
15 09 00 05 01 27 0 02 5 0
15 00 00 05 15 31 0 02 0 0
15 00 00 05 00 27 0 02 0 0
13 03 00 08 00 00 0 02 7 0};
%6@1 o5 l8 cegc; %6@0 o4 l4 cg;
"""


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

	var first_render := PackedFloat64Array()
	for number in [1, 2, 3]:
		var errors := ErrorCounter.new()
		OS.add_logger(errors)

		var driver := SiONDriver.create()
		root.add_child(driver)
		await process_frame

		var rendered := driver.render(SONG, 44100, 1)
		if number == 1:
			first_render = rendered
			_check("driver 1 renders audible sound", _peak(rendered) > 0.01)
		else:
			_check("driver %d renders the same audio as driver 1" % number, rendered == first_render)

		driver.stream()
		driver.set_stream_event_enabled(true)
		driver.note_on(60, SiONVoice.new(), 0.0)
		var loudest := 0.0
		for i in 8:
			var event: SiONEvent = await driver.streaming
			for frame in event.get_stream_buffer():
				loudest = maxf(loudest, absf(frame.x))
		_check("driver %d streams an audible note" % number, loudest > 0.01)

		driver.stop()
		# Leave the driver's own signal before freeing it.
		await process_frame
		root.remove_child(driver)
		driver.free()

		_check("driver %d raises no engine errors" % number, errors.count == 0)
		OS.remove_logger(errors)

	# A driver freed without ever playing must not disturb the next one either.
	var idle := SiONDriver.create()
	root.add_child(idle)
	await process_frame
	root.remove_child(idle)
	idle.free()
	var last := SiONDriver.create()
	root.add_child(last)
	await process_frame
	_check("a driver after an unused one renders the same audio",
			last.render(SONG, 44100, 1) == first_render)
	root.remove_child(last)
	last.free()

	# Every check above also has to survive to here.
	_check("every driver was freed cleanly", true)
	quit()


func _check(label: String, passed: bool) -> void:
	print("CHECK %s %s" % ["ok" if passed else "fail", label])


func _peak(samples: PackedFloat64Array) -> float:
	var peak := 0.0
	for sample in samples:
		peak = maxf(peak, absf(sample))
	return peak
