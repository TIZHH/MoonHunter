extends "res://tests/night_weapons.gd"

var strand
var middle:Vector2
var normal:Vector2

func _lane(offset=75):
	arena(g.STAG,g.CROW)
	strand=g.grass_wire
	check(strand.counters==0 and strand.charge_at==-INF,"a new hunt clears the last collision")
	check(strand.charge(g,0),"connect both patches")
	middle=(strand.a+strand.b)*0.5
	normal=strand.a.direction_to(strand.b).orthogonal()
	g.hero=middle+normal*offset
	g.invul=0

func _runner(distance=180):
	var e=g.spawn(1,middle-normal*distance)
	e.maxhp=200.0
	e.hp=e.maxhp
	g.start_warning(e,normal)
	return e

func _crossing():
	for fine in [false,true]:
		_lane()
		var e=_runner()
		var side=dummy(0)
		side.p=middle.lerp(strand.b,0.55)
		var expected=middle-normal*(strand.rules.width+e.r)
		var point=strand.charge_preview(g,e)
		check(point!=null and point.distance_to(expected)<0.01,"preview stops at the near edge")
		key(KEY_Q)
		g.update_enemy(e,e.windup,null)
		check(e.charge>0 and strand.charge_preview(g,e)!=null,"still threatened after switching masks")
		for i in 48:
			if e.charge<=0: break
			g.update_enemy(e,DT if fine else 0.6,null)
		check(e.charge==0 and e.p.distance_to(expected)<0.01 and g.hp==8,"wire reached before hunter")
		check(strand.charge_at==g.elapsed and strand.charge_point==e.p,"spark at the actual contact")
		check(strand.counters==1 and strand.left==0 and strand.rest>0 and strand.hits==1,"single discharge")
		check(e.hp==e.maxhp-strand.rules.damage and side.hp==side.maxhp-strand.rules.shock,"direct and line damage")
		check(g.dealt[g.STAG]==strand.rules.damage+strand.rules.shock and g.dealt[g.CROW]==0,"credit the stag after Q")
		check(g.night.recap.event=="wire_charge" and e.get("bound_until",0)>g.elapsed,"stop and record")
		g.update_enemy(e,DT,null)
		check(e.p==strand.charge_point and not strand.charge(g,1),"held in recovery")

func _order():
	_lane(-90)
	var e=_runner()
	g.update_enemy(e,e.windup,null)
	check(strand.charge_preview(g,e)==null,"no safe cue in front of the wire")
	g.update_enemy(e,0.6,null)
	check(g.hp==7 and g.last_hit=="冲锋" and strand.counters==1,"swept hunter hit before discharge")
	_lane()
	# Visit the more distant enemy first. Both cross within the same
	# step; only the nearer one should spend the strand.
	var first=_runner(212)
	var second=_runner()
	g.update_enemy(first,first.windup,null)
	g.update_enemy(second,second.windup,null)
	check(strand.charge_preview(g,first)==null and strand.charge_preview(g,second)!=null,"only the earliest contact is marked")
	g.update_enemy(first,0.32,null)
	g.update_enemy(second,0.32,null)
	check(strand.counters==1 and second.charge==0 and first.charge>0,"later arrival passes the spent wire")

func _protected():
	for mode in ["expired","spider","panther","elite"]:
		_lane()
		var e=_runner()
		match mode:
			"expired":
				strand.left=e.windup+0.05
				check(strand.charge_preview(g,e)==null,"wire expires before arrival")
				strand.tick(g,strand.left)
			"spider":
				var spider=dummy(80)
				spider.lock=middle
				g.night.snare.begin(g,spider)
				check(g.night.snare.holds_wire(g),"spider owns the strand")
			"panther":
				g.hero=middle
				var cat=g.glade
				cat._spawn(g,-1)
				cat.advance(g,cat.left)
				cat.advance(g,cat.left)
				check(cat.wire_trip and cat.phase=="lock","panther owns the strand")
			"elite": e.night_elite=true
		g.update_enemy(e,e.windup,null)
		check(strand.charge_preview(g,e)==null,"no promise "+mode)
		g.update_enemy(e,0.32,null)
		check(e.charge>0 and e.hp==e.maxhp and strand.counters==0,"no interception "+mode)
		if mode!="expired": check(strand.left>0,"wire preserved "+mode)

func _photo(id):
	await snap("n159_"+id)
	if g.mode=="pause":
		key(KEY_ESCAPE)
		await snap("n159_"+id)

# Keep the real third pack. Dodge the first panther before stringing
# the wire, then keep moving away from the runners during the warning.
func _live(branch):
	g.new_hunt(true)
	g.hunt_seed=12802
	key(KEY_TAB)
	key(KEY_Q)
	key(KEY_ENTER)
	g.subtle=branch==1
	var suffix="_low" if g.subtle else ""
	check(g.current()==g.STAG and g.CROW in g.pair,"menu selects the stag")
	var net=g.grass_wire
	var first=null
	var point=null
	var stopped=-1
	var choice=-1
	for i in 602:
		if i==3: key(KEY_E)
		g.manual=i>=410 and i<458
		if g.manual: g.cursor=g.glade.patches[0]
		var move=Vector2.ZERO
		if i>=351 and i<368: move=Vector2.UP
		if i>=513 and i<547:
			move=Vector2.UP if branch!=2 else Vector2(1,-1).normalized()
		if branch==1 and i==525: key(KEY_Q)
		frames(1,move)
		if g.mode=="night_stat":
			choice=i
			key(KEY_1)
		if g.mode!="fight": break
		if first==null and net.left>0:
			for e in g.enemies:
				if e.k!=1 or e.windup<=0: continue
				point=net.charge_preview(g,e)
				if point==null: continue
				first=e
				if branch!=2: await _photo("warning"+suffix)
				break
		if i==561 and branch!=2: await _photo("rush"+suffix)
		if stopped<0 and net.charge_at>=0: stopped=i
		if stopped>0 and i==stopped+5 and branch!=2: await _photo("burst"+suffix)
	check(first!=null and stopped>0 and net.counters==1,"first actual charger reaches one wire")
	if first!=null:
		check(point.distance_to(net.charge_point)<0.1 and first.charge==0,"forecast matches real stop")
		check(first.hp>0 and is_equal_approx(first.maxhp-first.hp,net.rules.damage),"survives with a melee opening")
	if branch==2:
		check(choice>=stopped+floori(net.rules.charge_flash/DT),"pick waits for discharge")
	else:
		check(g.hp==8 and net.hits==1 and g.night.recap.event=="wire_charge","unhurt and one bystander shocked")
		check(g.current()==(g.CROW if branch==1 else g.STAG),"live wire survives Q")
	print("route ",branch," stopped ",stopped," health ",g.hp," contacts ",net.hits," pick ",choice)
	g.subtle=false

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.free_build
	_crossing()
	_order()
	_protected()
	for branch in 3: await _live(branch)
	print("night wire charge failures: ",errors)
	quit(int(errors>0))
