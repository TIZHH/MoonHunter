extends SceneTree

const DT=1.0/60
const FILE="res://.build/free-build-boundary.dat"
var g
var errors=0
var saved
var before

func _initialize():
	call_deferred("run")

func check(ok,note):
	if ok: return
	errors+=1
	printerr("FAIL ",note)

func key(code,shift=false):
	var ev=InputEventKey.new()
	ev.keycode=code
	ev.shift_pressed=shift
	ev.pressed=true
	g._input(ev)

func records():
	return [g.checkpoint,g.last_result,g.prior_result,g.ledger.save(),g.daily_best,
		g.best,g.best_win,g.config.encode_to_text()].duplicate(true)

func isolated(note):
	check(records()==before,"unchanged records "+note)
	check(not g.save_failed and FileAccess.get_file_as_bytes(FILE)==saved,"unchanged checkpoint "+note)

func fixture():
	g.save_path=FILE
	g.trial_day=20261226
	g.begin_hunt()
	g.daily_best=g.Trial.summary(g)
	g.trial_day=0
	g.hunt_seed=730
	g.pair=[g.STAG,g.WOLF]
	g.variant_index=g.Book.BARE
	g.begin_hunt(true)
	g.hp=5
	g.save_boundary()
	check(not g.save_failed and g.Checkpoint.read_state(FILE)==g.checkpoint,"valid hunt checkpoint")
	saved=FileAccess.get_file_as_bytes(FILE)
	g.last_result=g.Trial.summary(g)
	g.last_result.win=true
	g.last_result.wave=4
	g.ledger.collect(g.last_result)
	g.activate("title")
	before=records()

func menu(stage):
	var f=g.free_build
	check(g.mode=="free_menu" and f.active and f.stage==stage,"menu before act "+str(stage+1))
	check(f.budget()==3*(stage+1),"three points per act")

func defaults():
	menu(0)
	var f=g.free_build
	check(f.stats==[0,0,0,0] and f.remaining()==3,"fresh points")
	check(f.mains==[g.WIND,g.THROW] and f.links==[g.ECHO,g.FIRE],"fresh skills")

func start(stage):
	var lead=g.free_build.edit
	key(KEY_ENTER)
	check(g.mode=="fight" and g.free_build.active and g.wave==stage and g.elapsed==0,"start act "+str(stage+1))
	check(g.hand==lead and g.free_build.casts==0 and g.card_cd<=0,"fresh lead and casts")
	check(g.glade.active==(stage==0) and g.reed.active==(stage==1) and g.star.active==(stage==2),"free route")

func movement_and_tempo():
	var first=g.hero
	var mask=g.current()
	g.walking=Vector2.RIGHT
	g.manual=true
	g.cursor=first+Vector2.RIGHT*150
	g.step(DT)
	g.manual=false
	g.walking=Vector2.ZERO
	var f=g.free_build
	check(absf(first.distance_to(g.hero)-g.hunter.walk_speed*DT*f.speed())<0.001,"actual walking speed")
	check(is_equal_approx(g.attack_cd,g.weapon(mask).interval/f.haste()),"actual attack interval without wave haste")

func leave_fight():
	key(KEY_ESCAPE)
	check(g.mode=="pause","pause free fight")
	key(KEY_T)
	check(g.mode=="title" and not g.free_build.active,"leave free fight")
	isolated("after pause exit")

func allocations():
	var f=g.free_build
	for i in 4:
		var code=KEY_1+i
		key(code,true)
		check(f.stats[i]==0 and f.remaining()==3,"no refund below zero")
		key(code)
		check(f.stats[i]==1 and f.remaining()==2,"assign point "+str(i))
		var values=[f.power(),f.haste(),f.speed(),f.cooldown()]
		check(values[i]<1.0 if i==3 else values[i]>1.0,"stat multiplier "+str(i))
		key(code,true)
		check(f.remaining()==3 and f.stats[i]==0,"refund point "+str(i))
	for code in [KEY_1,KEY_2,KEY_3,KEY_4]: key(code)
	check(f.stats==[1,1,1,0] and f.remaining()==0,"cannot spend beyond budget")
	var pair=g.pair.duplicate()
	key(KEY_TAB)
	check(g.pair!=pair and f.stats==[1,1,1,0],"cycle masks without resetting points")
	# Check both directions without assuming which direction wraps the list.
	key(KEY_D)
	check(f.mains[0]!=g.WIND,"next main")
	key(KEY_A)
	key(KEY_W)
	check(f.links[0]!=g.ECHO,"previous link")
	key(KEY_S)
	check(f.mains[0]==g.WIND and f.links[0]==g.ECHO,"cycle back to lead build")
	key(KEY_Q)
	for i in 4:
		if f.mains[1]==g.BAIT: break
		key(KEY_D)
	check(f.mains==[g.WIND,g.BAIT] and f.links==[g.ECHO,g.FIRE],"reserve can be configured separately")
	key(KEY_Q)

