extends SceneTree

# Small paired smoke test. Always follow the same path and use the same seed.
func _initialize():
	call_deferred("run")

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.trained=true
	g.save_path=""
	for pair in [[0,1],[2,3],[1,2]]:
		for draft in [false,true]:
			g.pair=pair.duplicate()
			g.hunt_seed=16
			g.begin_hunt(true)
			var camp=[]
			var peak=0
			for f in 60*230:
				if g.mode=="reward":
					camp.append([g.hp-g.healed,g.kills,roundi(g.power*100)])
					if draft:
						g.preview_slot=mini(3,g.deck.size())
						g.activate("pick_reward",0,true)
					else: g.activate("skip")
					if g.mode=="awaken":
						g.edit_card(g.deck.back(),false)
						g.activate("confirm_awake")
					g.activate("continue")
				if g.mode=="end": break
				var dest=g.CENTER+Vector2(342,164)*Vector2.from_angle(f*0.014)
				g.walking=g.hero.direction_to(dest)
				if g.swap_cd<=0 and g.elapsed>1.25: g.switch_mask()
				if g.dash_cd<=0 and g.nearest(g.hero,62)!=null: g.do_dash()
				g.step(1.0/60)
				peak=maxi(peak,g.enemies.size())
			print(pair," draft=",draft," camps=",camp," hp=",g.hp," time=",roundi(g.survived)," peak=",peak," win=",g.win)
	quit()
