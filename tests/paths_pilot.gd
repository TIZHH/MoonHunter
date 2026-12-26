extends SceneTree
var g
func _initialize():
	call_deferred("run")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	var errors=0
	for route in 3:
		var wins=0
		var rewards=0
		var kills=0
		var reached=0
		var hp=0
		var times=[]
		for a in 4:
			for b in range(a+1,4):
				var outcomes=[]
				for n in 2:
					seed(625+n)
					g.pair=[a,b]
					g.variant_index=2 if n else 0
					g.begin_hunt()
					var time=-1.0
					for f in 60*220:
						if g.mode=="reward":
							if g.wave==3 and g.hunt.copy_id>=0:
								# Equip the copy for the same incoming mask on the next pass.
								g.activate("take",0)
								g.activate("card",g.hunt.copy_id)
								g.activate("card",g.deck[2])
								if g.deck[2]!=g.hunt.copy_id: errors+=1
							else: g.activate("take",0,true)
							if g.mode=="awaken":
								g.edit_card(0,false)
								g.activate("confirm_awake")
							if route and g.wave==2:
								g.activate("fork")
								g.activate("choose_route",route)
								g.activate("challenge")
							else: g.activate("continue")
							if not g.Checkpoint.valid(g.Checkpoint.snapshot(g)): errors+=1
						if g.mode=="end": break
						var dest=g.CENTER+Vector2(342,164)*Vector2.from_angle(f/60.0*0.84)
						g.walking=g.hero.direction_to(dest)
						if g.swap_cd<=0 and g.elapsed>1.25: g.switch_mask()
						if g.dash_cd<=0 and (g.dash_primed or g.nearest(g.hero,62)!=null): g.do_dash()
						g.step(1.0/60)
						if time<0 and g.hunt.foe!=null and not g.hunt.active():
							time=g.elapsed
							kills+=1
							times.append(snappedf(time,0.1))
					rewards+=int(g.hunt.copy_id>=0)
					reached+=int(g.wave>=3)
					wins+=int(g.win)
					hp+=g.hp
					if g.mode!="end" or not g.Trial.valid_result(g.last_result): errors+=1
					outcomes.append([int(time),g.wave,g.hp])
				print(g.pair," kill sec/wave/hp ",outcomes)
		print("route ",route," third wave passed ",reached," elite kills ",kills," rewards ",rewards," wins ",wins," hp ",hp," times ",times)
	print("invalid ",errors)
	quit(1 if errors else 0)
