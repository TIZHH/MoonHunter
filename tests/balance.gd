extends SceneTree
# Fixed movement pattern for comparing versions, not a human win-rate estimate.
func _initialize():
	call_deferred("run")

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	var args=OS.get_cmdline_user_args()
	var length=int(args[0]) if args.size()>0 else 2
	var focused=args.size()>1 and args[1]=="focus"
	var runs=[]
	var total=0
	var slams={"raise":0,"thud":0,"hits":0}
	g.sound_hook=func(cue):
		if cue in ["raise","thud"]: slams[cue]+=1
		if cue=="hurt" and g.last_hit=="重甲落锤": slams.hits+=1
	for a in 4:
		for b in range(a+1,4):
			var times=[]
			var wins=0
			var reached=0
			for s in 4:
				seed(625+s)
				g.pair=[a,b]
				g.begin_hunt()
				for f in 60*215:
					if g.mode=="reward":
						if g.deck.size()<length:
							g.activate("take",0)
							g.deck.append(g.collection.size()-1)
						else: g.activate("skip")
						if g.mode=="awaken":
							g.edit_card(g.deck[s%2],false)
							g.activate("confirm_awake")
						if focused and g.forge_mask()>=0: g.activate("forge",2)
						g.activate("continue")
					if g.mode=="end": break
					var dest=Vector2(640,354)+Vector2(342,164)*Vector2.from_angle(f/60.0*0.84)
					g.walking=g.hero.direction_to(dest)
					if g.swap_cd<=0 and g.elapsed>1.25: g.switch_mask()
					if g.dash_cd<=0 and g.nearest(g.hero,62)!=null: g.do_dash()
					g.step(1.0/60)
				if g.mode!="end":
					printerr("Timed out for ",g.pair," seed ",g.hunt_seed)
					quit(1)
					return
				times.append(int(g.survived))
				runs.append({"seed":g.hunt_seed,"pair":g.pair.duplicate(),"slots":length,
					"seconds":snappedf(g.survived,0.01),"hp":g.hp,"boss":g.boss!=null,
					"win":g.win,"kills":g.kills,"bursts":g.ember_bursts,"cards":g.last_result.cards,"forms":g.forms.duplicate()})
				if g.win: wins+=1
				if g.boss!=null: reached+=1
			print(g.pair," reached ",reached," won ",wins," times ",times)
			total+=wins
	print("Slots ",length,", total wins: ",total,"/24")
	print("Ground strikes: ",slams)
	var file=FileAccess.open("res://.build/balance-%d%s.json"%[length,"-focus" if focused else ""],FileAccess.WRITE)
	file.store_string(JSON.stringify(runs,"  "))
	file.close()
	quit()
