extends SceneTree

var g
var errors=0
const DAY=20261226
const DT=1.0/60

func _initialize():
	call_deferred("run")

func check(ok,desc):
	if not ok:
		printerr("FAIL ",desc)
		errors+=1

func key(k):
	var event=InputEventKey.new()
	event.keycode=k
	event.pressed=true
	root.push_input(event,true)
	event.pressed=false
	root.push_input(event,true)

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	key(KEY_D)
	check(g.mode=="daily" and g.pending_day==g.Trial.today(),"title shortcut")
	g.pending_day=DAY
	key(KEY_ENTER)
	key(KEY_C)
	key(KEY_C)
	key(KEY_ENTER)
	var sites=g.trial.sites.duplicate()
	var first_seed=g.hunt_seed
	check(g.trial_day==DAY and first_seed==g.Trial.seed_for(DAY),"daily seed")
	check(g.mode=="fight" and sites.size()==2 and g.FIELD.has_point(sites[0]),"spawn two sites")
	check(sites[0].distance_to(sites[1])>530,"cross the arena")
	var state=g.Checkpoint.snapshot(g)
	check(g.Checkpoint.valid(state),"start save")
	g.hero=sites[0]
	g.elapsed=2.9
	g.trial.tick(g,DT)
	check(g.trial.progress==0,"closed until three")
	g.elapsed=3.1
	for i in 20: g.trial.tick(g,DT)
	key(KEY_ESCAPE)
	var stored=g.trial.progress
	g._process(0.1)
	check(stored==g.trial.progress,"pause freezes capture")
	key(KEY_ESCAPE)
	g.hero=g.CENTER
	for i in 55: g.trial.tick(g,DT)
	check(g.trial.progress==stored and not g.lit,"partial capture retained")
	g.hero=sites[0]
	var foe=g.spawn(1,g.hero+Vector2.RIGHT*91)
	g.start_warning(foe,Vector2.LEFT)
	var immune=g.spawn(0,g.hero+Vector2.RIGHT*101)
	immune.immune=0.8
	g.projectile(g.hero,Vector2.UP)
	g.projectile(g.CENTER,Vector2.UP)
	g.shots.append({"mask":0,"p":g.hero})
	for i in 28: g.trial.tick(g,DT)
	check(g.lit==1 and g.trial.progress==0 and g.shots.size()==2,"charge and remove nearby enemy shot only")
	check(foe.ice>0 and foe.windup==0 and immune.ice==0 and g.combo_hits[0]==0,"freeze, interrupt, respect immunity")
	g.hero=sites[1]
	g.elapsed=16.1
	g.enemies.clear()
	g.spawn(3,g.hero+Vector2.RIGHT*100)
	key(KEY_Q)
	g.card_cd=0.1
	key(KEY_E)
	check(g.lit==1,"no instant capture on cooldown")
	g.card_cd=0
	key(KEY_E)
	check(g.lit==2 and g.enemies[0].ice>0,"light freezes before the next strike")
	g.attack(g.FOX,g.hero,Vector2.RIGHT,0,1.0,-1,false,false)
	check(g.combo_hits[g.FOX]>0,"fox shatters after utility cast")
	g.finish_wave()
	var offers=g.choices.duplicate()
	state=g.Checkpoint.snapshot(g)
	var bad=state.duplicate(true)
	bad.lit=3
	check(not g.Checkpoint.valid(bad),"reject too many lights")
	bad=state.duplicate(true)
	bad.trial_day+=1
	check(not g.Checkpoint.valid(bad),"reject date mismatch")
	g.trial_day=0
	g.lit=0
	check(g.Checkpoint.restore(g,state) and g.lit==2 and g.trial_day==DAY and g.mode=="reward","restore date and lights")
	key(KEY_0)
	key(KEY_ENTER)
	moths()
	g.wave=4
	g.start_wave()
	check(g.boss.maxhp==5400 and g.lit==2,"boss challenge scales")
	g.collection=[g.FUSE,g.FIRE]
	g.pair=[g.WOLF,g.CROW]
	g.forms=[0,0,0,0]
	g.power=2.5
	g.cast_card()
	check(g.boss.stored==100 and g.boss.hp==5300 and g.trial.spent==1,"strike feeds fuse independently of attack")
	g.trial.on_card(g)
	g.trial.on_card(g)
	check(g.trial.spent==2 and g.boss.hp==5200,"no extra strikes")
	g.damage(g.boss,99999)
	g.step(DT)
	check(g.win and g.new_record and g.Trial.valid_result(g.last_result),"first complete result")
	var record=g.daily_best
	var other=record.duplicate(true)
	other.time-=1
	check(g.Trial.beats(other,record),"faster clear")
	other.win=false
	other.lit=8
	check(not g.Trial.beats(other,record),"win before lights")
	other.pair=[0,0]
	check(not g.Trial.valid_result(other),"bad pair")
	var file=ConfigFile.new()
	file.set_value("runs","daily",record)
	file.set_value("runs","last",other)
	g.config=ConfigFile.new()
	check(g.config.parse(file.encode_to_text())==OK,"record serialize")
	g.load_records()
	check(g.last_result.is_empty() and g.daily_best==record,"load valid record only")
	key(KEY_TAB)
	key(KEY_4)
	key(KEY_TAB)
	key(KEY_ENTER)
	check(g.pair==[0,3] and g.variant_index==1 and g.lit==0 and g.trial.sites==sites,"redraft preserves day and resets growth")
	g.finish_wave()
	check(g.choices==offers,"redraft same offers")
	g.activate("skip")
	g.activate("continue")
	g.hp=0
	g.step(DT)
	key(KEY_V)
	check(g.comparing and g.prior_result==record and g.daily_best==record,"compare against saved personal best")
	key(KEY_V)
	key(KEY_R)
	check(g.pair==[0,3] and g.trial_day==DAY and g.trial.sites==sites and not g.comparing,"retry")
	g.elapsed=12
	g.hero=sites[0]
	g.cast_card()
	g.trial.tick(g,DT)
	check(g.trial.index==1 and not g.lit,"expired window")
	g.hp=0
	g.step(DT)
	key(KEY_ENTER)
	check(g.mode=="daily","daily results to details")
	key(KEY_ESCAPE)
	key(KEY_ENTER)
	g.checkpoint=state
	key(KEY_ENTER)
	check(g.mode=="replace","ask before replacing trial")
	key(KEY_ESCAPE)
	key(KEY_ENTER)
	key(KEY_Y)
	check(g.trial_day==0 and g.trial.sites.is_empty(),"normal after trial")
	var legacy=g.Checkpoint.snapshot(g)
	legacy.erase("lit")
	legacy.erase("trial_day")
	g.trial_day=DAY
	check(g.Checkpoint.restore(g,legacy) and not g.trial_day,"legacy save")
	var normal_seed=g.hunt_seed
	g.hp=0
	g.step(DT)
	key(KEY_TAB)
	key(KEY_2)
	key(KEY_ENTER)
	check(g.hunt_seed==normal_seed and not g.trial_day,"normal redraft")
	g.hp=0
	g.step(DT)
	key(KEY_V)
	check(g.comparing and g.prior_result.seed==normal_seed,"normal comparison")
	print("trial checks failed: ",errors)
	quit(1 if errors else 0)

func moths():
	g.elapsed=3.2
	g.trial.tick(g,DT)
	var moth=g.enemies.back()
	var target=g.trial.sites[0]
	check(moth.has("moth") and moth.p.distance_to(g.hero)>=165,"moth safe spawn")
	moth.p=target
	for i in 20: g.update_enemy(moth,DT,null)
	check(moth.drain>0,"channel")
	g.update_enemy(moth,DT,g.hero)
	check(moth.drain==0,"bait breaks channel")
	g.chill(moth,3)
	for i in 50: g.update_enemy(moth,DT,null)
	check(moth.drain==0,"freeze pauses")
	moth.ice=0
	for i in 54: g.update_enemy(moth,DT,null)
	check(g.trial.index==1 and g.lit==2,"steal once without losing earlier lights")
	g.elapsed=16.1
	g.trial.tick(g,DT)
	check(g.enemies.back()!=moth and not g.trial.seeking(moth,g.elapsed),"second light has its own thief")
