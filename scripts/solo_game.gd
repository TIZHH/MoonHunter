extends "res://scripts/game.gd"

# Keep the forest encounter simulation and replace the two-mask player layer.
# The old scene still owns its menus, rules, replay tests and save file.
class SoloNight extends "res://scripts/night.gd":
	func resolve(g):
		if g.mode!="fight" or (pending<=0 and gold<=0) or defer_choices(g): return
		g.options=g.build.offer(gold>0)
		focus=0
		g.mode="improve"
		g.manual=false
		g.buttons.clear()
		g.play_fx("raise" if gold else "lantern")

class SoloGrass extends "res://scripts/grass_fire.gd":
	func can_prime(_g,_i): return false

class SoloLoot extends "res://scripts/night_loot.gd":
	func health_limit(g): return g.max_life
	func heart_value(g): return int(g.run_rules.heal)

class SoloDirector extends "res://scripts/night_director.gd":
	func health_scale(g) -> float:
		var t=clampf(g.elapsed/g.night.rules.duration,0,1)
		return super.health_scale(g)*lerpf(g.run_rules.enemy_open,g.run_rules.enemy_final,t)

class SoloStats extends "res://scripts/free_build.gd":
	var walk=1.0
	var magnet_scale=1.0
	func speed() -> float: return walk
	func pickup() -> float: return magnet_scale

const SoloSave=preload("res://scripts/solo_save.gd")
const SETTINGS="user://solo-options.cfg"
static var run_rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/solo_run.json"))
var solo_id=0
var aim_mouse=false
var max_life=100
var solo_rng=RandomNumberGenerator.new()
var firearm=preload("res://scripts/solo_weapon.gd").new()
var build=preload("res://scripts/solo_build.gd").new()
var solo_art=preload("res://scripts/solo_art.gd").new()
var ui=preload("res://scripts/solo_ui.gd").new()
var options=[]
var crit_sound_at=0.0
var autosave_at=0.0

func _ready():
	night=SoloNight.new()
	grass=SoloGrass.new()
	grass_fire=grass.left
	night.loot=SoloLoot.new()
	night.director=SoloDirector.new()
	free_build=SoloStats.new()
	hunter=hunter.duplicate()
	hunter.walk_speed=run_rules.move
	prepare_view()
	if get_tree().current_scene==self:
		save_path="user://solo-hunt.dat"
		checkpoint=SoloSave.read(self)
		config.load(SETTINGS)
		aim_mouse=config.get_value("options","mouse",false)==true
		sound_on=config.get_value("options","sound",true)==true
		shake_on=config.get_value("options","shake",true)==true
		subtle=config.get_value("options","subtle",false)==true
		solo_id=int(config.get_value("options","wolf",false)==true)
	if DisplayServer.get_name()!="headless":
		make_audio()
		sound_hook=emit_sound

func save_config():
	if save_path!="user://solo-hunt.dat": return
	config.set_value("options","mouse",aim_mouse)
	config.set_value("options","sound",sound_on)
	config.set_value("options","shake",shake_on)
	config.set_value("options","subtle",subtle)
	config.set_value("options","wolf",solo_id==1)
	config.save(SETTINGS)

func begin_run(id:int,run_seed:int=-1):
	solo_id=id
	new_hunt(true)
	if run_seed>=0: hunt_seed=run_seed
	solo_rng.seed=hunt_seed
	build.reset(id,hunt_seed)
	# The shared simulator uses two slots for damage attribution. Both refer
	# to the same weapon family. Neither has a deck, partner or mask powers.
	var owner=CROW if id==0 else WOLF
	pair=[owner,owner]
	starting_pair=pair.duplicate()
	glade_selected=true
	ferry_enabled=false
	wisp_enabled=false
	free_build.edit=0
	free_build.apply(self)
	start_wave()
	bond.enabled=false
	manual=false
	aim=Vector2.RIGHT
	look=aim
	options.clear()
	buttons.clear()
	crit_sound_at=0
	autosave_at=night.rules.interval
	solo_art.reset()
	firearm.reset(self)
	_refresh_stats()
	hp=max_life
	win=false
	save_failed=false

func _refresh_stats():
	max_life=int(run_rules.life+build.stat("max_hp"))
	free_build.walk=1.0+build.stat("move")
	free_build.magnet_scale=1.0+build.stat("pickup")

func pick(i):
	if mode!="improve" or i<0 or i>=options.size(): return
	if not build.apply(options[i].id): return
	var cap=max_life
	var cooldown=firearm.profile.cooldown
	_refresh_stats()
	hp+=max_life-cap
	firearm.refresh(self)
	if card_cd>0: card_cd*=firearm.profile.cooldown/cooldown
	if night.gold>0: night.gold-=1
	else: night.pending-=1
	play_fx("ready")
	options.clear()
	mode="fight"
	night.resolve(self)
	buttons.clear()

func manual_input():
	return aim_mouse or super.manual_input()

func auto_target(p,_mask):
	return nearest(p)

func next_weapon():
	return firearm.profile

func attack(_mask,_p,_dir,_index,_mult,_element,_plus,controlled,_profile=null):
	return firearm.shoot(self,controlled)

func update_shots(dt):
	firearm.tick(self,dt)
	super.update_shots(dt)

func step(dt):
	solo_art.tick(self,dt)
	super.step(dt)

