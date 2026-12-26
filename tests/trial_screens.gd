extends "res://tests/trial_pilot.gd"

func snap(id):
	await capture_frame(id)

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	await snap("title_daily")
	g.activate("daily")
	await snap("daily")
	g.activate("trial_pick")
	g.activate("go")
	g.sound_on=true
	for f in 60*6: g.step(1.0/60)
	await snap("gold")
	g.hero=g.trial.sites[0]+Vector2.RIGHT*45
	for f in 29: g.step(1.0/60)
	await snap("glow")
	g.switch_mask()
	for f in 10: g.step(1.0/60)
	await snap("pulse")
	g.finish_wave()
	await snap("offering")
	g.sound_on=false
	g.trial_day=20261226
	g.begin_hunt()
	await pilot(true)
	print("first ",g.last_result)
	g.activate("redraft")
	g.activate("mask",g.WOLF)
	g.activate("mask",g.CROW)
	g.activate("mask",g.STAG)
	g.activate("go")
	await pilot(true)
	print("second ",g.last_result)
	await snap("trial_end")
	g.activate("compare")
	await snap("compare")
	g.activate("daily")
	g.pending_day=20261226
	await snap("best")
	quit()
