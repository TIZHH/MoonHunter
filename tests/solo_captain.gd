extends SceneTree

const Captain=preload("res://scripts/solo_captain.gd")
const DT=1.0/60
const GOLD=Color.GOLD
const PALE=Color.SILVER
const PLAYER_RADIUS=12
const FIELD=Rect2(54,87,1172,528)
var captain=Captain.new()
var enemies=[]
var hero=Vector2(600,300)
var encounter_rng=RandomNumberGenerator.new()
var elapsed=260.0
var impact_time=0.0
var subtle=false
var injuries=[]
var kills=0
var failures=0

func check(ok,label):
	if ok: return
	print("FAIL ",label)
	failures+=1

func bound(p):
	return p.clamp(FIELD.position,FIELD.end)

func spawn(kind,p):
	var e={"k":kind,"p":p,"hp":20.0,"push":Vector2.ZERO,"hurt":0.0,"phase":encounter_rng.randf()}
	enemies.append(e)
	return e

func damage(e,amount,_direct):
	e.hp-=amount
	if e.hp<=0: kills+=1

func hurt(source,_dir): injuries.append(source)
func fx(_kind,_p,_color,_duration,_radius): pass
func burst(_p,_color,_count): pass
func play_fx(_id): pass

func advance(e,frames):
	for i in frames:
		elapsed+=DT
		captain.tick(self,e,DT)

func until(e,phase):
	for i in 180:
		if e.cap_state==phase: return
		advance(e,1)
	check(false,"enter "+phase)

func reload_phase(e):
	var data=bytes_to_var(var_to_bytes(captain.snapshot(self,e)))
	check(captain.valid(self,data),"valid checkpoint "+e.cap_state)
	var before=encounter_rng.state
	enemies.clear()
	var restored=captain.restore(self,data)
	check(restored!=null and restored.windup==e.windup,"resume hammer "+e.cap_state)
	check(restored!=null and captain.snapshot(self,restored)==data,"checkpoint round trip")
	check(encounter_rng.state==before,"restore preserves spawn RNG")
	return restored if restored!=null else e

func _initialize():
	var e=spawn(3,hero+Vector2.RIGHT*470)
	captain.setup(self,e)
	check(e.night_elite and e.open_role=="captain" and e.maxhp==700,"elite with one stat line")
	check(captain.absorb(self,e,100,true,hero)==45,"frontal shield")
	check(captain.absorb(self,e,100,true,e.p+Vector2.RIGHT*30)==145,"back or returning arrow")
	check(captain.absorb(self,e,100,true,e.p+Vector2.UP*30)==100,"flank")
	check(captain.absorb(self,e,100,false,hero)==100,"blast bypasses shield")
	advance(e,19)
	e=reload_phase(e)
	until(e,"warn")
	var locked=e.cap_target
	var when=elapsed
	hero+=Vector2.DOWN*130
	advance(e,17)
	e=reload_phase(e)
	until(e,"leap")
	advance(e,7)
	e=reload_phase(e)
	check(e.cap_target==locked and e.windup>0,"move after lock")
	var runner=spawn(0,locked)
	runner.hp=JSON.parse_string(FileAccess.get_file_as_string("res://data/solo_enemies.json")).opening_hp.runner[1]
	var brute=spawn(0,locked+Vector2.LEFT*80)
	brute.hp=48
	var out=spawn(0,locked+Vector2.RIGHT*130)
	var bat=spawn(0,locked)
	bat.species="bat"
	until(e,"open")
	check(elapsed-when>=e.cap_warning and elapsed-when<e.cap_warning+2*DT,"full warning time")
	check(injuries.is_empty() and e.p==locked,"sidestep avoids the hammer")
	check(runner.hp<=0 and kills==1 and brute.hp>0 and brute.push.length()>0,"kill and push pursuers")
	check(out.hp==20 and bat.hp==20,"only nearby ordinary runners")
	check(captain.absorb(self,e,100,true,hero)==165,"exposed after impact")
	hero=e.p
	advance(e,4)
	e=reload_phase(e)
	advance(e,60)
	check(injuries.is_empty() and kills==1,"no repeated impacts or contact in opening")
	e.hp=e.maxhp*0.45
	hero=Vector2(900,300)
	until(e,"march")
	check(e.speed==Captain.rules.pursuit.speed,"pursuit after half health")
	until(e,"warn")
	check(e.windup==e.cap_warning,"pursuit preserves warning")
	until(e,"open")
	check(injuries==["首领重锤"],"missed dodge costs one hammer hit")
	var d=captain.snapshot(self,e)
	for pair in [["p",Vector2.INF],["cap_target",Vector2.ZERO],["dir",Vector2.ZERO],
			["cap_left",-1],["cap_state","unknown"],["cap_span",INF],["hp",0],["hp",9000]]:
		var bad=d.duplicate()
		bad[pair[0]]=pair[1]
		check(not captain.valid(self,bad) and captain.restore(self,bad)==null,"reject invalid "+pair[0])
	elapsed=Captain.rules.leave_at
	captain.tick(self,e,DT)
	check(e.hp<=0 and kills==1 and captain.snapshot(self,e).is_empty(),"timeout without rewards")
	check(captain.restore(self,d)==null,"retired captain stays gone")
	print("solo captain failures: ",failures)
	quit(int(failures>0))
