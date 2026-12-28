extends "res://tests/ferry_play.gd"

var h
var b

func setup(lead,reserve,corner=false):
	g.new_hunt()
	g.pair=[lead,reserve]
	for i in 2: g.free_build.advance()
	g.wave=2
	g.free_build.roads[2]=4
	g.launch_wave()
	h=g.hunt
	b=h.briar
	g.enemies=[h.foe]
	g.next_spawn=INF
	g.attack_cd=INF
	check(h.active() and h.foe.k==g.Hunt.TRAPPER and not g.star.active,"trapper route")
	check(not b.open(g,g.CENTER,lead,reserve),"no opening before warning")
	g.hero=g.CENTER+Vector2.DOWN*100
	h.foe.dir=Vector2.DOWN
	h.lock_trap(g,g.FIELD.position if corner else g.CENTER)
	check(h.foe.windup>0 and h.snare==0 and not b.opened,"fresh warning")

func activate():
	g.update_enemy(h.foe,h.foe.windup+DT,null)
	check(h.foe.windup<=0 and h.snare>0,"warning becomes live")

func target(point):
	var e=g.spawn(0,point)
	e.hp=500
	e.maxhp=500
	e.speed=0
	return e

func boundary():
	setup(g.CROW,g.FOX)
	check(b.open(g,g.CENTER,g.CROW,g.FOX) and b.half==90,"open in warning")
	check(not b.open(g,h.ends[0],g.FOX,g.CROW) and b.center==g.CENTER and b.owner==g.CROW,"one fixed opening")
	var enemy=target(g.CENTER)
	h.tick(g,DT)
	check(b.hits==0 and enemy.hp==enemy.maxhp,"no damage during warning")
	activate()
	g.hero=b.center+Vector2.RIGHT*b.half
	h.tick(g,DT)
	check(g.hp==8 and h.snare>0 and b.hits==1,"gap boundary is safe")
	g.hero+=Vector2.RIGHT+Vector2.DOWN*(g.Hunt.WIDTH+g.PLAYER_RADIUS+1)
	h.tick(g,DT)
	check(g.hp==8,"one pixel outside red strip")
	g.hero.y-=1
	g.invul=0.2
	h.tick(g,DT)
	check(g.hp==8 and h.snare>0,"invulnerability does not spend trap")
	g.invul=0
	h.tick(g,DT)
	check(g.hp==7 and h.snare==0 and not b.opened,"red edge hurts and clears the trap")
	g.invul=0
	h.tick(g,DT)
	check(g.hp==7 and not b.open(g,g.hero,g.CROW,g.FOX),"spent trap cannot hit or reopen")

func clipping():
	setup(g.FOX,g.CROW)
	activate()
	var tip=h.ends[0]
	var preview=b.preview(h,tip,g.FOX)
	check(b.open(g,tip,g.FOX,g.CROW) and b.half==135 and b.center==preview,"fox opens wider gap during active snare")
	check(b.center.distance_to(tip)==b.half and b.safe(tip) and not b.safe(h.ends[1]),"shift opening inward at endpoint")
	setup(g.FOX,g.CROW,true)
	check(b.open(g,g.FIELD.position,g.FOX,g.CROW),"clipped corner opens")
	check(b.half*2==h.ends[0].distance_to(h.ends[1]) and b.safe(h.ends[0]) and b.safe(h.ends[1]),"short trap uses the full segment")

func counter(lead,reserve):
	setup(lead,reserve)
	activate()
	check(b.open(g,g.CENTER,lead,reserve),"open live trap")
	key(KEY_Q)
	var fire=g.WOLF in g.pair
	var owner=g.WOLF if fire else reserve
	var r=b.rules.masks[owner]
	var enemy=target(g.CENTER)
	enemy.p.y+=g.Hunt.WIDTH+enemy.r
	var flank=target(g.CENTER+Vector2.RIGHT*165)
	var jump=target(g.CENTER+Vector2.DOWN*110)
	g.hero=flank.p if fire else b.center
	h.tick(g,DT)
	check(b.burning==fire and b.owner==lead and b.partner==reserve and g.hp==8,"fixed pair and safe area after swap")
	check(enemy.maxhp-enemy.hp==r.damage and (flank.hp<flank.maxhp)==fire,"friendlies only in gap unless burning")
	if fire: check(flank.burn>0 and flank.fire_owner==g.WOLF,"entire strand ignites for wolf")
	if owner==g.CROW: check(enemy.frost==2,"two frost layers")
	var extra=0
	if owner==g.STAG:
		extra=r.jump_damage
		check(jump.maxhp-jump.hp==extra,"one jump to side target")
	else: check(jump.hp==jump.maxhp,"no side damage")
	var hp=enemy.hp
	enemy.p=g.CENTER+Vector2.UP*100
	h.tick(g,DT)
	enemy.p=g.CENTER
	h.tick(g,DT)
	var expected=r.damage*(2 if fire else 1)+extra
	check(enemy.hp==hp and g.dealt[owner]==expected and g.bond.count==0,"one indirect hit per distinct target")
	for i in 8: target(g.CENTER+Vector2.RIGHT*i)
	h.tick(g,DT)
	h.tick(g,DT)
	check(b.hits==b.rules.limit,"six shared contacts including jumps")

