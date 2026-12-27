extends "res://tests/glade_play.gd"

func arrive(pair,variant):
	g.pair=pair
	g.variant_index=variant
	g.begin_hunt(true)
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	g.elapsed=8.29
	var state=g.encounter_rng.state
	frames(1)
	check(f.phase=="gather" and f.foe!=null,"one gathering wisp")
	check(g.encounter_rng.state==state,"preserve spawn stream")

func dummy(at):
	var e=g.spawn(0,at)
	e.hp=300
	e.maxhp=e.hp
	e.speed=0
	return e

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	f=g.wisp
	key(KEY_J)
	for c in "J222245AZH5HQY": key(c.unicode_at(0))
	await snap("wisp_code")
	key(KEY_ENTER)
	await snap("wisp_pick")
	key(KEY_ENTER)
	check(g.mode=="fight" and f.active and g.deck.is_empty() and g.current()==g.CROW,"cardless published opener")
	frames(261)
	frames(16,Vector2.UP)
	frames(223)
	await snap("wisp_live")
	g.manual=true
	for i in 230:
		if f.foe==null: break
		g.cursor=f.foe.p
		frames(1)
	g.manual=false
	print("cardless aimed interception ",f.phase," at ",g.elapsed)
	check(f.captured,"aimed basic attacks intercept while mobs are active")
	await snap("wisp_live_hit")
	g.variant_index=0
	g.begin_hunt(true)
	frames(261)
	frames(16,Vector2.UP)
	frames(223)
	g.manual=true
	g.cursor=g.hero+Vector2.LEFT*200
	frames(86)
	check(f.can_pull(g),"live wind opening while holding fire away")
	await snap("wisp_wind_live")
	key(KEY_E)
	g.manual=false
	check(f.pulled and f.captured and f.owner==g.CROW,"live E on the first wind card")
	await snap("wisp_wind_hit")
	arrive([g.CROW,g.FOX],0)
	check(g.next_card()==g.WIND,"wind first")
	frames(36)
	await snap("wisp_gather")
	frames(42)
	check(f.carrying and f.can_pull(g),"wind counter window")
	await snap("wisp_flee")
	var victim=dummy(f.home+Vector2.RIGHT*120)
	var catches=g.kills
	key(KEY_E)
	check(f.pulled and f.captured and f.owner==g.CROW and f.foe==null and f.p==f.home,"wind claims at home")
	check(g.kills==catches+1 and victim.frost>0,"mask shot hits next target")
	await snap("wisp_wind")
	g.pull(g.hero,g.hero)
	frames(5)
	check(g.kills==catches+1,"no duplicate capture")
	arrive([g.WOLF,g.FOX],g.Book.BARE)
	g.hero=Vector2(640,293)
	cast_at(g.hero+Vector2(180,180))
	frames(3)
	check(g.grass_fire[0]>0,"wall lights the source")
	key(KEY_Q)
	g.attack_cd=INF
	var targets=[]
	for i in 7: targets.append(dummy(f.home+Vector2(16*i-48,-84)))
	var wolf_before=g.dealt[g.WOLF]
	var caught=f.foe
	g.damage(caught,999,true,g.FOX)
	check(f.captured and f.owner==g.FOX and g.grass.blasts==1 and g.grass.hits==5,"fox steals flame and triggers capped grass")
	check(g.dealt[g.WOLF]>=wolf_before+5*g.grass.rules.damage,"fire credit remains with wolf")
	check(targets.filter(func(t): return t.burn>0).size()==5,"only five targets burn")
	frames(4)
	await snap("wisp_fire")
	g.damage(caught,999,true,g.FOX)
	frames(18)
	check(g.grass.blasts==1 and g.grass_fire[0]==0,"same wall cannot restart blast")
	arrive([g.CROW,g.FOX],0)
	g.subtle=true
	frames(97)
	g.hero=Vector2(260,500)
	frames(1)
	await snap("wisp_far")
	g.pull(g.hero,g.hero)
	check(f.carrying and not f.captured,"no remote capture")
	frames(181)
	check(f.escaped and f.foe==null and not f.captured and g.kills==0 and g.hare.announced and f.hint.is_empty(),"escape clears before hare warning, no kill")
	frames(82)
	check(g.hare.dispatched and g.hare.foe!=null,"hare gets its own entrance")
	frames(451)
	check(g.glade.foe!=null and f.foe==null,"second panther still spawns")
	g.pair=[g.STAG,g.CROW]
	g.variant_index=1
	g.begin_hunt(true)
	g.next_spawn=INF
	g.attack_cd=INF
	g.elapsed=7.8
	g.hero=g.glade.patches[1]
	cast_at(g.hero+Vector2.LEFT*90)
	frames(35)
	check(f.patch_index==1 and g.grass_fire[1]>0,"fire trail lures to left grass")
	await snap("wisp_left")
	g.damage(f.foe,f.foe.hp,true,g.STAG)
	check(g.grass.blasts==1 and g.grass_fire[1]==0,"left grass consumed")
	arrive([g.CROW,g.FOX],0)
	frames(55)
	g.awake=g.deck[0]
	key(KEY_E)
	g.attack_cd=INF
	key(KEY_Q)
	frames(40)
	check(f.pulled and f.owner==g.CROW and g.current()==g.FOX,"awakened wind captures after swap")
	arrive([g.STAG,g.FOX],g.Book.BARE)
	var dst=dummy(f.home+Vector2(77,0))
	var next=dummy(f.home+Vector2(160,0))
	g.damage(f.foe,100,true,g.STAG)
	check(f.fired and dst.hp<dst.maxhp and next.hp<next.maxhp,"stag connects two nearby targets")
	arrive([g.WOLF,g.FOX],g.Book.BARE)
	dst=dummy(f.home+Vector2(77,0))
	g.damage(f.foe,100,true,g.WOLF)
	check(f.fired and dst.burn>0 and dst.hp<dst.maxhp,"wolf ignites with explosive bolt")
	g.wave=1
	g.start_wave()
	check(not f.active and not f.captured and f.foe==null and f.hint.is_empty(),"wave clears encounter")
	print("wisp play failures: ",errors)
	quit(1 if errors else 0)
