extends "res://scripts/game.gd"

# Keep the forest encounter simulation and replace the two-mask player layer.
# The old scene still owns its menus, rules, replay tests and save file.
class SoloNight extends "res://scripts/night.gd":
	var curve

	func need(at=-1) -> int:
		return int(curve.xp_first+curve.xp_growth*((level if at<0 else at)-1))

	func resolve(g):
		if g.mode!="fight" or (pending<=0 and gold<=0): return
		if director.surge.busy(): return
		if g.elapsed<g.next_pick or defer_choices(g) or director.opening.busy(g) or director.raids.busy(): return
		g.options=g.build.offer(gold>0)
		g.ui.choice.prepare(g)
		focus=0
		g.mode="improve"
		g.manual=false
		g.buttons.clear()
		g.play_fx("raise" if gold else "lantern")

class SoloGrass extends "res://scripts/grass_fire.gd":
	func can_prime(_g,_i): return false

class SoloLoot extends "res://scripts/night_loot.gd":
	var curve
	var early_stars
	func begin(g):
		early_stars=g.build.path_rules()
		super.begin(g)

	func _gold_table(count:int):
		# This is also used to validate a checkpoint before begin().
		if count==0: return curve.first_star
		if count>=curve.late_from: return curve.late_star
		return rules.gold

	func drop(g,e):
		if e.has("surge") and e.surge==g.night.director.surge.index:
			g.night.director.surge.on_kill(g,e)
		# Only the first kills in a bonus rank advance drop counters. All
		# its pursuers still count as kills, whichever side dies first.
		if e.has("rank_drops") and not e.get("night_elite",false):
			if e.rank_drops.left<=0: return
			e.rank_drops.left-=1
		# Final pairs/trios award a star on their first kill. The others
		# still drop XP and can trigger the ordinary pity roll.
		var group=e.get("star_group")
		if group!=null and group.paid:
			super.drop(g,{"p":e.p})
			return
		super.drop(g,e)
		if group!=null: group.paid=true
		if e.get("night_elite",false) and totals[GOLD]>=curve.late_from: gold_wait=0

	func _roll(waited:int,table) -> bool:
		# Leave the shared validation ceiling intact for 0.172 saves which
		# have already accumulated more misses than the new early pity cap.
		if early_stars!=null and is_same(table,rules.gold) and totals[GOLD]<early_stars.evolve_at:
			table=early_stars.gold
		return super._roll(waited,table)

	func health_limit(g): return g.max_life
	func heart_value(g): return int(g.run_rules.heal)

class SoloDirector extends "res://scripts/solo_enemies.gd":
	func health_scale(g) -> float:
		var t=clampf(g.elapsed/g.night.rules.duration,0,1)
		return super.health_scale(g)*lerpf(g.run_rules.enemy_open,g.run_rules.enemy_final,t)

class SoloStats extends "res://scripts/free_build.gd":
	var walk=1.0
	var magnet_scale=1.0
	var weapon
	func speed() -> float:
		if weapon.reload_left>0 and weapon.profile.evade:
			return walk*(1.0+weapon.rules.mods.evade.move)
		return walk
	func pickup() -> float: return magnet_scale

const SoloSave=preload("res://scripts/solo_save.gd")
const SETTINGS="user://solo-options.cfg"
static var run_rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/solo_run.json"))
var solo_id=0
var aim_mouse=false
var speed_index=1
var settings_from="title"
var stats_from="pause"
var next_pick=0.0
var max_life=100
var solo_rng=RandomNumberGenerator.new()
var firearm=preload("res://scripts/solo_weapon.gd").new()
var build=preload("res://scripts/solo_build.gd").new()
var solo_art=preload("res://scripts/solo_art.gd").new()
var weapon_sound=preload("res://scripts/solo_sound.gd").new()
var feedback=preload("res://scripts/solo_feedback.gd").new()
var ui=preload("res://scripts/solo_ui.gd").new()
var swarm=preload("res://scripts/solo_swarm.gd").new()
var captain=preload("res://scripts/solo_captain.gd").new()
var options=[]
var autosave_at=0.0

