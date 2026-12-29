extends "res://tests/night_weapons.gd"

# Step only the pounce clock so ordinary follow-up attacks cannot hide a
# missed E or a second hit on a runner behind the stop.
func _lock(site="center"):
	arena(g.FOX,g.STAG)
	g.hero=g.CENTER
	g.invul=0
	var cat=g.glade
	if site=="grass": g.hero.y=cat.patches[1].y
	if site=="wire": check(g.grass_wire.charge(g,0),"charge the wire")
	cat._spawn(g,-1)
	cat.advance(g,cat.left)
	cat.advance(g,cat.left)
	check(cat.phase=="lock" and not cat.fox_armed and cat.fox_at==-INF,"clean lock "+site)
	return cat

func _finish(cat):
	if cat.phase=="lock": cat.advance(g,cat.left)
	if cat.phase=="rush": cat.advance(g,cat.left)

func _stop():
	for fine in [false,true]:
		var cat=_lock()
		var front=dummy(-230)
		cat.advance(g,cat.left-0.08)
		check(cat.fox_ready(g),"late lock shows E")
		key(KEY_E)
		check(g.card_cd>0 and cat.fox_armed and not cat.fox_ready(g),"commit once before the leap")
		var stop=cat.fox_point
		var rear=dummy(0)
		rear.p=stop+cat.dir*6
		var marks=cat.lane.preview(g,cat)
		check(marks.size()==1 and is_same(marks[0],front),"preview clipped to blade")
		if fine:
			key(KEY_Q)
			g.hero.y+=90
			for i in 60:
				if cat.phase=="rest": break
				cat.advance(g,DT)
		else:
			_finish(cat)
		check(cat.phase=="rest" and cat.p.is_equal_approx(stop) and cat.foe.p.is_equal_approx(stop),"stop at original blade even after Q")
		check(cat.fox_at==g.elapsed and not cat.fox_armed and not cat.hit and g.hp==8,"one clean interception")
		check(cat.lane.count==1 and front.push!=Vector2.ZERO and rear.push==Vector2.ZERO,"no push past the blade")
		check(cat.foe.hp==cat.foe.maxhp and front.hp==front.maxhp and g.invul<=0,"no extra damage or invulnerability")
		check(g.night.recap.event=="fox_parry" and cat.traps==0,"credit the fox without consuming a trap")

func _timing():
	var cat=_lock()
	check(cat.fox_waiting(g) and not cat.fox_ready(g),"first red frame is too early")
	key(KEY_E)
	_finish(cat)
	check(g.hp==7 and cat.hit and cat.fox_at==-INF,"early E still needs a sidestep")
	for gap in [72,15]:
		cat=_lock()
		cat.advance(g,cat.left)
		cat.advance(g,(cat.origin.distance_to(g.hero)-gap)/cat.attack_rules.rush_speed)
		check(cat.phase=="rush" and cat.fox_ready(g)==(gap>cat.width),"incoming or already hit "+str(gap))
		key(KEY_E)
		_finish(cat)
		if gap>cat.width:
			check(g.hp==8 and cat.fox_at==g.elapsed and cat.phase=="rest","close-range E catches the rush")
		else:
			check(g.hp==7 and cat.hit and cat.fox_at==-INF,"late E never reverses a hit")
	cat=_lock()
	cat.advance(g,cat.left)
	g.hero.y+=160
	check(not cat.fox_ready(g),"no cue off the line")
	key(KEY_E)
	_finish(cat)
	check(g.hp==8 and cat.fox_at==-INF,"sidestepping still works")
	cat=_lock()
	cat.advance(g,cat.left)
	key(KEY_E)
	g.hero=cat.fox_point-cat.dir*95
	cat.advance(g,cat.left*0.75)
	check(cat.hit and not cat.fox_armed and g.hp==7,"leaving the guard to meet the pounce is unsafe")
	_finish(cat)
	check(cat.fox_at==-INF and g.night.recap.event!="fox_parry","no reward for stepping in front")

func _excluded():
	for mode in ["echo","swing","reserve","throw","cooldown","king"]:
		var cat=_lock()
		cat.advance(g,cat.left)
		match mode:
			"echo": g.entry(g.FOX,g.hero,Vector2.LEFT,g.hero,1.0,-1)
			"swing": g.attack(g.FOX,g.hero,Vector2.LEFT,0,1.0,-1,false,true)
			"reserve":
				key(KEY_Q)
				g.entry(g.FOX,g.hero,Vector2.LEFT,g.hero,1.0,-1)
			"throw":
				f.mains[g.hand]=g.THROW
				f.equip(g)
				g.manual=true
				g.cursor=g.hero+Vector2.LEFT*160
				g.request_card()
				g.manual=false
			"cooldown":
				g.card_cd=2.0
				key(KEY_E)
			"king":
				cat.foe.king=true
				key(KEY_E)
		check(not cat.fox_armed,"no guard from "+mode)
		_finish(cat)
		check(g.hp==7 and cat.hit and cat.fox_at==-INF,"normal hit after "+mode)

