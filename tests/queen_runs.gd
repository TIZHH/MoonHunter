extends SceneTree
var g

func _initialize():
	call_deferred("run")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	var reached=0
	var lost=0
	var wins=0
	var errors=0
	var duo="duo" in OS.get_cmdline_user_args()
	for a in 4:
		for b in range(a+1,4):
			for n in 2:
				seed(625+n)
				g.pair=[a,b]
				g.variant_index=2 if n else 0
				g.begin_hunt()
				var start_hp=0
				for f in 60*230:
					if g.mode=="reward":
						g.activate("take",0,not duo)
						if g.mode=="awaken":
							g.edit_card(0,false)
							g.activate("confirm_awake")
						if g.wave==4:
							g.activate("destination")
							start_hp=g.hp
							reached+=1
							if not g.queen: errors+=1
						g.activate("continue")
					if g.mode=="end": break
					var dest=g.CENTER+Vector2(342,164)*Vector2.from_angle(f/60.0*0.84)
					g.walking=g.hero.direction_to(dest)
					if g.swap_cd<=0 and g.elapsed>1.25: g.switch_mask()
					var web=not g.loom.line.is_empty() and g.loom.left<0.2 and g.loom.danger(g,g.hero+g.walking*35)
					if g.dash_cd<=0 and (web or g.dash_primed or g.nearest(g.hero,62)!=null): g.do_dash()
					g.step(1.0/60)
				if g.mode!="end" or not g.Trial.valid_result(g.last_result): errors+=1
				var code=g.Ledger.encode(g.last_result)
				if g.Ledger.decode(code).seed!=g.hunt_seed: errors+=1
				if duo and g.win and g.Ledger.slot(g.pair,true) not in g.ledger.duo: errors+=1
				wins+=int(g.win)
				lost+=start_hp-g.hp
				print(g.pair," t=",int(g.survived)," hp=",start_hp,"->",g.hp," knots=",g.loom.broken," victory=",g.win," code=",code)
	print("full runs=12 reached=",reached," wins=",wins," damage taken=",lost," invalid=",errors)
	quit(1 if errors or not wins else 0)
