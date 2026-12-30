extends SceneTree

# Exact weapon tests without scene load, input devices or profile writes.
const DT=1.0/60
const FLAME=Color.ORANGE
var gun=preload("res://scripts/solo_weapon.gd").new()
var solo_rng=RandomNumberGenerator.new()
var solo_id=0
var hero=Vector2.ZERO
var aim=Vector2.RIGHT
var attack_cd=0.0
var card_cd=0.0
var attack_fired=false
var enemies=[]
var events=[]
var hits=[]
var errors=0

class TestBuild:
	var stats={}
	var ranks={}
	func stat(key): return stats.get(key,0.0)
	func rank(key): return ranks.get(key,0)

var build=TestBuild.new()

func check(ok,msg):
	if ok: return
	errors+=1
	print("FAIL ",msg)

func solo_hit(e,amount,critical,dir,push,source):
	e.hp-=amount
	hits.append([e.p,amount,critical,dir,push,source])

func solo_fire(kind,_dir): events.append(kind)
func fx(_kind,_p,_color,_time,_radius): pass
func play_fx(_id): pass

func nearest(p,limit,skip=[]):
	var best=null
	for e in enemies:
		if e.hp<=0 or e in skip: continue
		var d=p.distance_to(e.p)
		if d<limit:
			best=e
			limit=d
	return best

func target(x,y=0):
	var e={"p":Vector2(x,y),"hp":1000.0,"r":13}
	enemies.append(e)
	return e

func setup(id,ranks={}):
	solo_id=id
	solo_rng.seed=132
	build.ranks=ranks.duplicate()
	build.stats={"crit":-0.05}
	attack_cd=DT
	card_cd=0.0
	aim=Vector2.RIGHT
	enemies.clear()
	events.clear()
	hits.clear()
	gun.reset(self)

func cadence(frames):
	var rounds=[]
	for i in frames:
		attack_cd-=DT
		if attack_cd<=0:
			var extra=attack_cd if attack_cd>-DT else 0.0
			attack_cd=gun.shoot(self,true)
			if attack_fired:
				rounds.append(i)
				attack_cd=maxf(0,attack_cd+extra)
		gun.tick(self,DT)
	return rounds

func timing():
	setup(0)
	check(cadence(91)==[0,30,60,90],"crossbow half-second interval")
	setup(0)
	attack_cd=0
	check(gun.cast(self) and card_cd==10 and not gun.cast(self),"rapid cooldown")
	check(cadence(121)==[0,15,30,45,60,75,90,105,120],"two seconds of double fire")
	check(gun.rapid_left==0,"rapid expires")
	setup(1)
	check(cadence(97)==[0,21,96],"double barrel 0.35 then 1.25 seconds")
	check(events==["shot","shot","reload","loaded","shot"],"one ejection and one refill")
	setup(1)
	target(261)
	gun.shoot(self,false)
	check(not attack_fired and gun.ammo==2,"auto skips out of range")
	gun.shoot(self,true)
	check(attack_fired and gun.ammo==1,"mouse can fire into empty space")
	setup(1)
	target(205)
	gun.shoot(self,false)
	check(not attack_fired and gun.ammo==2,"auto keeps shells until close")
	gun.shoot(self,true)
	gun.tick(self,0.4)
	check(attack_fired and hits.size()==1,"manual keeps full range")

func shotgun():
	setup(1)
	target(26)
	attack_cd=gun.shoot(self,false)
	gun.tick(self,0.03)
	check(hits.size()==5 and enemies.front().hp==972.5,"five distinct close pellets")
	attack_cd=gun.shoot(self,false)
	gun.tick(self,0.24)
	var fraction=gun.reload_left/gun.reload_time
	build.ranks={"clip":1,"quick_reload":1,"slug":1,"shock":1}
	gun.refresh(self)
	check(gun.ammo==0 and gun.capacity==3 and gun.reload_time==1.0,"clip cannot bypass reload")
	check(is_equal_approx(gun.reload_left,fraction),"reload fraction preserved")
	var wait=gun.reload_left
	hits.clear()
	check(gun.cast(self) and gun.bullets.size()==10 and gun.reload_left==wait and gun.ammo==0,"shock cone independent of slug, ammo and reload")
	gun.tick(self,0.05)
	check(hits.size()==10 and hits.all(func(h): return h[1]==6 and h[4]==90 and h[5]=="skill"),"shock damage and knockback")
	gun.tick(self,1)
	check(gun.ammo==3 and gun.reload_left==0,"upgraded magazine fills")
	setup(1,{"pellets":1,"choke":1,"slug":1,"double":1,"last":1,"blast":1})
	var victim=target(75)
	target(75,50)
	attack_cd=gun.shoot(self,false)
	var slug=5.5*7*0.88*0.8
	check(gun.bullets.size()==2 and gun.ammo==0 and gun.reach(self)==338,"two concentrated shells")
	gun.tick(self,0.25)
	check(is_equal_approx(victim.hp,1000-2.7*slug-6) and enemies.back().hp==994,"last applies once and one blast per trigger")
	setup(1,{"sawed":1})
	victim=target(26)
	gun.shoot(self,false)
	gun.tick(self,0.1)
	check(victim.hp==958.75,"close shotgun bonus")

func arrows():
	setup(0,{"pierce":1,"bounce":1,"split":1})
	target(170)
	target(45)
	target(170,75)
	gun.shoot(self,false)
	gun.tick(self,0.5)
	check(hits.map(func(h): return h[0])==[Vector2(45,0),Vector2(170,0),Vector2(170,75)],"swept entry order, then one bounce")
	check(gun.bullets.size()==2 and gun.bullets.all(func(b): return b.fragment and b.damage==4.5),"split only at first impact")
	gun.tick(self,1)
	check(gun.bullets.is_empty() and enemies[1].hp==990,"no repeat hit on split origin")
	setup(0,{"heavy":1,"repeater":1,"twin":1,"rush":1})
	check(cadence(92)==[0,39,78] and events.count("shot")==4,"extra volley does not consume the next trigger")
	check(gun.bullets.size()==4 and gun.bullets.front().damage==18,"twin heavy bolts")
	setup(0)
	build.stats={"crit":0.95,"crit_bonus":0.25,"damage":0.2}
	gun.refresh(self)
	target(155)
	gun.shoot(self,false)
	build.stats.clear()
	gun.refresh(self)
	gun.tick(self,0.4)
	check(hits.size()==1 and hits[0][1]==21 and hits[0][2],"projectile retains launch stats")
	check(gun._pool.all(func(b): return b.seen.is_empty() and b.blast==null),"recycled shots release references")

func _initialize():
	timing()
	shotgun()
	arrows()
	print("solo weapon failures: ",errors)
	quit(int(errors>0))