func _terrain():
	for site in ["grass","wire"]:
		var cat=_lock(site)
		var end=cat.end
		cat.advance(g,cat.left)
		check(cat.aligned and cat.wire_trip==(site=="wire") and not cat.fox_ready(g),"terrain owns the stop "+site)
		key(KEY_E)
		_finish(cat)
		check(cat.phase=="stun" and cat.traps==1 and cat.p.is_equal_approx(end),"trap resolves at locked point "+site)
		check(g.hp==8 and cat.fox_at==-INF and not cat.fox_armed,"no duplicate interception "+site)

func _cancel():
	var cat=_lock()
	cat.advance(g,cat.left)
	key(KEY_E)
	check(cat.fox_armed,"armed before lethal hit")
	g.damage(cat.foe,cat.foe.hp/cat.rules.veil+1)
	check(cat.foe==null and not cat.fox_armed and cat.fox_at==-INF,"death clears the pending counter")
	cat=_lock()
	_finish(cat)
	check(cat.hit and g.hp==7,"next pounce inherits no guard")

func _photo(id):
	await snap("n158_"+id)
	if g.mode=="pause":
		key(KEY_ESCAPE)
		await snap("n158_"+id)

# Use actual menu controls, pack, targeting, XP and first red line.
# Delay is measured from the first gold frame. Negative means early.
func _live(delay,reduced=false):
	g.new_hunt(true)
	g.hunt_seed=12802
	for j in 4: key(KEY_TAB)
	key(KEY_ENTER)
	g.subtle=reduced
	var cat=g.glade
	var lock_frame=-1
	var gold=-1
	var last=-1
	var stop=-1
	var upgrade=-1
	var committed=false
	var blade_hp=0.0
	var foe=null
	var captured=false
	var suffix="_low" if reduced else ""
	check(g.current()==g.FOX and g.pair[1]==g.WOLF and g.deck.is_empty(),"menu reaches an unmodified fox")
	for i in 475:
		if cat.phase=="lock" and lock_frame<0:
			lock_frame=i
			foe=cat.foe
			if delay==12: await _photo("wait")
		if cat.fox_ready(g):
			if gold<0:
				gold=i
				if delay in [12,26]: await _photo("gold"+suffix)
			last=i
		if (delay<0 and lock_frame>0 and i==lock_frame+2) or (gold>=0 and i==gold+delay):
			key(KEY_E)
			committed=cat.fox_armed
		if committed and not captured and cat.phase=="rush" and cat.fox_armed:
			captured=true
			await _photo("guard"+suffix)
		frames(1)
		if stop<0 and cat.fox_at>=0:
			stop=i
			blade_hp=foe.hp
			check(g.hp==8 and not cat.hit and cat.phase=="rest","counter with all hearts")
		if stop>=0 and i==stop+5: await _photo("hit"+suffix)
		if g.mode=="night_stat":
			check(cat.phase not in ["rush","lock"] and g.elapsed-cat.fox_at>=cat.rules.fox.trail-DT,"upgrade waits for impact")
			upgrade=i
			key(KEY_1)
		if g.mode!="fight": break
	check(lock_frame>0 and upgrade>lock_frame,"normal first pounce and level choice")
	if delay in [12,26]:
		check(gold>lock_frame and committed and stop>=0 and upgrade>stop,"gold to E to counter to XP")
		check(g.hp==8 and foe.hp<blade_hp and g.night.recap.event=="fox_parry","follow-up melee without a second input")
		check(cat.lane.count==2 and cat.traps==0,"earlier runners still pushed aside")
	else:
		check(cat.hit and g.hp<8 and g.last_hit==cat.attack_rules.source and stop<0,"mistimed E does not save the player")
	print("delay ",delay," lock ",lock_frame," gold ",gold," last ",last," stop ",stop," pick ",upgrade," hp ",g.hp," moved ",cat.lane.count)
	g.subtle=false

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.free_build
	_stop()
	_timing()
	_excluded()
	_terrain()
	_cancel()
	await _live(-1)
	await _live(12)
	await _live(26,true)
	await _live(37)
	print("night fox parry failures: ",errors)
	quit(int(errors>0))
