extends SceneTree
const DT=1.0/60
const FILE="res://.build/queen-test.dat"
var g
var errors=0

func _initialize():
	call_deferred("run")

func check(ok,msg):
	if not ok:
		printerr("FAIL ",msg)
		errors+=1

func key(k):
	var event=InputEventKey.new()
	event.keycode=k
	event.pressed=true
	g._input(event)

func setup():
	g.queen=true
	g.wave=4
	g.start_wave()
	g.attack_cd=999
	g.next_spawn=999
	g.boss.cd=999
	g.loom.weave(g)
	g.loom.wait=0
	g.loom.lock(g,g.hero,false)

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=FILE
	g.Checkpoint.write_state(FILE,{})
	g.activate("go")
	for i in 4:
		g.finish_wave()
		key(KEY_0)
		if i==1:
			key(KEY_1)
			key(KEY_ENTER)
		if i<3:
			key(KEY_G)
			check(not g.queen,"no earlier fork")
			key(KEY_ENTER)
	var old=g.Checkpoint.read_state(FILE)
	old.erase("queen")
	check(g.Checkpoint.restore(g,old) and not g.queen,"legacy keeper")
	key(KEY_G)
	var saved=g.Checkpoint.read_state(FILE)
	check(saved.queen and g.wave_name()=="织夜女王","selection saved")
	key(KEY_G)
	check(g.wave_name()=="守钟者","toggle")
	check(g.Checkpoint.restore(g,saved) and g.queen,"restore choice")
	key(KEY_ENTER)
	var start=g.Checkpoint.read_state(FILE)
	for i in 124: g.step(DT)
	check(g.loom.current()!=null and not g.loom.line.is_empty(),"real weave")
	var layout=g.loom.line.duplicate()
	check(g.Checkpoint.restore(g,start) and g.loom.knots.is_empty(),"reset temporary knots")
	for i in 124: g.step(DT)
	check(g.loom.line==layout,"repeatable boss restore")
	g.activate("pause")
	var frozen=g.loom.left
	g._process(0.1)
	check(g.loom.left==frozen,"pause stops net")
	g.activate("resume")
	g.damage(g.boss,99999)
	g.step(DT)
	check(g.win and g.last_result.queen,"queen logged")
	key(KEY_R)
	check(g.queen and g.boss==null and g.loom.knots.is_empty(),"retry retains destination only")
	g.begin_hunt()
	check(not g.queen,"new hunt default keeper")
	g.trial_day=20261226
	g.mode="deck"
	g.wave=4
	key(KEY_G)
	check(not g.queen,"daily locked")
	g.trial_day=0
	setup()
	var web=g.loom
	var k=web.current()
	var anchor=k.p
	var gap=web.line[1].lerp(web.line[2],0.5)
	check(not web.danger(g,gap) and web.danger(g,web.line[0].lerp(web.line[1],0.5)),"gap and dangerous segment")
	g.hero=anchor
	g.pull(g.hero+Vector2.RIGHT*86,g.hero)
	g.update_enemy(k,DT,null)
	check(k.p==anchor and g.hp==8,"no anchor contact or displacement")
	g.hero=anchor+Vector2.RIGHT*120
	g.pair=[g.FOX,g.CROW]
	var distraction=g.spawn(0,g.hero+Vector2.RIGHT*91)
	check(g.choose_aim()==k and g.aim.x<0,"fox prioritizes live anchor in reach")
	g.manual=true
	g.cursor=g.hero+Vector2.RIGHT*40
	g.choose_aim()
	check(g.aim.x>0,"manual aim wins")
	g.manual=false
	g.choose_aim()
	g.attack(g.FOX,g.hero,g.aim,0,1.0,-1,false,false)
	check(k.hp<k.maxhp,"fox reaches")
	distraction.p=g.hero+Vector2.RIGHT*22
	check(g.choose_aim()==distraction,"prevent immediate contact")
	var hp=g.boss.hp
	g.damage(k,999)
	check(web.line.is_empty() and web.broken==1 and g.boss.hp==hp-86 and g.kills==0 and g.drops.is_empty(),"break counters, cancels and no farm")
	g.damage(k,999)
	check(web.broken==1,"no double trigger")
	setup()
	web=g.loom
	k=web.current()
	g.boss_enraged=true
	var old_line=web.line.duplicate()
	web.tick(g,DT,g.CENTER+Vector2.RIGHT*130)
	check(web.line==old_line and web.order==[0,1,2] and web.duration==1.55,"no phase retarget")
	g.hero=web.line[0].lerp(web.line[1],0.35)
	g.invul=0.15
	web.left=DT
	web.tick(g,DT,null)
	check(web.taut>0 and g.hp==8,"dash crosses")
	g.invul=0
	web.tick(g,DT,null)
	check(g.hp==7 and g.last_hit=="收网" and web.line.is_empty() and k.hp<=0,"one hit and expires")
	for i in 2: g.damage(web.current(),999)
	web.tick(g,3,null)
	check(web.order==[2,0,1],"phase two order")
	var bait=g.CENTER+Vector2(30,60)
	web.tick(g,1,bait)
	check(web.locked_lure and web.duration<1.55,"decoy locks quicker net")
	g.hero=web.line[1].lerp(web.line[2],0.5)
	for i in 163: web.tick(g,DT,null)
	check(g.hp==7 and web.index==1,"safe gap whole duration")
	for i in 80:
		var target=g.CENTER+Vector2(586,260)*Vector2.from_angle(i*TAU/80.0)
		if i<4: target=[g.FIELD.position,g.FIELD.end,g.CENTER,web.current().p][i]
		web.lock(g,target,false)
		for p in web.line:
			check(p.is_finite() and p.distance_to(g.bound(p))<0.01,"bounded anchors")
		check(is_equal_approx(web.line[1].distance_to(web.line[2]),156),"gap width")
	var remaining=web.current()
	g.arm_fuse(remaining,g.CROW,false)
	var adjacent=g.spawn(3,remaining.p+Vector2.RIGHT*50)
	g.damage(remaining,200,true,g.CROW)
	check(adjacent.hp<adjacent.maxhp and remaining.mark==0,"broken knots detonate fuse")
	print("queen failures: ",errors)
	quit(1 if errors else 0)
