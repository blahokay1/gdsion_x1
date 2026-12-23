###################################################
# Part of GDSiON tests                            #
# Copyright (c) 2024 Yuri Sizov and contributors  #
# Provided under MIT                              #
###################################################

extends "res://TestBase.gd"

var group: String = "Regressions"
var name: String = "Upstream pull requests 39-41"

const CHECKS_SCRIPT := "./run/upstream-fixes/checks.gd"
# Group name and how many checks it reports, so a silent early exit cannot pass.
const CHECK_GROUPS := { "render": 4, "stream": 4, "revoice": 5 }


# Each group gets its own process: a second driver that plays a note after an
# earlier driver has been freed crashes, and later tests create drivers too.
func run(_scene_tree: SceneTree) -> void:
	for check_group: String in CHECK_GROUPS:
		var output: Array = []
		var code := OS.execute(OS.get_executable_path(),
				["--headless", "--path", ".", "-s", CHECKS_SCRIPT, "--", check_group], output, true)

		var reported := 0
		for line in "".join(output).split("\n"):
			if not line.begins_with("CHECK "):
				continue
			var parts := line.strip_edges().split(" ", false, 2)
			reported += 1
			_assert_equal(parts[2], parts[1], "ok")

		_assert_equal("%s: exit code" % check_group, code, 0)
		_assert_equal("%s: checks reported" % check_group, reported, CHECK_GROUPS[check_group])
