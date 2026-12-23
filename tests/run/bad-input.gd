###################################################
# Part of GDSiON tests                            #
# Copyright (c) 2024 Yuri Sizov and contributors  #
# Provided under MIT                              #
###################################################

extends "res://TestBase.gd"

var group: String = "Regressions"
var name: String = "Malformed voices, empty loops and unrecognized MML"


func run(_scene_tree: SceneTree) -> void:
	_run_check_script("./run/bad-input/checks.gd", {
		"voices": 18, "song": 2, "empty_loops": 8, "real_loops": 3, "unknown_text": 5, "timer": 3,
	})
