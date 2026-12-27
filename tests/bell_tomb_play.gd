extends "res://tests/tide_sail_play.gd"

var echo
var s

func camp():
	g.new_hunt()
	g.hunt_seed=11501
	for i in range(g.free_build.rules.roads[0].size()-8): previous_road()
	key(KEY_ENTER)
	check(f.active and g.deck.is_empty() and g.other_deck.is_empty(),"bare first act")
	for act in 4:
		for t in g.free_build.rules.rewards[act]:
			g.elapsed=t-0.001
			frames(1)
			check(g.mode=="growth","growth through four acts")
			key(KEY_2 if act==0 and t==9 else KEY_1)
		finish_act()
		if act<3: key(KEY_ENTER)
	check(g.bell_itinerary()==[g.TOMB,g.STAR,g.WIRE],"two defaults follow the tomb")
	await snap("bt115_menu")
	key(KEY_ESCAPE)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="free_menu" and g.bell_itinerary()[0]==g.TOMB,"resume remembers first road")
	key(KEY_ENTER)
	check(g.next_card()==g.WIND and not f.active and g.next_bell()==g.TOMB,"keeper opening")

func natural():
	await camp()
	for i in 575:
		if echo.active or g.mode!="fight": break
		var move=Vector2.ZERO
		if g.boss.windup>0: move=Vector2.RIGHT if g.boss.pattern==0 else Vector2.UP
		frames(1,move)
	check(echo.active and g.boss.pattern==2,"third attack")
	if not echo.active: return
	frames(12)
	await snap("bt115_step")
	for i in 40:
		if f.phase=="pair": break
		frames(1)
	check(f.phase=="pair","pair arrived")
	if f.phase!="pair": return
	print("natural start ",g.hero," keeper ",g.boss.p," hp ",g.hp," time ",g.elapsed)
	await snap("bt115_pair")
	# Run towards the nearer flank, keeping the other behind the keeper.
	var goal=echo.p+Vector2(signf(g.hero.x-echo.p.x)*83,-65)
	for i in 130:
		if s.can_cast(g) or f.phase!="pair": break
		frames(1,g.hero.direction_to(goal))
	print("gust ",g.hero," pair ",f.phase," aligned ",s.aligned(g))
	check(s.can_cast(g),"both inside the wind circle")
	if not s.can_cast(g): return
	await snap("bt115_ready")
	key(KEY_E)
	check(g.card_cd>0 and g.free_build.casts==1 and g.delayed.size()>=2,"gust and both echoes")
	check(s.aligned(g) or s.pending,"gust realigns both")
	frames(4)
	await snap("bt115_gust")
	g.manual=true
	g.cursor=echo.p
	for i in 210:
		if echo.broken or echo.warning or g.mode!="fight": break
		frames(1)
	g.manual=false
	print("gust break ",echo.broken," phase ",f.phase," hp ",g.hp," time ",g.elapsed," owner ",s.owner," partner ",s.partner)
	check(echo.broken and s.flash>0 and g.boss.weak>2,"piercing crow breaks with echo")
	await snap("bt115_break")
	if not echo.broken: return
	frames(163)
	check(g.bell_kind==0 and not f.active and g.next_bell()==g.STAR,"one guard attack then star")
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and not echo.active and g.next_bell()==g.TOMB and not f.active,"retry")

func rig(mask,form):
	g.new_hunt()
	g.pair=[mask,g.FOX if mask==g.CROW else g.CROW]
	for i in 4: g.free_build.advance()
	g.wave=4
	g.free_build.roads[0]=g.free_build.rules.roads[0].find("tomb")
	check(g.growth.take(mask,form),"form")
	g.launch_wave()
	g.next_spawn=INF
	g.attack_cd=INF
	g.boss.cd=0
	g.boss.pattern=2
	g.boss.speed=0
	frames(36)
	check(echo.phase=="guard" and f.phase=="pair","echo rig")

func throw_rescue():
	rig(g.CROW,g.growth.FOCUSED)
	var x=f.members[0]
	var y=f.members[1]
	x.p=echo.p+Vector2(-145,-115)
	y.p=echo.p+Vector2(65,-115)
	g.hero=echo.p+Vector2(-130,-20)
	y.hp=28
	g.damage(x,x.hp+1,false,g.CROW)
	check(not s.aligned(g) and not s.can_cast(g),"off-axis survivor")
	key(KEY_Q)
	check(g.next_card()==g.THROW and g.card_cd<=0 and g.free_build.casts==0,"Q only swaps")
	g.manual=true
	g.cursor=y.p
	g.choose_aim()
	check(s.can_cast(g) and s.reel_aligned(g),"throw can correct the miss")
	var predicted=s.reel_goal(g)
	await snap("bt115_reel")
	# A keyboard event reads the desktop pointer; keep the scripted aim.
	g.request_card()
	g.manual=false
	frames(1)
	print("throw goal ",y.p," boss ",echo.p," break ",echo.broken," hp ",y.hp)
	check(y.p.is_equal_approx(predicted),"throw lands on the projected spot")
	check(s.owner==g.FOX and s.partner==g.CROW and echo.broken,"reel then slash")
	check(g.card_cd>0 and g.other_card_cd<=0 and g.free_build.casts==1,"one local E")
	await snap("bt115_fox")

func close_range():
	rig(g.FOX,g.growth.WIDE)
	g.hero=echo.p+Vector2.DOWN*61
	g.attack_cd=0
	g.manual=true
	g.cursor=echo.p
	for i in 190:
		if echo.broken or echo.warning: break
		frames(1)
	g.manual=false
	print("moon break ",echo.broken," phase ",f.phase," hp ",g.hp)
	check(echo.broken and s.width==s.rules.wide and g.free_build.casts==0,"full moon without casting")
	await snap("bt115_moon")

func missed():
	rig(g.CROW,g.growth.FOCUSED)
	g.subtle=true
	for e in f.members:
		e.p.y+=170
		g.damage(e,e.hp+1,false,g.CROW)
	frames(10)
	check(echo.warning and not echo.broken,"miss telegraphs volley")
	await snap("bt115_warning")
	frames(70)
	check(echo.fired and not echo.broken,"miss launches volley")
	await snap("bt115_volley")
	g.subtle=false

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/bt115-"+DisplayServer.get_name()+".dat"
	f=g.tomb
	echo=g.bell_tomb
	s=g.soul
	await natural()
	g.save_path=""
	await throw_rescue()
	await close_range()
	await missed()
	print("bell tomb play failures: ",errors)
	quit(int(errors>0))