func _ready():
	night=SoloNight.new()
	night.curve=run_rules
	grass=SoloGrass.new()
	grass_fire=grass.left
	night.loot=SoloLoot.new()
	night.loot.curve=run_rules
	night.director=SoloDirector.new()
	free_build=SoloStats.new()
	free_build.weapon=firearm
	hunter=hunter.duplicate()
	hunter.walk_speed=run_rules.move
	prepare_view()
	if get_tree().current_scene==self:
		save_path="user://solo-hunt.dat"
		checkpoint=SoloSave.read(self)
		config.load(SETTINGS)
		aim_mouse=config.get_value("options","mouse",false)==true
		var speed=config.get_value("options","speed",1.0)
		if speed in run_rules.speeds: speed_index=run_rules.speeds.find(speed)
		sound_on=config.get_value("options","sound",true)==true
		shake_on=config.get_value("options","shake",true)==true
		subtle=config.get_value("options","subtle",false)==true
		solo_id=int(config.get_value("options","wolf",false)==true)
	if DisplayServer.get_name()!="headless":
		make_audio()
		weapon_sound.make(self)
		sound_hook=emit_sound

func save_config():
	if save_path!="user://solo-hunt.dat": return
	config.set_value("options","mouse",aim_mouse)
	config.set_value("options","speed",run_rules.speeds[speed_index])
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
	next_pick=0.0
	autosave_at=night.rules.interval
	feedback.reset()
	weapon_sound.reset()
	ui.choice.clear()
	ui.status.reset()
	stats_from="pause"
	solo_art.reset()
	firearm.reset(self)
	_refresh_stats()
	hp=max_life
	win=false
	save_failed=false

func _refresh_stats():
	max_life=int(run_rules.life+build.stat("max_hp"))
	hunter.hurt_invulnerability=Book.balance.hunter.hurt_invulnerability+build.stat("guard")
	free_build.walk=1.0+build.stat("move")
	free_build.magnet_scale=1.0+build.stat("pickup")

func stat_value(key,extra=0) -> String:
	# Show the actual unbuffed weapon, including installed barrel and bolt mods.
	var w=firearm.profile
	var current_bonus=build.stat(key)
	var bonus=current_bonus+extra*build.catalog[key].step
	var scale=(1.0+bonus)/(1.0+current_bonus)
	match key:
		"damage": return "%.1f"%(w.damage*scale)
		"haste": return "%d%%"%roundi(100*(1+bonus))
		"crit": return "%d%%"%roundi(100*minf(1,w.crit+bonus-current_bonus))
		"crit_bonus": return "%d%%"%roundi(100*(w.crit_bonus+bonus-current_bonus))
		"max_hp": return str(int(run_rules.life+bonus))
		"move": return str(roundi(run_rules.move*(1+bonus)))
		"cooldown": return "%.2fs"%(w.cooldown/scale)
		"speed": return str(roundi(w.speed*scale))
		"size": return "%.1f"%(w.radius*scale)
		"reach": return str(roundi(w.reach*scale))
		"pickup": return str(roundi(night.loot.rules.attract[0]*(1+bonus)))
		"knockback": return str(int(w.push+bonus))
		"guard": return "%.2fs"%(Book.balance.hunter.hurt_invulnerability+bonus)
		"armor","regen": return str(int(bonus))
	return "%d%%"%roundi(100*bonus)

func pick(i):
	if mode!="improve" or i<0 or i>=options.size(): return
	var card=options[i]
	if not build.apply(card.id): return
	var cap=max_life
	var cooldown=firearm.profile.cooldown
	_refresh_stats()
	hp+=max_life-cap
	firearm.refresh(self)
	if card_cd>0: card_cd*=firearm.profile.cooldown/cooldown
	if night.gold>0:
		night.gold-=1
		if build.tier(card)=="form": card_cd=0.0
	else: night.pending-=1
	feedback.upgrade(self,card)
	play_fx("ready")
	ui.choice.clear()
	options.clear()
	next_pick=elapsed+run_rules.pick_gap
	mode="fight"
	buttons.clear()

func manual_input():
	return aim_mouse or super.manual_input()

