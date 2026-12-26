extends SceneTree

# Identical movement and starting seeds for both close-range builds.
# One route switches on cooldown, the other waits for nearby enemies.
func _initialize():
	call_deferred("run")

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	for variant in 2:
		for patient in [false,true]:
			var times=[]
			var wins=0
			var damage=0
			var hits={}
			for s in 4:
				seed(168+s)
				g.pair=[g.FOX,g.WOLF]
				g.variant_index=variant
				g.begin_hunt()
				for frame in 60*225:
					if g.mode=="end": break
					if g.mode=="reward":
						g.activate("skip")
						if g.mode=="awaken":
							g.edit_card(s%2,false)
							g.activate("confirm_awake")
						g.activate("continue")
					var theta=frame*0.014
					var dst=g.CENTER+Vector2(356,169)*Vector2.from_angle(theta)
					g.walking=g.hero.direction_to(dst)
					var t=g.nearest(g.hero,220)
					if g.swap_cd<=0 and g.elapsed>1.25:
						if not patient or (t!=null and (g.current()==g.FOX or t.ice>0 or g.hero.distance_to(t.p)<125 or g.swap_cd< -1.4)):
							g.switch_mask()
					if g.dash_cd<=0 and g.nearest(g.hero,64)!=null: g.do_dash()
					var before=g.hp
					g.step(1.0/60)
					if before>g.hp:
						damage+=1
						hits[g.last_hit]=hits.get(g.last_hit,0)+1
				times.append(int(g.survived))
				if g.win: wins+=1
			print(g.starter()[0]," timed=",patient," wins=",wins," times=",times," damage=",damage," ",hits)
	quit()
