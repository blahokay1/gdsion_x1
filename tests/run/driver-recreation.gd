###################################################
# Part of GDSiON tests                            #
# Copyright (c) 2024 Yuri Sizov and contributors  #
# Provided under MIT                              #
###################################################

extends "res://TestBase.gd"

var group: String = "Regressions"
var name: String = "Creating a driver after freeing one"

const CHECKS_SCRIPT := "./run/driver-recreation/checks.gd"
# How many checks the script reports, so a silent early exit cannot pass.
const CHECK_COUNT := 11


# Runs in its own process: the fault this covers takes the whole engine down.
func run(_scene_tree: SceneTree) -> void:
	var output: Array = []
	var code := OS.execute(OS.get_executable_path(),
			["--headless", "--path", ".", "-s", CHECKS_SCRIPT], output, true)

	var reported := 0
	for line in "".join(output).split("\n"):
		if not line.begins_with("CHECK "):
			continue
		var parts := line.strip_edges().split(" ", false, 2)
		reported += 1
		_assert_equal(parts[2], parts[1], "ok")

	_assert_equal("exit code", code, 0)
	_assert_equal("checks reported", reported, CHECK_COUNT)