func auto_target(p,_mask):
	# A marked beast just outside the firing radius must not steal a shot.
	var target=firearm.target_in_range(self,p,firearm.auto_reach()+firearm.EPS)
	return target if target!=null else nearest(p)

func next_weapon():
	return firearm.profile

func attack(_mask,_p,_dir,_index,_mult,_element,_plus,controlled,_profile=null):
	return firearm.shoot(self,controlled)

func update_shots(dt):
	firearm.tick(self,dt)
	super.update_shots(dt)

func step(dt):
	solo_art.tick(self,dt)
	feedback.tick(dt)
	var before=hp
	var pulse=floori(elapsed/run_rules.regen_interval)
	super.step(dt)
	if hp>0 and hp<max_life and mode!="free_result" and floori(elapsed/run_rules.regen_interval)>pulse:
		var heal=mini(max_life-hp,int(build.stat("regen")))
		if heal>0:
			hp+=heal
			fx("note",hero,MINT,0.72,0,Vector2.ZERO,0,0,"+%d"%heal)
	if hp>before: solo_art.recover(self)

func update_enemy(e,dt,lure):
	if e.get("raid_manual",false):
		var raid=night.director.raids
		raid.act.move(self,raid,e,dt)
		return
	match e.get("open_role",""):
		"captain": captain.tick(self,e,dt)
		"pup","ward","rage": swarm.tick(self,e,dt)
		_:
			var before=e.p
			var charging=e.k==1 and e.charge>0 and night.director.opening.active
			super.update_enemy(e,dt,lure)
			if charging and e.hp>0: night.director.opening.ram(self,e,before)

func damage(e,amount,direct=true,owner=-1,origin=null):
	if e.hp<=0 or amount<=0: return
	if e.has("raid_index"):
		var raid=night.director.raids
		amount=raid.act.absorb(self,raid,e,amount,direct,origin)
	match e.get("open_role",""):
		"captain": amount=captain.absorb(self,e,amount,direct,origin)
		"ward": amount=swarm.absorb(self,e,amount,direct,origin)
		_:
			if direct and e.get("species","")=="beetle" and night.director.opening.active:
				var incoming=e.p.direction_to(hero if origin==null else origin)
				if incoming.dot(e.dir)<-cos(night.creatures.by_id.beetle.angle):
					amount*=night.director.roster.rear_bonus
	super.damage(e,amount,direct,owner,origin)
	if e.hp<=0 and e.has("star_group"): night.director.raids.break_group(self,e)

func solo_hit(foe,amount,crit,dir,push,source):
	var at=foe.p
	var bonus=0.0
	if foe.get("night_elite",false) or foe.has("panther") or foe.has("king") or foe.k==BOSS:
		bonus+=build.stat("elite")
	if foe.hp<=foe.maxhp*run_rules.execute_below: bonus+=build.stat("execute")
	amount*=1.0+bonus
	if source=="shot": push+=build.stat("knockback")
	var before=foe.hp
	damage(foe,amount,source not in ["blast","breach"],current(),at-dir*40)
	var dealt_now=before-foe.hp
	if dealt_now<=0: return
	if push>0 and foe.hp>0 and foe.k!=BOSS and not foe.has("king") and not foe.has("panther"):
		if foe.get("night_elite",false): push*=run_rules.elite_push
		if push>foe.push.length(): foe.push=dir*push
	solo_art.impact(self,at,crit,dir)
	feedback.hit(self,foe,dealt_now,crit,source)
	weapon_sound.impact(self,crit,source,foe.hp<=0)

func solo_blast(at,radius):
	solo_art.blast(self,at,radius)
	weapon_sound.blast(self)

func solo_fire(kind,dir):
	solo_art.shoot(self,kind,dir)
	weapon_sound.fire(self,kind,dir)
	if solo_id==1 and kind in ["shot","skill"]: feedback.kick(self,kind,dir)

