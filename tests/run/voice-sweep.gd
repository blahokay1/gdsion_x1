###################################################
# Part of GDSiON tests                            #
# Copyright (c) 2024 Yuri Sizov and contributors  #
# Provided under MIT                              #
###################################################

extends "res://TestBase.gd"

var group: String = "Regressions"
var name: String = "A voice saved as MML keeps its pitch sweep"

const CHECKS_SCRIPT := "./run/voice-sweep/checks.gd"


func run(_scene_tree: SceneTree) -> void:
	_run_check_script(CHECKS_SCRIPT, { "sweep": 5 })
