extends SceneTree
var g

func _initialize():
	call_deferred("run")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	for sample in [[0,2,0],[0,2,1],[0,3,0],[2,3,3]]:
		var results=[]
		for plan in 6:
			seed(625+sample[2])
			g.pair=sample.slice(0,2)
			g.begin_hunt()
			if "pool_size" in g: g.pool_size=8
			var injury=""
			var offer=[]
			for f in 60*215:
				if g.mode=="reward":
					if g.wave==1:
						offer=g.choices.duplicate()
						g.activate("take",[0,0,0,1,2,0][plan])
						g.deck.insert([2,0,1,2,2,2][plan],2)
						if plan==5: g.activate("reverse")
					else: g.activate("skip")
					if g.mode=="awaken":
						g.edit_card(sample[2]%2,false)
						g.activate("confirm_awake")
					g.activate("continue")
				if g.mode=="end": break
				var dest=g.CENTER+Vector2(342,164)*Vector2.from_angle(f/60.0*0.84)
				g.walking=g.hero.direction_to(dest)
				if g.swap_cd<=0 and g.elapsed>1.25: g.switch_mask()
				if g.dash_cd<=0 and g.nearest(g.hero,62)!=null: g.do_dash()
				var hp=g.hp
				g.step(1.0/60)
				if hp>g.hp: injury="%s %s %s %.1f"%[g.last_hit,g.MASKS[g.current()],g.CARDS[g.collection[g.deck[g.slot]]],g.swap_cd]
			if plan==0: print(sample," candidates ",offer," last hurt ",injury)
			results.append(("win " if g.win else "lost ")+str(int(g.survived)))
		print("baseline, first, middle, pick2, pick3, reverse ",results)
	quit()
