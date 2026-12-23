###################################################
# Part of GDSiON tests                            #
# Copyright (c) 2024 Yuri Sizov and contributors  #
# Provided under MIT                              #
###################################################

extends "res://CheckScript.gd"

const RANDOM_PHASE := "%6@0 @ph-1 o5 l16 cccccccc;"
const NOISE_LFO := "%6@0 @lfo5,3 ma127 mp64 o5 l2 c;"


func check_one_process() -> void:
	for mml: String in [RANDOM_PHASE, NOISE_LFO]:
		var first := driver.render(mml, 44100, 1)
		driver.render("%6@0 @ph-1 o5 l32 cccc;", 4096, 1) # Uses some random numbers in between.
		check("'%s' renders the same twice" % mml, driver.render(mml, 44100, 1) == first)

	check("phase is still random from note to note",
			driver.render(RANDOM_PHASE, 22050, 1) != driver.render(RANDOM_PHASE.replace("@ph-1", "@ph0"), 22050, 1))
	check("the noise LFO still changes the sound",
			driver.render(NOISE_LFO, 22050, 1) != driver.render(NOISE_LFO.replace("ma127 mp64", "ma0 mp0"), 22050, 1))


func check_fingerprint() -> void:
	var audio := driver.render(RANDOM_PHASE, 44100, 1)
	audio.append_array(driver.render(NOISE_LFO, 44100, 1))
	print("FINGERPRINT %d" % hash(audio))
