extends "res://tests/reed_play.gd"

func assistance():
	key(KEY_P)
	await snap("blade_first")
	key(KEY_TAB)
	key(KEY_TAB)
	key(KEY_Q)
	await snap("blade_stag")
	key(KEY_Q)
	for i in 4: key(KEY_TAB)
	key(KEY_ENTER)
	for i in 350:
		if g.bond.ready: break
		frames(1)
	check(g.bond.ready and g.bond.count==0 and g.swaps==0,"reserve without Q or E")
	check(g.effects.any(func(e):return e.k=="assist" and int(e.r)==g.FOX),"reserve portrait and cue")
	frames(4)
	await snap("blade_help")
	key(KEY_Q)
	key(KEY_ESCAPE)
	await snap("blade_pause")
	key(KEY_ESCAPE)
	g.walking=Vector2.LEFT
	key(KEY_SPACE)
	frames(16,Vector2.LEFT)
	check(g.resonance_uses==1,"one dash after swapping")
	g.finish_wave()

func mirror():
	# Load the fourth-act kit against the old mirror fixture only.
	while g.free_build.stage<3: g.free_build.advance()
	key(KEY_Q)
	key(KEY_F)
	await snap("blade_menu")
	key(KEY_ENTER)
	check(g.current()==g.FOX and g.free_build.blade_ready(g),"fox blade")
	frames(113)
	check(f.phase=="track","live archer")
	var preview=g.blade
	var edge=g.hero+Vector2.RIGHT*300
	var bridge=preview.mirror_crossing(g,edge,g.hero)
	check(preview.in_time(g,edge,g.hero,bridge,preview.rules.aim) and not preview.in_time(g,edge,g.hero,bridge,10.0),"crossing time prediction")
	g.manual=true
	g.cursor=g.hero+Vector2.RIGHT*300
	frames(1)
	await snap("blade_preview")
	g.cast_card()
	var b=g.blade
	check(b.phase=="aim" and b.mirror_point!=null,"crossing advertised on launch")
	frames(31,Vector2.LEFT)
	check(b.fire_point!=null and b.mirror_point!=null and not b.claimed,"aim intersects both")
	await snap("blade_line")
	frames(24)
	await snap("blade_lock")
	frames(11)
	await snap("blade_hot")
	frames(6)
	check(b.phase=="idle" and b.claimed and f.captures==1 and f.owner==g.FOX,"return claims the mirror once")
	check(b.heated,"fox blade picks up walking trail")
	check(b.notice_until>g.elapsed,"summary remains visible after return")
	g.manual=false
	check(until("return") and g.glint.forming and f.counters==1,"returned arrow activates partner")
	await snap("blade_mirror")
	g.wave=3
	g.mode="free_menu"

func dummy(pos):
	var e=g.spawn(0,pos)
	e.hp=1000
	e.speed=0
	return e

func order():
	key(KEY_ENTER)
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	g.subtle=true
	var home=g.hero
	var first=dummy(home+Vector2.RIGHT*246)
	var last=dummy(home+Vector2.RIGHT*73)
	var wall=g.zone("wall",home+Vector2.RIGHT*171,2)
	wall.mask=g.WOLF
	wall.axis=Vector2.UP*66
	wall.cd=99
	wall.technique=g.Book.technique(g.WOLF,g.FUSE)
	g.blade.launch(g,g.FOX,home+Vector2.RIGHT*300)
	frames(45)
	await snap("blade_fireguide")
	frames(16)
	await snap("blade_ignite")
	frames(10)
	check(g.blade.hits==2 and first.burn==0 and last.burn>0 and last.fire_owner==g.FOX,"only contacts after fire ignite")
	check(g.bond.count==0 and not g.bond.ready,"blade is not a normal swing")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.reed
	await assistance()
	await mirror()
	await order()
	print("return blade play failures: ",errors)
	quit(1 if errors else 0)