func upgrade():
	setup(g.CROW,g.FOX)
	activate()
	b.open(g,g.CENTER,g.CROW,g.FOX)
	var seen=target(g.CENTER)
	var fresh=target(h.ends[1])
	h.tick(g,DT)
	var hp=seen.hp
	check(b.open(g,h.ends[0],g.WOLF,g.FOX,true) and b.burning,"fire wall upgrades the existing gap")
	g.hero=h.ends[1]
	h.tick(g,DT)
	check(g.hp==8 and seen.hp==hp and b.hits==2 and fresh.fire_owner==g.WOLF,"upgrade retains hit history")
	check(b.owner==g.CROW and b.partner==g.FOX and g.dealt[g.WOLF]==b.rules.masks[g.WOLF].damage,"wall credit distinct from opening")
	setup(g.WOLF,g.CROW)
	g.entry(g.WOLF,g.CENTER,Vector2.RIGHT,g.CENTER,1.0,g.THROW)
	check(not b.opened,"secondary fire does not claim the line")
	g.entry(g.WOLF,g.CENTER,Vector2.RIGHT,g.CENTER,1.0,g.THROW,-1,false,true)
	check(b.burning and b.owner==g.WOLF and b.partner==g.CROW,"live wall intersects warning")
	activate()
	h.tick(g,h.snare+DT)
	h.lock_trap(g,g.CENTER)
	check(b.burning and b.hits==0,"remaining wall catches the next warning")

func escort():
	setup(g.CROW,g.FOX)
	g.next_spawn=g.elapsed+1
	g.hero=h.ends[0]
	activate()
	check(h.reserved==1 and g.enemies.size()==2 and g.enemies.back().p==h.ends[1],"skip near tip")
	var runner=g.enemies.back()
	g.spawn_pack()
	check(h.reserved==0 and g.enemies.size()==4,"runner occupies a regular slot")
	g.chill(h.foe,3)
	g.update_enemy(runner,DT,null)
	check(not runner.has("thorn_run"),"return to chase on interrupt")
	setup(g.WOLF,g.FOX)
	g.next_spawn=g.elapsed+1
	g.hero=g.CENTER
	activate()
	check(h.reserved==2 and g.enemies.size()==3,"both tips available")
	b.open(g,g.hero,g.WOLF,g.FOX)
	h.tick(g,DT)
	check(b.hits==2 and g.enemies[1].bound_until>g.elapsed and not g.enemies[1].has("thorn_run"),"burn interrupts runners")

func cleanup():
	for live in [false,true]:
		setup(g.CROW,g.FOX)
		b.open(g,g.CENTER,g.CROW,g.FOX)
		if live: activate()
		g.chill(h.foe,3)
		check(h.snare==0 and h.foe.windup<=0 and not b.opened and b.hits==0,"freeze cancels warning or active thorns")
	setup(g.WOLF,g.FOX)
	b.open(g,g.CENTER,g.WOLF,g.FOX)
	activate()
	h.tick(g,h.snare+DT)
	check(h.snare<=0 and not b.opened and not b.burning,"expired thorns leave no friendly strip")
	h.lock_trap(g,g.CENTER)
	b.open(g,g.CENTER,g.WOLF,g.FOX)
	g.damage(h.foe,9999,false,g.FOX)
	check(not h.active() and not b.opened and h.snare==0,"defeat removes opening")
	setup(g.CROW,g.WOLF)
	b.open(g,g.CENTER,g.CROW,g.WOLF)
	activate()
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.finish_wave()
	g.launch_wave()
	check(not g.hunt.active() and g.hunt.snare==0 and not g.hunt.briar.opened and g.hunt.briar.hits==0,"next stage resets briar")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	boundary()
	clipping()
	for reserve in [g.CROW,g.FOX,g.WOLF,g.STAG]: counter(g.FOX if reserve==g.CROW else g.CROW,reserve)
	counter(g.WOLF,g.FOX)
	upgrade()
	escort()
	cleanup()
	print("briar failures: ",errors)
	quit(1 if errors else 0)
