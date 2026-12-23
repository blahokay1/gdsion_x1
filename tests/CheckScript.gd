###################################################
# Part of GDSiON tests                            #
# Copyright (c) 2024 Yuri Sizov and contributors  #
# Provided under MIT                              #
###################################################

# Base for checks that run in their own process, because the fault they cover can
# crash or hang the engine. Prints "CHECK ok|fail <label>" per check.
extends SceneTree

const WATCHDOG_MSEC := 30000


class Messages extends Logger:
	var errors := PackedStringArray()
	var warnings := PackedStringArray()

	func _log_error(_function: String, _file: String, _line: int, code: String,
			rationale: String, _editor_notify: bool, error_type: int,
			_backtraces: Array[ScriptBacktrace]) -> void:
		var text := rationale if not rationale.is_empty() else code
		if error_type == ERROR_TYPE_WARNING:
			warnings.append(text)
		else:
			errors.append(text)


var driver: SiONDriver = null
var messages := Messages.new()

var _done := false
var _watchdog := Thread.new()


func _initialize() -> void:
	_watchdog.start(_watch)
	await process_frame
	driver = SiONDriver.create()
	root.add_child(driver)
	await process_frame

	OS.add_logger(messages)
	var group := OS.get_cmdline_user_args()[0]
	await call("check_" + group)
	OS.remove_logger(messages)

	root.remove_child(driver)
	driver.free()
	_done = true
	_watchdog.wait_to_finish()
	quit()


# A hang blocks the main thread for good, so another thread has to end the process.
func _watch() -> void:
	var deadline := Time.get_ticks_msec() + WATCHDOG_MSEC
	while not _done:
		if Time.get_ticks_msec() > deadline:
			OS.kill(OS.get_process_id())
		OS.delay_msec(50)


func check(label: String, passed: bool) -> void:
	print("CHECK %s %s" % ["ok" if passed else "fail", label])


func peak(samples: PackedFloat64Array, from := 0, to := -1) -> float:
	var highest := 0.0
	for i in range(from, samples.size() if to < 0 else to):
		highest = maxf(highest, absf(samples[i]))
	return highest