func ready_again():
	g.invul=99
	g.attack_cd=99
	for i in range(ceili(g.card_cd/DT)+2):
		if g.card_cd<=0: break
		g.step(DT)
	check(g.card_cd<=0,"skill recharged")

func fixed_casts():
	var f=g.free_build
	check(g.deck.size()==1 and g.other_deck.size()==1,"one fixed main per mask")
	for count in [1,2]:
		key(KEY_E)
		check(f.casts==count and g.next_card()==g.WIND and g.card_cd>0,"same wind main "+str(count))
		check(not g.delayed.is_empty(),"echo scheduled on each wind cast")
		ready_again()
		check(g.delayed.is_empty() and f.casts==count,"echo resolves without casting recursively")
	key(KEY_Q)
	check(g.hand==1 and g.next_card()==g.BAIT and f.casts==2,"swap without casting")
	key(KEY_E)
	check(g.live_decoy()!=null and g.next_card()==g.BAIT and f.casts==3,"reserve decoy")
	check(g.elements_tool.fire_time>0 and g.elements_tool.fire_owner==g.current(),"reserve fire trail")

func end_act():
	# Exercise the real frame boundary, including the normal save hook,
	# without simulating 90 seconds of unrelated enemy movement.
	g.invul=99
	g.attack_cd=99
	g.impact_time=0
	g.accumulator=0
	g.elapsed=30.0-DT*1.5
	g._process(DT)
	check(g.mode=="fight","still fighting on penultimate frame")
	g.impact_time=0
	g._process(DT)
	isolated("at act boundary")

func full_run():
	key(KEY_P)
	defaults()
	allocations()
	start(0)
	movement_and_tempo()
	var power=g.power
	var cooldown=g.cooldown()
	fixed_casts()
	g.gems=30
	end_act()
	menu(1)
	var f=g.free_build
	var pair=g.pair.duplicate()
	key(KEY_TAB)
	check(g.pair==pair,"later menus lock the pair")
	check(f.remaining()==3 and f.stats==[1,1,1,0],"carry allocations, grant three points")
	check(f.mains==[g.WIND,g.BAIT] and f.links==[g.ECHO,g.FIRE],"keep both loadouts")
	start(1)
	movement_and_tempo()
	check(is_equal_approx(g.power,power) and is_equal_approx(g.cooldown(),cooldown),"no wave or gem growth")
	end_act()
	menu(2)
	check(f.remaining()==6,"unspent points carried over")
	for i in 6: key(KEY_1)
	check(f.stats[0]==5 and f.remaining()==2,"per-stat cap")
	key(KEY_1,true)
	key(KEY_4)
	check(f.stats==[4,1,1,1] and f.remaining()==2,"reassign previous points")
	if f.edit!=1: key(KEY_Q)
	for i in 3:
		if f.links[1]==g.SHADE: break
		key(KEY_S)
	start(2)
	check(g.power>power and g.cooldown()<cooldown,"reallocated attack and cooldown applied")
	check(g.hand==1 and g.next_card()==g.BAIT,"switch lead at camp")
	key(KEY_E)
	check(g.live_decoy()!=null and g.zones.any(func(z):return z.k=="shade" and z.mask==g.pair[0]),"new reserve link applied")
	end_act()
	check(g.mode=="free_result","third act ends free run")
	key(KEY_R)
	defaults()
	start(0)
	g.hp=0
	g._process(DT)
	check(g.mode=="free_result","defeat also gives a local result")
	key(KEY_ESCAPE)
	check(g.mode=="title" and not g.free_build.active,"leave result")
	isolated("after victory, retry and defeat")

func regular_modes():
	g.activate("restore")
	check(g.mode=="fight" and not g.free_build.active and g.hunt_seed==730 and g.hp==5,"original hunt resumes")
	check(g.pair==[g.STAG,g.WOLF] and g.deck.is_empty() and g.next_card()==-1,"original masks and bare skills")
	check(is_equal_approx(g.power,1.0),"no free stat bonuses")
	key(KEY_ESCAPE)
	key(KEY_T)
	key(KEY_D)
	g.pending_day=20261226
	key(KEY_ENTER)
	key(KEY_ENTER)
	if g.mode=="replace": key(KEY_Y)
	check(g.mode=="fight" and g.trial_day==20261226 and not g.free_build.active,"ordinary trial after free run")
	check(g.deck.size()==2 and not g.glade.active,"trial loadout and route")
	var first=g.next_card()
	key(KEY_E)
	check(g.next_card()!=first and g.slot==1,"ordinary cards still cycle")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.guide=false
	fixture()
	key(KEY_P)
	if g.mode!="free_menu":
		printerr("FAIL title P did not open free menu")
		quit(1)
		return
	defaults()
	start(0)
	leave_fight()
	full_run()
	regular_modes()
	print("free build failures: ",errors)
	quit(1 if errors else 0)
