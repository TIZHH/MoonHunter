extends SceneTree

# Simple same-input comparison. No HP changes, warps or skipped combat steps.
var g
var failures=0
var runs=0
var wins=0
var lamps=0
var cleared=0

func _initialize():
	call_deferred("run")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	for day in [20261226,20261227,20261228]:
		for a in 4:
			for b in range(a+1,4):
				for variant in 2:
					g.trial_day=day
					g.pair=[a,b]
					g.variant_index=variant
					g.begin_hunt()
					await pilot()
					runs+=1
					wins+=int(g.win)
					lamps+=g.lit
					cleared+=int(g.lit==8 and g.win)
					print("%d %s lamps=%d spent=%d hp=%d time=%.2f kills=%d win=%s"%[day,g.starter()[0],g.lit,g.trial.spent,g.hp,g.survived,g.kills,str(g.win)])
					if g.mode!="end" or g.lit>8 or g.trial.spent>g.lit or not g.Trial.valid_result(g.last_result): failures+=1
	print("PILOT runs=%d wins=%d lights=%d complete=%d failures=%d"%[runs,wins,lamps,cleared,failures])
	quit(1 if failures or not cleared else 0)

func pilot(capture=false):
	var shot=false
	for f in 60*225:
		if g.mode=="reward":
			g.activate("take",0,true)
			if g.mode=="awaken":
				g.edit_card(0,false)
				g.activate("confirm_awake")
			g.activate("continue")
		if g.mode=="end": break
		var dest=g.CENTER+Vector2(342,164)*Vector2.from_angle(f/60.0*0.84)
		var seek=g.trial.open(g.elapsed)
		if seek: dest=g.trial.sites[g.trial.index]
		g.walking=g.hero.direction_to(dest) if g.hero.distance_to(dest)>4 else Vector2.ZERO
		if g.swap_cd<=0 and g.elapsed>1.25 and (not seek or g.trial.contains_hero(g)): g.switch_mask()
		if g.nearest(g.hero,62)!=null and g.dash_cd<=0: g.do_dash()
		g.step(1.0/60)
		if capture and not shot and g.mode=="fight" and g.wave==3 and g.elapsed>16.5:
			await capture_frame("moth")
			shot=true

func capture_frame(id):
	g.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.build/"+id+".png")
