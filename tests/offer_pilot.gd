extends SceneTree

# Replay the fourth-slot loss from tests/balance.gd with only the second pick changed.
func _initialize():
	call_deferred("run")

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	var report=[]
	for pick in [-1,0,1,2]:
		g.pair=[g.FOX,g.STAG]
		g.hunt_seed=3303315800
		g.weighted_draft=pick>=0
		g.begin_hunt(true)
		var offers=[]
		for frame in 60*215:
			if g.mode=="reward":
				if g.wave<=2:
					offers.append(g.choices.duplicate())
					g.activate("take",maxi(0,pick) if g.wave==2 else 0)
					g.deck.append(g.collection.size()-1)
				else: g.activate("skip")
				if g.mode=="awaken":
					g.edit_card(1,false)
					g.activate("confirm_awake")
				g.activate("continue")
			if g.mode=="end": break
			var dest=g.CENTER+Vector2(342,164)*Vector2.from_angle(frame/60.0*0.84)
			g.walking=g.hero.direction_to(dest)
			if g.swap_cd<=0 and g.elapsed>1.25: g.switch_mask()
			if g.dash_cd<=0 and g.nearest(g.hero,62)!=null: g.do_dash()
			g.step(1.0/60)
		if g.mode!="end":
			quit(1)
			return
		report.append({"pick":pick,"offers":offers,"win":g.win,"hp":g.hp,"time":g.last_result.time,"cards":g.last_result.cards})
	print(report)
	var file=FileAccess.open("res://.build/offer-pilot.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"  "))
	file.close()
	quit()
