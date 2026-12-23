###################################################
# Part of GDSiON tests                            #
# Copyright (c) 2024 Yuri Sizov and contributors  #
# Provided under MIT                              #
###################################################

extends "res://TestBase.gd"

var group: String = "Regressions"
var name: String = "A voice definition reads @er the way MML does"

const CHECKS_SCRIPT := "./run/voice-envelope-reset/checks.gd"


func run(_scene_tree: SceneTree) -> void:
	_run_check_script(CHECKS_SCRIPT, { "envelope_reset": 8 })
