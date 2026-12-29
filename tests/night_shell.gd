extends "res://tests/night_creatures.gd"

func _beetle(x):
	var e=_spawn("beetle",x)
	e.hp*=4
	e.maxhp=e.hp
	return e

func _misses():
	for reason in ["early","cancel","expiry","outside","fifth"]:
		_reset()
		var bomb=_spawn("bomb",70)
		var shell=_beetle(70+species.by_id.bomb.radius+(1 if reason=="outside" else 0))
		if reason=="fifth":
			for i in 4: dummy(80+10*i)
		if reason!="early": g.update_enemy(bomb,DT,null)
		if reason=="cancel": g.interrupt_attack(bomb,g.MINT)
		if reason=="expiry":
			_resolve(bomb)
			check(g.hp==7 and g.kills==0,"hostile detonation hurts hunter only")
		else:
			check(species.crack_target(g,bomb)==null,"no false crack cue "+reason)
			g.damage(bomb,100,true,g.WOLF)
		check(shell.hp==shell.maxhp and shell.get("shell_until",0)<=g.elapsed,"intact shield "+reason)
		check(g.night.recap.event.is_empty(),"no unearned recap "+reason)

func _opening():
	var bomb=_start("bomb",70)
	var second=_spawn("bomb",75)
	var far=_beetle(70+species.by_id.bomb.radius)
	var near=_beetle(90)
	var r=species.by_id.beetle
	var amount=species.by_id.bomb.damage
	check(is_same(species.crack_target(g,bomb),near),"nearest shield regardless of spawn order")
	g.damage(near,10,true,g.CROW,g.hero)
	check(is_equal_approx(near.maxhp-near.hp,10*r.factor),"front protected before intercept")
	g.damage(bomb,100,true,g.WOLF)
	g.damage(bomb,100,true,g.WOLF)
	check(g.kills==1 and second.hp==second.maxhp and g.hp==8,"one kill, no chain or friendly damage")
	check(is_equal_approx(g.dealt[g.WOLF],bomb.maxhp+2*amount),"two shields count once for killing mask")
	check(g.night.recap.event=="shell","successful counter credited")
	var until=near.get("shell_until",0)
	check(is_equal_approx(until-g.elapsed,r.opening) and far.get("shell_until",0)==until,"both shields open to the radius boundary")
	if until<=g.elapsed: return
	g.elapsed+=0.2
	g.update_enemy(second,DT,null)
	check(second.windup>0 and species.crack_target(g,second)==null,"open shells do not request another break")
	g.damage(second,100,true,g.WOLF)
	check(near.shell_until==until and far.shell_until==until,"repeat blast cannot extend timer")
	g.elapsed=until-DT
	var before=near.hp
	g.damage(near,10,true,g.CROW,g.hero)
	check(is_equal_approx(before-near.hp,10),"full front damage through last open frame")
	before=near.hp
	g.elapsed=until+DT
	g.damage(near,10,true,g.CROW,g.hero)
	check(is_equal_approx(before-near.hp,10*r.factor),"front shield returns")
	g.damage(near,10,true,g.CROW,near.p+Vector2.RIGHT)
	check(is_equal_approx(before-near.hp,10*r.factor+10),"flank still bypasses restored shield")
	bomb=_start("bomb",70)
	var small=_spawn("beetle",90)
	g.damage(bomb,100,false,g.WOLF)
	check(g.kills==2 and g.dealt[g.WOLF]==bomb.maxhp+small.maxhp and g.night.recap.event=="shell","lethal blast credited without overkill")

func _capture(id):
	await snap("n138_"+id)
	if g.mode=="pause":
		key(KEY_ESCAPE)
		await snap("n138_"+id)

func _focus():
	var bomb=_start("bomb",78)
	var shell=_beetle(66)
	check(is_same(g.auto_target(g.hero,g.CROW),bomb),"fuse in range takes priority over a shield")
	var runner=dummy(-25)
	check(is_same(g.auto_target(g.hero,g.CROW),runner),"immediate contact still takes priority")
	runner.hp=0
	g.manual=true
	g.cursor=g.hero+Vector2.UP*100
	g.choose_aim()
	check(g.aim==Vector2.UP,"manual aim has the last word")
	g.manual=false
	g.night.add_gold(g)
	g.night.resolve(g)
	check(g.mode=="fight" and g.night.gold==1,"fuse stays live while holding a pick")
	g.damage(bomb,100,true,g.WOLF)
	g.night.resolve(g)
	check(g.mode=="fight" and shell.bound_until>g.elapsed,"time to see the shield break")
	g.elapsed=shell.bound_until+DT
	g.night.resolve(g)
	check(g.mode=="growth" and species.fuse==null,"choice opens on its own after the hit")

