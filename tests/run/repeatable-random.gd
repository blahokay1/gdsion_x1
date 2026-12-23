###################################################
# Part of GDSiON tests                            #
# Copyright (c) 2024 Yuri Sizov and contributors  #
# Provided under MIT                              #
###################################################

extends "res://TestBase.gd"

var group: String = "Regressions"
var name: String = "Random phase and noise LFO repeat exactly"

const CHECKS_SCRIPT := "./run/repeatable-random/checks.gd"


func run(_scene_tree: SceneTree) -> void:
	_run_check_script(CHECKS_SCRIPT, { "one_process": 4 })

	# The same songs in two separate programs must give the same audio.
	var prints: Array[String] = []
	for attempt in 2:
		var output: Array = []
		OS.execute(OS.get_executable_path(),
				["--headless", "--path", ".", "-s", CHECKS_SCRIPT, "--", "fingerprint"], output, true)
		for line in "".join(output).split("\n"):
			if line.begins_with("FINGERPRINT "):
				prints.append(line.strip_edges())

	_assert_equal("two programs report audio", prints.size(), 2)
	if prints.size() == 2:
		_assert_equal("two programs render the same audio", prints[0], prints[1])