func hurt(source,towards=Vector2.ZERO):
	if invul>0: return
	if build.rank("dodge")>0 and solo_rng.randf()<build.stat("dodge"):
		invul=hunter.hurt_invulnerability
		fx("note",hero,MINT,0.64,0,Vector2.ZERO,0,0,"闪避")
		play_fx("swap")
		return
	var base=run_rules.hurt
	if night.director.opening.active: base=run_rules.opening_hits.get(source,base)
	var loss=maxi(1,int(base-build.stat("armor")))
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
	if build.rank("armor")>0:
		solo_art.armor(self)
		play_fx("parry")
	else: play_fx("hurt")

func save_boundary():
	if save_path.is_empty(): return
	if mode=="free_result":
		SoloSave.clear_file(self)
		return
	save_failed=not SoloSave.write(self)
	if not save_failed: autosave_at=(floori(elapsed/night.rules.interval)+1)*night.rules.interval

func _process(dt):
	if mode!="pause": clock_time+=dt
	if mode=="improve": ui.choice.advance(dt)
	if mode=="fight":
		walking=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
		var move_keys=Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
		if not move_keys.is_zero_approx(): walking=move_keys
		cursor=get_local_mouse_position()
		manual=manual_input()
		# Scale combat only. Keep all collision and reload steps at 60 Hz.
		var budget=minf(dt,0.1)*run_rules.speeds[speed_index]
		var stop=minf(maxf(impact_time,0),budget)
		impact_time-=stop
		accumulator+=budget-stop
		while accumulator>=1.0/60 and mode=="fight" and impact_time<=0:
			step(1.0/60)
			accumulator-=1.0/60
		if mode=="free_result":
			save_boundary()
			buttons.clear()
		elif mode=="fight" and elapsed>=autosave_at:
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
		"speed": speed_index=clampi(v,0,run_rules.speeds.size()-1)
		"settings":
			settings_from=mode
			mode="solo_settings"
		"back": mode=settings_from
		"stats":
			stats_from=mode
			mode="solo_stats"
			manual=false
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
			mode=stats_from if mode=="solo_stats" else "pause"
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
	if action in ["hero","aim","speed","sound","shake","subtle","new","restore"]: save_config()
	buttons.clear()
	queue_redraw()

func _input(event):
	if event is InputEventMouse:
		hover=event.position
		cursor=hover
		if mode=="improve" and event is InputEventMouseMotion:
			for b in buttons:
				if b[1]=="pick" and b[0].has_point(hover): night.focus=b[2]
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT and not event.pressed: menu_press=false
		if not event.pressed: return
		if mode=="fight" and event.button_index==MOUSE_BUTTON_RIGHT: _trigger()
		if event.button_index!=MOUSE_BUTTON_LEFT: return
		for b in buttons:
			if b[0].has_point(hover):
				menu_press=true
				if mode=="fight" and b[1]=="stats": ui.status.select_strip(self)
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
			if key==KEY_TAB: _action("settings")
			if key==KEY_N: _action("start")
			if confirm: _action("start" if checkpoint.is_empty() else "restore")
			if key==KEY_C: _action("restore")
		"replace":
			if key==KEY_ESCAPE: _action("home")
			if confirm: _action("new")
		"fight":
			if key==KEY_E: _trigger()
			if key==KEY_I: _action("stats")
			if key==KEY_ESCAPE: _action("pause")
		"pause":
			if key==KEY_TAB: _action("settings")
			if key==KEY_I: _action("stats")
			if key==KEY_ESCAPE or confirm: _action("play")
		"solo_settings":
			if key==KEY_TAB: _action("aim",int(not aim_mouse))
			if key in [KEY_LEFT,KEY_A]: _action("speed",speed_index-1)
			if key in [KEY_RIGHT,KEY_D]: _action("speed",speed_index+1)
			if key==KEY_ESCAPE or confirm: _action("back")
		"solo_stats":
			if key in [KEY_ESCAPE,KEY_I] or confirm: _action("pause")
			elif key in [KEY_LEFT,KEY_A]: ui.status.navigate(-1,0,hover)
			elif key in [KEY_RIGHT,KEY_D]: ui.status.navigate(1,0,hover)
			elif key in [KEY_UP,KEY_W]: ui.status.navigate(0,-1,hover)
			elif key in [KEY_DOWN,KEY_S]: ui.status.navigate(0,1,hover)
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
