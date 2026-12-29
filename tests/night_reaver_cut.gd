extends "res://tests/night_reaver.gd"

# Advance only shots after release. The thrower stays still so the two
# passes cross exactly the same runners, even at the edge of the cut.
func _cut_lane():
	var r=species.by_id.reaver
	var e=_start("reaver",300)
	key(KEY_Q)
	g.power=1.25
	_resolve(e)
	var b=species.reaver.blade
	var elite=dummy(-50)
	elite.night_elite=true
	var far=dummy(220)
	var right=dummy(120)
	var left=dummy(-15)
	var moving=dummy(60)
	g.hero.y+=100
	_to_stage(b,"wait")
	check(left.hp==200 and right.hp==200 and moving.hp==200,"no cuts on the way out")
	var preview=species.reaver.targets(g,b)
	check(preview.size()==2 and is_same(preview[0],left) and is_same(preview[1],moving),"preview in travel order, skipping elite")
	moving.p.y+=r.radius+1
	right.p.y+=r.radius-1
	_finish_blade()
	var damage=r.cut_damage*g.power
	check(b.cuts==2 and left.hp==200-damage and right.hp==left.hp,"resample moving targets, one hit each")
	check(moving.hp==200 and far.hp==200 and elite.hp==200,"miss, cap and elite exclusion")
	check(is_equal_approx(left.get("bound_until",0.0),g.elapsed+r.cut_stagger),"short stagger on cut")
	check(g.current()==g.WOLF and g.dealt[g.CROW]==2*damage and g.dealt[g.WOLF]==0,"credit the mask at aim")
	check(g.night.recap.event=="reaver_cut" and g.hp==8,"successful counter")

# Cover a whole return in one frame. Runners behind a blocking contact
# must stay untouched, even if they were spawned before the nearer one.
func _cut_order():
	for block in ["hunter","bait","none"]:
		var b=_blade()
		var far=dummy(215)
		var near=dummy(-30)
		var other=dummy(-30 if block=="none" else 120)
		g.hero.y+=100
		_to_stage(b,"back")
		var bait=null
		if block=="hunter": g.hero=g.CENTER+Vector2.RIGHT*55
		if block=="bait":
			bait=g.zone("bait",g.CENTER+Vector2.RIGHT*55,2.0)
			bait.caught=0
		g.update_shots(1.0)
		var hit=200-species.by_id.reaver.cut_damage*g.power
		check(near.hp==hit and far.hp==200 and other.hp==(hit if block=="none" else 200),"ordered return "+block)
		check(g.hp==(7 if block=="hunter" else 8) and (bait==null or bait.caught==1),"block resolved "+block)

func _cut_stop():
	for reason in ["spent","parry","kill","bait","hunter"]:
		var b=_blade()
		var runner=dummy(145)
		if reason!="spent": g.hero.y+=100
		_to_stage(b,"wait")
		match reason:
			"spent": check(species.reaver.targets(g,b).is_empty(),"no spent preview")
			"parry": g.deflect(b.p,1.0)
			"kill": g.damage(b.reaver,b.reaver.hp+1)
			"bait": g.zone("bait",g.CENTER,2.0).caught=0
			"hunter": g.hero=g.CENTER
		_finish_blade()
		check(b.cuts==0 and runner.hp==200 and g.night.recap.event!="reaver_cut","cancel before first cut "+reason)

func _still_dangerous():
	var b=_blade()
	dummy(-40)
	dummy(25)
	g.hero.y+=100
	_to_stage(b,"wait")
	g.hero=g.CENTER+Vector2.RIGHT*160
	_finish_blade()
	check(b.cuts==2 and b.spent and g.hp==7,"two cuts do not protect the hunter")

func _cuts():
	_cut_lane()
	_cut_order()
	_cut_stop()
	_still_dangerous()

func _capture(id):
	await snap("n151_"+id)
	if g.mode=="pause":
		key(KEY_ESCAPE)
		await snap("n151_"+id)

# Identical wave, no aiming or skills. A short step towards the thrower's
# flank draws the chase through the return lane. The other exit stays safe.
func _route(steps,expected,low=false):
	arena(g.CROW,g.WOLF)
	g.elapsed=548.93
	g.night.director.resume(g)
	g.invul=0
	g.attack_cd=0
	g.subtle=low
	var tag="low" if low else "full"
	frames(130)
	if expected==2: await _capture(tag+"_aim")
	frames(absi(steps),Vector2.DOWN*signi(steps))
	for i in 160:
		if species.reaver.active() and species.reaver.blade.stage=="wait": break
		frames(1)
	var b=species.reaver.blade
	check(b!=null and b.stage=="wait" and not b.spent,"live outbound dodge")
	if b==null: return
	check(b.flank==b.reaver.reaver_flank and b.home.y>b.tip.y,"return on the marked flank")
	var marked=false
	var time=-1.0
	for i in 120:
		if not species.reaver.active(): break
		if not marked and species.reaver.targets(g,b).size()==2:
			marked=true
			if expected==2: await _capture(tag+"_mark")
		if time<0 and b.cuts==2:
			time=g.elapsed
			check(species.reaver.targets(g,b).is_empty() and species.defer_choices(g),"cap hides marks, show strike before rewards")
			frames(3)
			await _capture(tag+"_hit")
		frames(1)
	check(g.mode=="fight" and g.hp==8 and not species.reaver.active(),"safe exit")
	check(b.cuts==expected and (expected!=2 or marked),"lane changes with movement "+str(steps))
	check((g.night.recap.event=="reaver_cut")==(expected>0),"recap requires a cut")
	if expected==2 and not low: await _capture("end")
	print("step ",steps," cut ",b.cuts," at ",snapped(time,0.01)," hp ",g.hp," kills ",g.kills)

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.free_build
	species=g.night.creatures
	_cuts()
	await _route(-28,0)
	await _route(18,2)
	await _route(24,2,true)
	print("night reaver cut failures: ",errors)
	quit(int(errors>0))