func solo_hit(foe,amount,crit,dir,push,source):
	var at=foe.p
	damage(foe,amount,source!="blast",current(),at-dir*40)
	if push>0 and foe.hp>0 and foe.k!=BOSS and not foe.has("king") and not foe.has("panther"):
		if foe.get("night_elite",false): push*=run_rules.elite_push
		if push>foe.push.length(): foe.push=dir*push
	solo_art.impact(self,at,crit,dir)
	if crit and elapsed>=crit_sound_at:
		crit_sound_at=elapsed+0.08
		play_fx("critical")

func solo_fire(kind,dir):
	solo_art.shoot(self,kind,dir)
	match kind:
		"shot":
			play_fx("arrow" if solo_id==0 else "gun")
			if solo_id==1: shaken=maxf(shaken,0.046)
		"skill":
			play_fx("boom")
			shaken=maxf(shaken,0.13)
		"loaded": play_fx("click")
		"rapid": play_fx("raise")

func hurt(source,towards=Vector2.ZERO):
	if invul>0: return
	var loss=maxi(1,int(run_rules.hurt-build.stat("armor")))
	hit_dir=towards.normalized()
	hit_left=0.72
	hp=maxi(0,hp-loss)
	last_hit=source
	impact_time=0.055
	invul=hunter.hurt_invulnerability
	flash=0.22
	shaken=0.18
	fx("note",hero,RED,0.54,0,Vector2.ZERO,0,0,"-%d"%loss)
	burst(hero,RED,14)
	play_fx("hurt")

func save_boundary():
	if save_path.is_empty(): return
	if mode=="free_result":
		SoloSave.clear_file(self)
		return
	save_failed=not SoloSave.write(self)
	if not save_failed: autosave_at=(floori(elapsed/night.rules.interval)+1)*night.rules.interval

func _process(dt):
	if mode!="pause": clock_time+=dt
	if mode=="fight":
		walking=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
		var move_keys=Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
		if not move_keys.is_zero_approx(): walking=move_keys
		cursor=get_local_mouse_position()
		manual=manual_input()
		if impact_time>0: impact_time-=dt
		else: accumulator+=minf(dt,0.1)
		while accumulator>=1.0/60 and mode=="fight" and impact_time<=0:
			step(1.0/60)
			accumulator-=1.0/60
		if mode=="free_result":
			save_boundary()
			buttons.clear()
		elif mode=="fight" and elapsed>=autosave_at and not night.pending and not night.gold:
			save_boundary()
			if save_failed: autosave_at=elapsed+night.rules.interval
	queue_redraw()

func _trigger():
	if mode!="fight": return
	manual=manual_input()
	choose_aim()
	firearm.cast(self)

func _action(action,v=0):
	match action:
		"hero": solo_id=v
		"aim": aim_mouse=bool(v)
		"start":
			if not checkpoint.is_empty(): mode="replace"
			else: _action("new")
		"new":
			begin_run(solo_id)
			save_boundary()
		"restore":
			if not checkpoint.is_empty(): SoloSave.resume(self,checkpoint)
		"pick": pick(v)
		"pause":
			mode="pause"
			manual=false
		"play": mode="fight"
		"home": mode="title"
		"leave":
			save_boundary()
			if not save_failed: mode="title"
		"again":
			begin_run(solo_id,hunt_seed)
			save_boundary()
		"sound": sound_on=not sound_on
		"shake": shake_on=not shake_on
		"subtle": subtle=not subtle
		"fullscreen": activate("fullscreen")
	if action in ["hero","aim","sound","shake","subtle","new","restore"]: save_config()
	buttons.clear()
	queue_redraw()

func _input(event):
	if event is InputEventMouse:
		hover=event.position
		cursor=hover
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT and not event.pressed: menu_press=false
		if not event.pressed: return
		if mode=="fight" and event.button_index==MOUSE_BUTTON_RIGHT: _trigger()
		if event.button_index!=MOUSE_BUTTON_LEFT: return
		for b in buttons:
			if b[0].has_point(hover):
				menu_press=true
				_action(b[1],b[2])
				return
		return
	if not (event is InputEventKey and event.pressed and not event.echo): return
	var key=event.keycode
	if key==KEY_F11: _action("fullscreen")
	if key==KEY_M: _action("sound")
	var confirm=key in [KEY_ENTER,KEY_KP_ENTER]
	match mode:
		"title":
			if key in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D]: _action("hero",1-solo_id)
			if key in [KEY_1,KEY_2]: _action("hero",key-KEY_1)
			if key==KEY_TAB: _action("aim",int(not aim_mouse))
			if confirm: _action("start")
			if key==KEY_C: _action("restore")
		"replace":
			if key==KEY_ESCAPE: _action("home")
			if confirm: _action("new")
		"fight":
			if key==KEY_E: _trigger()
			if key==KEY_ESCAPE: _action("pause")
		"pause":
			if key==KEY_TAB: _action("aim",int(not aim_mouse))
			if key==KEY_ESCAPE or confirm: _action("play")
		"improve":
			if key in [KEY_LEFT,KEY_A]: night.focus=posmod(night.focus-1,3)
			if key in [KEY_RIGHT,KEY_D]: night.focus=(night.focus+1)%3
			if key>=KEY_1 and key<=KEY_3: _action("pick",key-KEY_1)
			if confirm: _action("pick",night.focus)
		"free_result":
			if key==KEY_ESCAPE: _action("home")
			if confirm: _action("again")

func _draw():
	buttons.clear()
	ui.draw(self)
