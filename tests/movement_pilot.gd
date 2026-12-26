extends SceneTree
var g

func _initialize():
	call_deferred("run")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	var wins=[0,0,0]
	var uses=[0,0]
	var errors=0
	for a in 4:
		for b in range(a+1,4):
			var result=[]
			for n in [2,3,4]:
				var clear=0
				var best_time=999
				for sample in 2:
					seed(625+sample)
					g.pair=[a,b]
					g.variant_index=2
					g.begin_hunt()
					for f in 60*220:
						if g.mode=="reward":
							if g.deck.size()<n:
								var k=g.choices.find(g.SILK if g.SILK not in g.collection else g.PURSUIT)
								g.activate("take",maxi(0,k),true)
							else: g.activate("skip")
							if g.mode=="awaken":
								var preferred=g.PURSUIT if sample==0 else g.SILK
								var id=g.collection.find(preferred)
								g.edit_card(id if id in g.deck else 0,false)
								g.activate("confirm_awake")
							g.activate("continue")
						if g.mode=="end": break
						var dest=g.CENTER+Vector2(342,164)*Vector2.from_angle(f/60.0*0.84)
						g.walking=g.hero.direction_to(dest)
						if g.swap_cd<=0 and g.elapsed>1.25: g.switch_mask()
						if g.dash_cd<=0 and (g.dash_primed or g.nearest(g.hero,62)!=null): g.do_dash()
						g.step(1.0/60)
					uses[0]+=g.pursuit_casts
					uses[1]+=g.thread_hits
					if g.win:
						clear+=1
						best_time=mini(best_time,int(g.survived))
					if g.mode!="end" or not g.Trial.valid_result(g.last_result): errors+=1
				wins[n-2]+=clear
				result.append([clear,best_time])
			print(g.starter()[0]," 2/3/4 [wins, fastest] ",result)
	print("36 runs, wins per 12 ",wins," extra casts / cuts ",uses," errors ",errors)
	quit(1 if errors or uses.min()==0 else 0)
