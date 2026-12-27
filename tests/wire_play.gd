extends "res://tests/star_play.gd"

func start_span():
	reset(g.CENTER)
	frames(125)
	check(g.wire.phase=="warning" and g.wire.foe!=null and g.wire.a.x==710,"first span telegraph")

func cross_right():
	g.walking=Vector2.RIGHT
	press(KEY_SPACE)
	frames(10)
	g.walking=Vector2.ZERO

func bell_span():
	g.wave=4
	g.start_wave()
	g.boss.p=Vector2(385,349)
	g.boss.pattern=2
	g.boss.cd=0
	g.bell_index=2
	g.attack_cd=INF
	g.next_spawn=INF
	frames(1)
	check(g.bell_kind==g.WIRE and g.wire.bell and not g.wire.active and g.wire.foe==null,"third echo starts without wirer")
	frames(77)

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.activate("code")
	for c in "J222245LYXLHL": press(c.unicode_at(0))
	await snap("wire_code")
	press(KEY_ENTER)
	press(KEY_ENTER)
	for i in 3:
		g.finish_wave()
		g.activate("skip")
		if i==2: await snap("wire_menu")
		g.activate("continue")
	var w=g.wire
	check(w.active and g.stage.id==0 and g.current()==g.STAG and g.deck.is_empty(),"published no-card stag")
	frames(132)
	await snap("wire_warning")
	frames(46)
	print("natural phase ",w.phase," caster ",w.foe.hp if w.foe!=null else 0," hp ",g.hp)
	check(g.wire_art.crossing(g,w)!=null,"first counter arrow")
	await snap("wire_live")
	cross_right()
	await snap("wire_counter")
	check(w.counters==1 and w.phase=="return","ordinary stag opener can dash through first line")
	start_span()
	var caster=w.foe
	g.damage(caster,10)
	check(is_equal_approx(caster.hp,w.rules.hp-10*w.rules.shield_multiplier),"insulated during warning")
	cross_right()
	check(w.counters==0 and g.hp==8,"warning is safe and cannot counter")
	frames(38)
	check(w.phase=="live","energized")
	g.hero.x=w.a.x+33
	g.walking=Vector2.LEFT
	frames(8)
	g.walking=Vector2.ZERO
	check(w.hit and g.hp==7 and g.last_hit==w.rules.source,"walking takes damage")
	g.invul=0
	check(absf(g.hero.x-w.a.x)<=w.width,"still standing on hot line")
	frames(10)
	check(g.hp==7 and w.counters==0,"one contact per span")
	start_span()
	frames(50)
	g.hero.y=w.a.y-38
	check(g.wire_art.crossing(g,w)==null,"no arrow outside span")
	cross_right()
	check(w.counters==0 and g.hp==8,"can bypass endpoint")
	start_span()
	g.chill(w.foe,3)
	frames(53)
	check(w.phase=="rest" and w.counters==0,"freeze turns power off")
	g.damage(w.foe,9999)
	check(w.phase=="idle" and w.foe==null,"retire dead source")
	start_span()
	frames(49)
	g.damage(w.foe,9999)
	check(w.phase=="idle" and w.foe==null,"kill cuts live wire")
	start_span()
	g.manual=true
	g.cursor=Vector2(745,461)
	g.request_card()
	g.attack_cd=INF
	var post=g.wire_post(w.a,w.b)
	check(post!=null,"real stag post in reach")
	post.cd=4
	frames(52)
	# Leave a corridor at hero.y. Contact otherwise knocks one mob off the wire
	# before discharge and makes it a closer relay target than the distant mob.
	for y in [195,235,275,315,400,440,480]:
		var mob=g.spawn(0,Vector2(710,y))
		mob.speed=0
		mob.hp=mob.maxhp+200
	var remote=g.spawn(0,Vector2(909,487))
	remote.speed=0
	remote.hp=200
	g.walking=Vector2.RIGHT
	press(KEY_SPACE)
	frames(2)
	press(KEY_Q)
	frames(7)
	g.walking=Vector2.ZERO
	check(w.owner==g.STAG and g.current()==g.CROW and w.counters==1,"dash launch mask survives switching")
	check(w.targets.size()==w.rules.limit+1 and w.foe.weak>0,"bounded line shock and backlash")
	check(remote.hp==200-w.rules.relay.damage and post.charged,"one extra relay, no charge consumed")
	await snap("wire_relay")
	frames(90)
	check(w.phase=="idle" and w.counters==1 and w.targets.is_empty(),"single counter and cleanup")
	g.start_wave()
	g.collection=[g.SILK,g.BAIT]
	g.deck=[0,1]
	g.other_deck=[1,0]
	start_span()
	press(KEY_E)
	g.attack_cd=INF
	g.walking=Vector2.RIGHT
	frames(33)
	g.walking=Vector2.ZERO
	press(KEY_Q)
	check(g.wire_thread_ready(),"visible thread crosses while safe")
	await snap("wire_silk")
	frames(16)
	check(w.grounded and w.owner==g.STAG and g.thread_conducted and g.thread_anchor!=null and g.hp==8,"thread grounds once without consuming card")
	await snap("wire_ground")
	check(g.ground_wire()==-1,"spent strand")
	frames(381)
	check(w.phase=="live" and w.counters==1,"next span not automatically grounded")
	g.subtle=true
	await snap("wire_horizontal")
	frames(345)
	await snap("wire_slant")
	check(w.index==3 and w.phase=="live","third diagonal")
	frames(910)
	check(w.index==5 and w.phase=="idle","five non-overlapping spans")
	g.subtle=false
	bell_span()
	var health=g.boss.hp
	await snap("wire_bell")
	cross_right()
	check(g.boss.hp==health-g.bell_lanes.rules.backlash and g.boss.weak>0 and w.counters==1,"keeper backlash")
	frames(24)
	check(g.bell_kind==0 and not w.bell and g.boss.pattern==3 and g.next_bell()==1,"keeper resumes")
	bell_span()
	g.hero=w.a.lerp(w.b,0.5)
	frames(104)
	check(g.last_hit==w.rules.bell_source and g.bell_kind==0 and g.boss.pattern==3,"unanswered echo")
	bell_span()
	g.boss.hp=1
	cross_right()
	check(g.mode=="end" and g.win and w.phase=="idle" and not w.bell,"lethal discharge")
	await snap("wire_win")
	print("wire play failures: ",errors)
	quit(1 if errors else 0)
