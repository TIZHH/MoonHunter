extends SceneTree

const STEP=1.0/60
const PLAYER_RADIUS=12.0
const FIELD=Rect2(54,87,1172,528)
const MINT=Color.AQUAMARINE
var failures=0
var swarm=preload("res://scripts/solo_swarm.gd").new()
var firearm=preload("res://scripts/solo_weapon.gd").new()
var build=preload("res://scripts/solo_build.gd").new()
var solo_rng=RandomNumberGenerator.new()
var solo_id=0
var attack_cd=0.0
var attack_fired=false
var aim=Vector2.RIGHT
var hero=FIELD.get_center()
var elapsed=0.0
var enemies=[]
var harms=[]
var impacts=0
var glade={"phase":"idle"}
var night={"director":{"next_panther":INF},"web":{"until":-INF}}

func bound(p): return p.clamp(FIELD.position,FIELD.end)
func hurt(source,_towards): harms.append(source)
func fx(_kind,_at,_color,_time,_radius): pass
func play_fx(_sound): pass
func solo_fire(_kind,_dir): pass
func solo_hit(e,amount,_critical,dir,_push,source):
	impacts+=1
	e.hp-=swarm.absorb(self,e,amount,source!="blast",e.p-dir*40)

func check(ok,label):
	if ok: return
	failures+=1
	print("FAIL ",label)

func spawn(role,p):
	var e={"p":p,"hurt":0.0,"weak":0.0,"push":Vector2.ZERO}
	swarm.setup(self,e,role)
	enemies.append(e)
	return e

func setup(role,distance):
	elapsed=120.0
	hero=FIELD.get_center()
	harms.clear()
	enemies.clear()
	return spawn(role,hero+Vector2.RIGHT*distance)

func advance(e,n):
	for i in n:
		elapsed+=STEP
		swarm.tick(self,e,STEP)

func chase():
	var e=setup("pup",80)
	check(is_equal_approx(e.hp,10.0) and e.r<PLAYER_RADIUS,"small pup")
	e.push=Vector2(42,0)
	e.hurt=0.075
	advance(e,1)
	check(e.p.x>hero.x+80 and e.hurt<0.075,"pup knockback and flash")
	e.contact_after=elapsed+1
	advance(e,58)
	check(harms.is_empty(),"contact grace")
	advance(e,12)
	check("影兽" in harms,"pup contact")

func lane():
	var e=setup("rage",162)
	e.cd=0.0
	var next=spawn("rage",hero+Vector2.LEFT*160)
	next.cd=0.0
	night.director.next_panther=elapsed+0.12
	advance(e,1)
	check(e.windup==0,"panther goes first")
	night.director.next_panther=INF
	advance(e,1)
	advance(next,1)
	check(e.windup>0 and next.windup==0,"warnings do not stack")
	var locked=e.sprint_end
	hero.y+=110
	advance(e,72)
	check(e.p.is_equal_approx(locked) and e.rest>0 and e.weak>0 and harms.is_empty(),"sidestep rewards")
	hero=e.p
	advance(e,5)
	check(harms.is_empty(),"safe to punish")
	e=setup("rage",160)
	advance(e,100)
	check(harms==["狂暴冲刺"],"one strike along locked path")
	e=setup("ward",175)
	advance(e,128)
	check(harms==["鸣甲冲撞"] and e.plates==4,"no free armor loss on strike")
	e=setup("ward",162)
	e.cd=0.0
	advance(e,1)
	hero.y-=90
	advance(e,95)
	check(harms.is_empty() and e.plates==4 and e.rest>0,"dodge doesn't replace armor check")

func break_plates():
	var e=setup("ward",160)
	e.cd=0.0
	advance(e,2)
	check(e.windup>0 and e.plates==4,"ward telegraph")
	check(is_equal_approx(swarm.absorb(self,e,10,false,null),4.2) and e.plates==4,"splash cannot strip armor")
	for i in 4:
		var value=swarm.absorb(self,e,10,true,null)
		check(e.plates==3-i and value<=10,"one plate per light contact")
		if i<3:
			swarm.absorb(self,e,10,true,null)
			check(e.plates==3-i,"same-tick repeat merged")
			advance(e,5)
	check(e.windup==0 and e.rest>0 and e.weak>0,"break interrupts attack")
	advance(e,120)
	check(e.plates==0 and e.weak==0 and swarm.absorb(self,e,10,true,null)==10,"core stays exposed")
	e=setup("ward",174)
	e.cd=0.0
	advance(e,66)
	check(e.charge>0,"ward is moving")
	swarm.absorb(self,e,31,true,null)
	check(e.plates==2,"slug breaks two")
	advance(e,5)
	swarm.absorb(self,e,31,true,null)
	check(e.plates==0 and e.charge==0 and harms.is_empty(),"heavy break interrupts charge")

func real_fire():
	# Compare the actual projectile contacts, not a weapon name or stat.
	for hunter in [1,0]:
		var e=setup("ward",48)
		solo_id=hunter
		solo_rng.seed=175
		attack_cd=0
		impacts=0
		build.reset(hunter,175)
		if hunter==0:
			for id in ["feather","feather","volley"]: build.apply(id)
		firearm.reset(self)
		for i in (9 if hunter==1 else 33):
			elapsed+=STEP
			attack_cd-=STEP
			if attack_cd<=0: attack_cd+=firearm.shoot(self,true)
			firearm.tick(self,STEP)
		if hunter==1: check(impacts==5 and e.plates==3,"whole shotgun volley counts once")
		else: check(impacts>=4 and e.plates==0,"crossbow burst strips shell")

func _initialize():
	chase()
	lane()
	break_plates()
	real_fire()
	print("solo swarm failures: ",failures)
	quit(int(failures>0))