func _pack(full=false):
	g.elapsed=490.97
	g.night.director.resume(g)
	g.attack_cd=INF
	if full:
		_spawn("bomb",350)
		_spawn("bomb",410)
	frames(1)
	g.next_spawn=INF
	return g.enemies.filter(func(e):return e.get("shell_pair",false))

func _segment():
	_reset()
	g.elapsed=479.99
	g.night.next_save=480
	g.night.director.resume(g)
	g._process(DT)
	var saved=g.RunSave.read(g,g.save_path)
	check(saved.get("elapsed",0)>=480 and not g.save_failed,"08:00 minute checkpoint")
	if saved.is_empty(): return
	# Skip earlier packs on each pass, then let the director place the actual trio.
	var first=_pack()
	check(first.size()==2 and g.enemies.size()==3,"pair replaces two ordinary slots")
	var coords=first.map(func(e):return [e.species,e.p])
	g.night.restore(g,saved)
	check(_pack(true).is_empty() and g.enemies.size()==5,"species cap falls back to regular pack")
	g.night.restore(g,saved)
	var pair=_pack()
	check(pair.size()==2 and pair.map(func(e):return [e.species,e.p])==coords,"same placement after resume")
	if pair.size()!=2: return
	var shell=pair[0] if pair[0].species=="beetle" else pair[1]
	var bomb=pair[0] if pair[0].species=="bomb" else pair[1]
	for i in 210:
		if bomb.windup>0: break
		frames(1)
	check(bomb.windup>0 and is_same(species.crack_target(g,bomb),shell),"stationary lure brings shield into blast")
	if bomb.windup<=0: return
	frames(12)
	print("shell pair fuse at ",g.elapsed," separation ",bomb.p.distance_to(shell.p))
	await _capture("fuse")
	g.subtle=true
	await _capture("subtle")
	g.subtle=false
	g.damage(bomb,bomb.hp,true,g.WOLF)
	frames(6)
	check(shell.hp>0 and shell.get("shell_until",0)>g.elapsed and g.night.recap.event=="shell","real pair survives with broken shield")
	await _capture("break")

func _weapon_trial(lead,sub,action,upgraded=false,crowd=false):
	arena(lead,sub)
	g.hero=g.CENTER
	g.invul=0
	g.elapsed=489.40 if crowd else 490.97
	g.night.director.resume(g)
	if upgraded:
		f.stats[0]=3
		f.stats[1]=2
		g.night.level=6
		g.power=f.power()
		g.other_power=g.power
	g.attack_cd=0
	frames(96 if crowd else 1)
	var pair=g.enemies.filter(func(e): return e.get("shell_pair",false))
	if pair.size()<2:
		check(false,"real weapon pack")
		return
	var beetle=pair[0]
	var bomb=pair[1]
	var fuse_frame=-1
	if action=="tower": key(KEY_E)
	for i in 330:
		if bomb.windup>0 and fuse_frame<0:
			fuse_frame=i
			if crowd: await _capture("crowd")
		if fuse_frame>=0 and i==fuse_frame+10:
			if action in ["swap","tower"]: key(KEY_Q)
			key(KEY_E)
		frames(1)
		if g.mode!="fight" or bomb.hp<=0: break
	print("shell run ",lead,"/",sub," at ",g.elapsed," hp ",g.hp," event ",g.night.recap.event," beetle hp ",beetle.hp)
	check(fuse_frame>=0 and g.night.recap.event=="shell","counter from live attacks "+str(lead))
	if action!="tower": check(beetle.hp>0,"time for a follow-up hit "+str(lead))
	if lead==g.FOX:
		# The spinning blade pushes the beetle back. Walk into reach while
		# the shell is open instead of waiting outside the blade's arc.
		var life=beetle.hp
		frames(12,g.hero.direction_to(beetle.p))
		frames(16)
		check(beetle.hp<life and g.hp==8,"step in and cut the exposed beetle safely")
		await _capture("fox")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/night138-"+DisplayServer.get_name()+".dat"
	f=g.free_build
	species=g.night.creatures
	_misses()
	_opening()
	_focus()
	await _segment()
	await _weapon_trial(g.CROW,g.WOLF,"swap")
	await _weapon_trial(g.WOLF,g.FOX,"cast",true)
	await _weapon_trial(g.FOX,g.STAG,"cast")
	await _weapon_trial(g.STAG,g.CROW,"tower",true)
	await _weapon_trial(g.CROW,g.WOLF,"swap",true,true)
	print("night shell failures: ",errors)
	quit(int(errors>0))
