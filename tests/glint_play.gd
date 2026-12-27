extends "res://tests/reed_play.gd"

var s

func dummy(pos,life=350):
	var e=g.spawn(0,pos)
	e.speed=0
	e.hp=life
	e.maxhp=life
	return e

func capture(pair,variant=-1):
	fresh(pair,variant if variant>=0 else g.Book.BARE)
	dash(Vector2.RIGHT)
	var archer=f.foe
	check(until("return"),"cross the water mirror")
	check(s.forming and not s.ready and archer.hp==archer.maxhp,"delayed partner replaces immediate bolt")
	frames(26)
	check(s.ready and not s.forming and s.owner==pair[1],"reserve appears")
	return archer

func swing(dir=Vector2.RIGHT):
	g.attack(g.current(),g.hero,dir,0,1.0,-1,false,true)

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	f=g.reed
	s=g.glint
	key(KEY_J)
	for c in "J222245CQZRHME": key(c.unicode_at(0))
	await snap("glint_code")
	key(KEY_ENTER)
	key(KEY_ENTER)
	check(g.mode=="fight" and g.reed_selected and g.glint_enabled and not s.active,"published code")
	g.finish_wave()
	key(KEY_0)
	await snap("glint_deck")
	key(KEY_ENTER)
	check(s.active and g.deck.is_empty(),"normal second wave")
	frames(170)
	dash(Vector2.RIGHT)
	check(until("return"),"natural capture")
	await snap("glint_appear")
	frames(24)
	await snap("glint_live")
	for i in 167:
		if s.uses: break
		frames(1,Vector2.LEFT)
	print("cardless mirror attacks ",s.uses," time ",g.elapsed)
	await snap("glint_live_hit")
	check(s.uses==1 and s.owner==g.CROW,"cardless fox and crow pincer")
	key(KEY_ESCAPE)
	await snap("glint_pause")
	key(KEY_ESCAPE)
	var archer=capture([g.FOX,g.CROW])
	var start=s.p
	frames(10,Vector2.UP)
	check(s.p.distance_to(start)>30,"moving reflection")
	swing()
	check(s.ready,"empty slash keeps mirror")
	var a=dummy(g.hero+Vector2(94,0))
	var b=dummy(g.hero+Vector2(88,22))
	await snap("glint_ready")
	swing()
	check(s.uses==1 and not s.ready and g.bond.count==1 and a.frost==2,"fan hit grants only one mirror and one reserve count")
	await snap("glint_ice")
	swing()
	check(s.uses==1 and g.bond.count==2,"no repeat")
	frames(32)
	check(is_equal_approx(archer.hp,archer.maxhp-f.rules.backlash),"return arrow unchanged")
	capture([g.CROW,g.FOX])
	a=dummy(g.hero+Vector2(90,0))
	a.ice=1.0
	swing()
	frames(8)
	check(s.uses==1 and s.owner==g.FOX and a.ice<=0 and g.combo_hits[g.FOX]==1,"fox shatter")
	await snap("glint_shatter")
	capture([g.WOLF,g.CROW])
	g.forms[g.WOLF]=1
	a=dummy(g.hero+Vector2(65,0))
	swing()
	frames(12)
	check(s.uses==1 and g.bond.count==1 and g.dealt[g.CROW]>0,"seven pellets count once")
	capture([g.CROW,g.FOX])
	a=dummy(g.hero+Vector2(245,0))
	swing()
	key(KEY_Q)
	frames(24)
	check(s.ready and s.owner==g.CROW and s.uses==0,"swapped projectile cannot consume")
	key(KEY_E)
	g.attack_cd=INF
	check(s.ready,"active attack never uses mirror")
	frames(185)
	check(not s.ready and s.uses==0 and s.hint.is_empty(),"timeout without a real swing")
	capture([g.WOLF,g.FOX],0)
	check(g.next_card()==g.SHADE,"starter shade")
	key(KEY_E)
	g.attack_cd=INF
	frames(2)
	start=s.p
	a=dummy(g.hero+Vector2(61,20))
	frames(20,Vector2.DOWN)
	check(s.anchored and s.p.is_equal_approx(start) and s.ready and not s.uses,"shade pins and cannot spend")
	await snap("glint_anchor")
	swing(g.hero.direction_to(a.p))
	frames(10)
	check(s.uses==1 and s.anchored and s.owner==g.FOX,"anchored attack")
	capture([g.STAG,g.CROW],1)
	check(g.next_card()==g.FIRE,"starter fire")
	key(KEY_E)
	g.attack_cd=INF
	frames(22,Vector2.RIGHT)
	a=dummy(g.hero+Vector2(110,0))
	check(g.fire_crossing(s.p,a.p)==null,"walking along the fire does not guarantee a crossing")
	swing()
	check(s.uses==1 and not s.heated and a.burn<=0,"uncrossed trail cannot ignite")
	capture([g.STAG,g.CROW],1)
	key(KEY_E)
	g.attack_cd=INF
	frames(22,Vector2.UP)
	a=dummy(g.hero+Vector2(110,0))
	g.subtle=true
	await snap("glint_trail")
	if DisplayServer.get_name()!="headless": check(g.glint_art.lined_up,"preview sees the vertical trail")
	swing()
	check(s.uses==1 and s.heated and a.burn>0 and a.fire_owner==g.CROW,"mirror crossing trail ignites")
	await snap("glint_fire")
	fresh([g.FOX,g.STAG],g.Book.BARE)
	until("fly")
	for i in 145:
		if f.p.distance_to(g.hero)<75: break
		frames(1)
	key(KEY_E)
	g.attack_cd=INF
	check(s.forming and f.counters==1 and not f.claimed,"fox parry creates mirror")
	frames(26)
	a=dummy(g.hero+Vector2(82,0),1)
	b=dummy(a.p+Vector2(95,0))
	swing()
	check(s.uses==1 and s.owner==g.STAG and a.hp<=0 and b.hp<b.maxhp,"fatal hit retargets the chain")
	await snap("glint_chain")
	archer=capture([g.FOX,g.WOLF])
	key(KEY_Q)
	check(s.owner==g.FOX and s.ready,"reserve changes immediately on Q")
	g.damage(archer,1000)
	a=dummy(g.hero+Vector2(80,0),1)
	g.projectile(g.hero+Vector2.DOWN*150,Vector2.ZERO)
	swing()
	frames(12)
	check(s.ready and s.uses==0 and g.parries==0,"last enemy falls without a phantom interception")
	a=dummy(g.hero+Vector2(80,0))
	swing()
	frames(12)
	check(s.uses==1 and s.owner==g.FOX,"one chance remains after the empty board")
	capture([g.FOX,g.WOLF])
	a=dummy(g.hero+Vector2(94,0))
	swing()
	check(s.uses==1 and a.burn>0 and a.fire_owner==g.WOLF,"wolf explosion")
	g.wave=2
	g.start_wave()
	check(not s.active and not s.ready and s.uses==0 and s.flash==0 and s.owner<0,"no carryover")
	print("glint play failures: ",errors)
	quit(1 if errors else 0)
