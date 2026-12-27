extends SceneTree

var g
var f
var errors=0
const DT=1.0/60

func _initialize():
	call_deferred("run")

func check(ok,note):
	if ok: return
	errors+=1
	printerr("FAIL ",note)

func key(code):
	var e=InputEventKey.new()
	e.keycode=code
	e.pressed=true
	g._input(e)

func snap(id):
	if DisplayServer.get_name()=="headless": return
	g.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.build/ferry_"+id+".png")

func frames(n,dir=Vector2.ZERO):
	g.walking=dir
	for i in n:
		if g.mode=="fight": g.step(DT)
	g.walking=Vector2.ZERO

func fixture(pair,variant):
	g.pair=pair
	g.variant_index=variant
	g.begin_hunt(true)
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	frames(181)
	check(f.phase=="track" and f.caster!=null,"first lamp")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	f=g.ferry
	key(KEY_ENTER)
	await snap("picker")
	key(KEY_ENTER)
	check(g.mode=="fight" and f.active and g.deck.is_empty(),"default bare start")
	g.hunt_seed=40
	g.start_wave()
	print("ferry code ",g.Ledger.encode(g.Trial.summary(g)))
	frames(194)
	await snap("track")
	frames(63)
	check(f.phase=="lock","locked path")
	await snap("lock")
	frames(34)
	check(f.phase=="fly","lantern in motion")
	await snap("fly")
	g.walking=Vector2.RIGHT
	key(KEY_SPACE)
	frames(10,Vector2.RIGHT)
	check(f.friendly and not f.redirected and f.dir.x<0 and f.captures==1 and f.owner==g.CROW,"dash into first lantern")
	await snap("capture")
	key(KEY_Q)
	frames(8)
	check(f.owner==g.CROW and f.captures==1,"no double shot after mask change")
	key(KEY_ESCAPE)
	await snap("pause")
	key(KEY_ESCAPE)
	frames(500)
	check(f.phase=="idle" and g.hare.announced,"hare warning has its own window")
	await snap("hare")
	fixture([g.CROW,g.FOX],g.Book.BARE)
	var victim=g.spawn(0,g.CENTER+Vector2.LEFT*90)
	victim.speed=0
	victim.hp=200
	victim.maxhp=200
	frames(150)
	check(g.hp==7 and g.last_hit==f.rules.source,"hostile lamp hits once")
	check(victim.hp==200-f.rules.damage,"passes through player and hits mob once")
	fixture([g.CROW,g.FOX],g.Book.BARE)
	g.chill(f.caster,3)
	frames(1)
	check(f.phase=="lock","freeze caster locks early")
	var path=f.dir
	frames(35,Vector2.UP)
	await snap("freeze")
	frames(68)
	check(f.phase=="fly" and f.dir==path,"early freeze holds line and launch time")
	frames(25)
	check(g.hp==8,"sidestep protects hunter")
	fixture([g.CROW,g.FOX],g.Book.BARE)
	g.damage(f.caster,9999)
	frames(1)
	check(f.phase=="lock","kill caster stops tracking")
	fixture([g.CROW,g.STAG],0)
	check(g.next_card()==g.ECHO,"starter before reverse")
	key(KEY_Q)
	check(g.next_card()==g.BAIT,"bait available")
	g.cursor=g.CENTER+Vector2(0,142)
	g.manual=true
	g.request_card()
	g.manual=false
	frames(29,Vector2.UP)
	check(f.lured and f.target==g.live_decoy().p and f.dir.y>0,"stag decoy draws light")
	await snap("bait")
	frames(110)
	check(g.hp==8 and f.captures==0,"decoy saves player without dash")
	fixture([g.CROW,g.FOX],0)
	var old=f.p
	g.cursor=g.hero+Vector2.UP*200
	g.manual=true
	g.request_card()
	g.manual=false
	check(f.p.distance_to(old)>100 and f.p.y<g.hero.y,"real wind relocates lamp")
	frames(60)
	check(f.phase=="lock" and f.dir.y>0.9 and not g.pull(g.hero,g.hero),"cannot pull after lock")
	await snap("pull")
	g.walking=Vector2.UP
	key(KEY_SPACE)
	frames(9,Vector2.UP)
	check(f.friendly and f.redirected and f.dir.y< -0.9 and f.captures==1,"wind into dash redirects locked lamp")
	await snap("return")
	# A single flight can sweep eight distinct enemies, even if they overlap.
	fixture([g.FOX,g.WOLF],g.Book.BARE)
	frames(62)
	frames(20,Vector2.DOWN)
	var row=[]
	for i in 9:
		var mob=g.spawn(0,g.CENTER+Vector2.LEFT*(42+i*43))
		mob.hp=100
		mob.maxhp=100
		mob.speed=0
		row.append(mob)
	frames(102)
	for i in 9:
		check(row[i].hp==100-(f.rules.damage if i<8 else 0),"per-flight contact limit "+str(i))
	check(f.phase=="idle" and f.seen.is_empty(),"recycle swept targets")
	g.invul=30
	frames(1424)
	check(f.index==4 and f.phase=="idle" and f.caster==null and f.seen.is_empty(),"four arrivals clear before camp")
	g.start_wave()
	check(f.phase=="idle" and f.seen.is_empty() and f.captures==0,"clean wave reset")
	g.wave=1
	g.start_wave()
	check(not f.active and g.stage.id==1,"bridge takes over")
	print("ferry play failures: ",errors)
	quit(1 if errors else 0)
