extends SceneTree

# Opt-in deterministic comparison, not a survival test. Args after -- are
# hunter (0 bow / 1 shotgun), seed, whole minutes and optional pick strategy.
# The default always takes the first offer. "offense" prioritises crowd damage.
const OFFENSE=["damage","haste","twin","split","heavy","star","dual","pierce","repeater","pellets","blast","quick_reload","double","bore","clip","crit","crit_bonus","reach","size"]
const DT=1.0/60
const MINUTE=3600

func _initialize(): call_deferred("run")

func run():
	var args=OS.get_cmdline_user_args()
	var hunter=int(args[0]) if args.size()>0 else 0
	var run_seed=int(args[1]) if args.size()>1 else 12712
	var minutes=int(args[2]) if args.size()>2 else 20
	var offense=args.size()>3 and args[3]=="offense"
	if hunter not in [0,1] or minutes<1 or minutes>20:
		quit(2)
		return
	var g=load("res://solo.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.aim_mouse=false
	g.begin_run(hunter,run_seed)
	var first_form=-1.0
	var selected=""
	# Use the same absolute intervals on both sides of a balance comparison.
	var events=JSON.parse_string(FileAccess.get_file_as_string("res://data/solo_surge.json")).events
	var current=0
	var crest=0
	var samples=0
	var total=0
	var injuries=0
	var entry_kills=0
	var idle={"preview":0,"waves":0,"recovery":0,"raid":0,"regular":0}
	var longest=0
	var streak=0
	var returns=0
	var returning=false
	var picks_total=0
	var director=g.night.director
	for minute in minutes:
		var start=g.kills
		var population=0
		var near=0
		var empty=0
		var sparse=0
		var peak=0
		var hits=0
		var picks=0
		for frame in MINUTE:
			if g.mode=="improve":
				var pick=0
				if offense:
					var best=OFFENSE.size()
					for i in g.options.size():
						var priority=OFFENSE.find(g.options[i].id)
						if priority>=0 and priority<best:
							best=priority
							pick=i
				if first_form<0 and g.build.tier(g.options[pick])=="form":
					first_form=g.elapsed
					selected=g.options[pick].id
				g.pick(pick)
				picks+=1
			if g.mode!="fight":
				push_error("Unexpected mode at %s: %s"%[g.elapsed,g.mode])
				quit(1)
				return
			var target=g.CENTER+Vector2(cos(g.elapsed*0.65)*386,sin(g.elapsed*1.3)*163)
			for item in g.night.loot.active:
				if item.kind==1:
					target=item.p
					break
			g.walking=g.hero.direction_to(target)
			if g.card_cd<=0: g._trigger()
			g.hp=g.max_life
			g.step(DT)
			if g.hp<g.max_life: hits+=1
			var count=g.enemies.size()
			if current<events.size():
				var event=events[current]
				if g.elapsed+0.000001<event.at:
					entry_kills=g.kills
				elif g.elapsed<event.at+event.span:
					crest=maxi(crest,count)
					total+=count
					samples+=1
					if g.hp<g.max_life: injuries+=1
				else:
					print("SURGE ",JSON.stringify({"at":event.at,"peak":crest,"mean":float(total)/samples,"hits":injuries,"kills":g.kills-entry_kills}))
					current+=1
					crest=0
					total=0
					samples=0
					injuries=0
			population+=count
			peak=maxi(count,peak)
			var surge=director.surge
			var early=director.get("early_returns")==true
			if early and not returning: returns+=1
			returning=early
			if count==0:
				empty+=1
				streak+=1
				longest=maxi(longest,streak)
				var phase="regular"
				if surge.row!=null:
					phase="preview" if surge.age<0 else ("waves" if surge.busy() else "recovery")
				elif director.raids.reserves(g): phase="raid"
				idle[phase]+=1
			else: streak=0
			if count<=2: sparse+=1
			for e in g.enemies:
				if g.hero.distance_squared_to(e.p)<160*160:
					near+=1
					break
		picks_total+=picks
		print("SAMPLE ",JSON.stringify({"minute":minute+1,"seed":run_seed,"hunter":hunter,"mean":population/float(MINUTE),"peak":peak,"empty":empty*DT,"sparse":sparse*DT,"near":near*DT,"kills":g.kills-start,"hits":hits,"picks":picks,"level":g.night.level,"form_at":first_form,"form":selected}))
	for phase in idle: idle[phase]=snappedf(idle[phase]*DT,0.01)
	print("IDLE ",JSON.stringify({"hunter":hunter,"seed":run_seed,"seconds":idle,"longest":longest*DT,"returns":returns,"picks":picks_total,"form":selected}))
	g.queue_free()
	await process_frame
	quit()
