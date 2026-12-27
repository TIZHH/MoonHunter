extends SceneTree

var g
var errors=0
const DT=1.0/60
const FILE="res://.build/route-test.dat"

func check(ok,desc):
	if not ok:
		printerr("FAIL ",desc)
		errors+=1

func key(k,shift=false,ctrl=false):
	var event=InputEventKey.new()
	event.keycode=k
	event.pressed=true
	event.shift_pressed=shift
	event.ctrl_pressed=ctrl
	g._input(event)

func _initialize():
	call_deferred("run")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=FILE
	g.Checkpoint.write_state(FILE,{})
	g.activate("pick")
	g.activate("variant")
	g.activate("go")
	for i in 2:
		g.finish_wave()
		g.activate("take",0,true)
		if not i: g.activate("continue")
	key(KEY_1)
	key(KEY_ENTER)
	key(KEY_4,true)
	var camp=g.Checkpoint.read_state(FILE)
	check(camp.mode=="deck" and camp.wave==2 and camp.deck.size()==3,"camp before route")
	key(KEY_F)
	key(KEY_RIGHT)
	key(KEY_4)
	check(g.mode=="fork" and g.route_focus==2 and g.copy_focus==3,"select reserve and hunter")
	key(KEY_ESCAPE)
	check(g.mode=="deck" and g.hp==8 and g.Checkpoint.read_state(FILE)==camp,"cancel no charge")
	key(KEY_ENTER)
	var ordinary=g.enemies.duplicate(true)
	var stream=g.encounter_rng.state
	check(g.hunt.route==0 and g.hp==8 and not g.hunt.active(),"ordinary unaffected")
	g.finish_wave()
	var offers=g.choices.duplicate()
	g.Checkpoint.restore(g,camp)
	key(KEY_F)
	key(KEY_ENTER)
	var paid=g.Checkpoint.read_state(FILE)
	check(g.hp==7 and g.hunt.active() and paid.hunt==[1,0,-1] and paid.hp==7,"pay once")
	check(g.encounter_rng.state==stream and g.enemies.size()==ordinary.size()+4,"independent stream")
	var priest=g.hunt.foe
	check(g.hunt.links.size()==3,"shield cap")
	var target=g.hunt.links[0]
	var start=target.hp
	var credit=g.dealt[g.current()]
	g.damage(target,10)
	check(is_equal_approx(target.hp,start-3) and g.hunt.ward==173,"70 percent intercepted")
	check(is_equal_approx(g.dealt[g.current()]-credit,3),"credit actual damage")
	target.p=priest.p+Vector2.LEFT*400
	g.damage(target,5)
	check(is_equal_approx(target.hp,start-8) and g.hunt.ward==173,"out of range falls off")
	g.chill(priest,3)
	check(g.hunt.links.is_empty() and not target.has("warded"),"freeze breaks guard")
	g.hunt.tick(g,2.7)
	check(g.hunt.links.size()>0,"reconnect")
	priest.ice=0
	g.start_warning(priest,Vector2.RIGHT)
	check(priest.rays.size()==5,"fan volley")
	g.pull(priest.p,priest.p)
	check(priest.windup==0 and g.hunt.links.is_empty(),"wind interrupts volley and shield")
	g.hunt.tick(g,2.7)
	g.damage(g.hunt.links[0],1000)
	check(g.hunt.ward==0 and g.hunt.links.is_empty(),"shield exhausts")
	g.damage(priest,9999)
	check(not g.hunt.active() and g.hp==8 and g.collection.size()==4,"kill refunds hp, no instant duplicate")
	g.Checkpoint.restore(g,paid)
	check(g.hp==7 and g.hunt.ward==180 and g.hunt.active(),"paid wave restores without double charge")
	g.damage(g.hunt.foe,9999)
	g.elapsed=29.999
	g._process(0.02)
	check(g.choices==offers and g.mode=="reward","normal draft intact")
	var reward=g.Checkpoint.read_state(FILE)
	check(reward.hunt==[1,0,4] and reward.collection.size()==5,"reward saved")
	check(g.Checkpoint.restore(g,reward) and g.hunt.copy_id==4 and g.collection[4]==g.collection[0] and g.awake==0,"copy is ordinary")
	g.hunt.claim(g)
	check(g.collection.size()==5,"no double payout")
	key(KEY_1,false,true)
	key(KEY_ENTER)
	g.elapsed=29.999
	g._process(0.02)
	key(KEY_2,false,true)
	key(KEY_3,true)
	check(g.reserve_cards().size()==5 and g.collection.size()==7,"seven cards")
	var seven=g.Checkpoint.read_state(FILE)
	check(g.Checkpoint.restore(g,seven) and g.deck.size()==2 and g.wave==4,"full archive restore")
	key(KEY_KP_7)
	check(g.deck.has(6),"equip with seventh key")
	key(KEY_ENTER)
	g.damage(g.boss,9999)
	g.step(DT)
	check(g.last_result.route==1 and g.last_result.bonus and g.Trial.valid_result(g.last_result),"result includes route")
	key(KEY_R)
	check(g.hunt.route==0 and g.hunt.copy_id<0 and g.collection.size()==2,"retry clears medal")
	for bad in [[0,0,4],[1,-1,4],[2,0,7],[1,3,2],[3,0,4],[1,0,1],["x",1,2]]:
		var broken=seven.duplicate(true)
		broken.hunt=bad
		check(not g.Checkpoint.valid(broken),"reject bad route "+str(bad))
	var old=camp.duplicate(true)
	old.erase("hunt")
	check(g.Checkpoint.restore(g,old) and g.hunt.route==0,"old save")
	key(KEY_F)
	key(KEY_TAB)
	key(KEY_ENTER)
	var trap=g.hunt.foe
	trap.cd=0
	var lure=g.CENTER+Vector2(114,128)
	g.update_enemy(trap,DT,lure)
	var ends=g.hunt.ends.duplicate()
	var closest=Geometry2D.get_closest_point_to_segment(lure,ends[0],ends[1])
	check(trap.lured and trap.windup==g.Hunt.CAST and closest.distance_to(lure)<1,"decoy stays on clipped segment")
	for i in 80: g.update_enemy(trap,DT,null)
	check(g.hunt.snare>0 and g.hunt.ends==ends,"warning locks endpoints")
	g.hero=lure
	g.invul=0.15
	g.hunt.tick(g,DT)
	check(g.hp==7 and g.hunt.snare>0,"invulnerability crosses thorns")
	g.invul=0
	g.hunt.tick(g,DT)
	g.invul=0
	g.hunt.tick(g,DT)
	check(g.hp==6 and g.last_hit=="荆棘封路" and g.hunt.snare==0,"damages once")
	g.hunt.snare=2
	g.chill(trap,3)
	check(g.hunt.snare==0,"frozen removes trap")
	var corner=g.FIELD.end
	trap.dir=Vector2(1,1).normalized()
	g.hunt.lock_trap(g,corner)
	check(g.hunt.ends[0].distance_to(g.hunt.ends[1])>=50 and corner in g.hunt.ends,"corner fallback")
	g.finish_wave()
	check(g.hunt.copy_id==-1 and g.collection.size()==4 and g.hp==6+g.hunter.camp_heal,"timeout no copy")
	var daily=camp.duplicate(true)
	daily.trial_day=20261226
	daily.hunt_seed=g.Trial.seed_for(daily.trial_day)
	daily.lit=4
	check(not g.Checkpoint.valid(daily),"reject fork flags in a trial")
	daily.roads=0
	daily.bells=false
	daily.ferry=false
	daily.shell=false
	daily.thief=false
	daily.valve=false
	daily.brute=false
	daily.burrow=false
	daily.coil=false
	daily.lamp=false
	daily.wisp=false
	daily.glint=false
	check(g.Checkpoint.restore(g,daily),"daily camp")
	g.activate("fork")
	g.activate("choose_copy",3)
	g.activate("challenge")
	g.elapsed=3.01
	g.hero=g.trial.sites[0]
	g.hunt.foe.p=g.hero+Vector2.RIGHT*100
	g.trial.tick(g,DT)
	g.cast_card()
	check(g.lit==5 and g.hunt.links.is_empty() and g.hunt.silence>0,"lantern drops ward")
	g.damage(g.hunt.foe,9999)
	g.elapsed=29.999
	g.impact_time=0
	g._process(0.02)
	var combined=g.Checkpoint.read_state(FILE)
	check(combined.hunt==[1,3,4] and combined.lit==5 and combined.collection[4]==combined.collection[3],"daily bonus and light saved together")
	check(g.Checkpoint.restore(g,combined) and g.trial_day==20261226 and g.hunt.copy_id==4 and g.lit==5,"daily restored")
	print("route checks failed: ",errors)
	quit(1 if errors else 0)
