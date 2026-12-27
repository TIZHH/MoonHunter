extends SceneTree

var g
var failures=0

func _initialize():
	call_deferred("run")

func check(ok,msg):
	if not ok:
		printerr("FAIL: ",msg)
		failures+=1

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	seed(71)
	for a in 4:
		for b in 4:
			if a==b: continue
			for card in g.CARDS.size():
				g.pair=[a,b]
				g.begin_hunt()
				g.collection=[card,2,0]
				g.deck=[0,1,2]
				g.awake=0
				g.spawn(3,g.hero+Vector2(83,3))
				g.cast_card()
				check(g.slot==1 and g.current()==a,"stay on caster")
				g.cast_card()
				check(g.slot==1,"cooldown")
				for t in 150: g.step(1.0/60)
				check(g.hero.is_finite(),"position")
	g.finish_wave()
	g.activate("take",0)
	g.edit_card(3,true)
	check(g.deck==[0,1,2,3],"equip spare")
	g.edit_card(1,false)
	g.edit_card(3,false)
	check(g.deck==[0,3,2,1],"reorder")
	g.edit_card(3,true)
	g.edit_card(1,true)
	g.edit_card(2,true)
	check(g.deck.size()==2,"min deck")
	for a in 4:
		for b in range(a+1,4):
			g.pair=[a,b]
			g.begin_hunt()
			var hp=[]
			for f in 60*200:
				if g.mode=="reward":
					hp.append(g.hp)
					g.activate("take",0)
					if g.mode=="awaken":
						g.edit_card(0,false)
						g.activate("confirm_awake")
					g.activate("continue")
				if g.mode=="end": break
				var dest=Vector2(640,354)+Vector2(342,164)*Vector2.from_angle(f/60.0*0.84)
				g.walking=g.hero.direction_to(dest)
				if g.card_cd<=0 and g.elapsed>1.25: g.cast_card()
				var e=g.nearest(g.hero,62)
				if e!=null and g.dash_cd<=0: g.do_dash()
				g.step(1.0/60)
			print("pair ",g.pair," HP ",hp," time ",int(g.survived)," kills ",g.kills," win ",g.win," boss ",int(g.boss.hp) if g.boss!=null else "-")
			check(g.mode=="end","run timeout")
			check(g.final_hits[a]+g.final_hits[b]==g.kills,"all defeats credited to the chosen pair")
	print("checks failed: ",failures)
	quit(1 if failures else 0)
