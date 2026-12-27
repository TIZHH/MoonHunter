extends "res://tests/ferry_play.gd"

var t

# Isolate the tower clock from ordinary spawns, enemy movement and auto-fire.
func advance(n):
	for i in n:
		g.elapsed+=DT
		g.direct_wave(DT)

func open_site(index):
	g.hero=g.CENTER
	g.elapsed=f.rules.sites[index][0]
	g.direct_wave(0.0)
	g.enemies.clear()
	check(f.phase=="open" and f.sentry<0 and f.progress==0,"fresh unoccupied tower")

func setup():
	g.new_hunt()
	g.pair=[g.CROW,g.STAG]
	for i in 2: g.free_build.advance()
	g.wave=g.free_build.stage
	g.free_build.roads[2]=1
	g.free_build.links=[g.SHADE,g.SHADE]
	g.launch_wave()
	check(f.active and t.active and not g.star.active,"third stage post and thief")
	check(not f.station(g,f.p,g.STAG),"cannot station before opening")
	open_site(0)

func dummy():
	var enemy=g.spawn(0,f.p+Vector2.DOWN*110)
	enemy.hp=500
	enemy.maxhp=500
	return enemy

func alternate():
	setup()
	g.hero=f.p+Vector2.DOWN*(f.radius+1)
	check(not f.station(g,g.hero,g.STAG),"outside by one pixel")
	g.hero=f.p+Vector2.DOWN*f.radius
	check(not f.station(g,g.hero,g.CROW),"lead mask cannot be the sentry")
	g.cast_card()
	check(f.sentry==g.STAG and f.sentry_lead==g.CROW and f.shooter(1)==g.CROW,"station at boundary")
	g.zone("bait",f.p,2.0)
	advance(10)
	check(is_equal_approx(f.progress,10*DT/f.rules.capture),"hunter, bait and sentry share one capture clock")
	key(KEY_Q)
	check(not f.station(g,f.p,g.CROW),"switch cannot replace an assigned sentry")
	g.hero=g.CENTER
	for z in g.zones.duplicate():
		if z.k=="shade": g.pincer(z)
	g.zones.clear()
	var enemy=dummy()
	advance(roundi(f.rules.capture/DT)-11)
	check(f.phase=="open" and f.occupied and f.sentry==g.STAG,"sentry holds alone after pincer")
	advance(1)
	check(f.phase=="held" and f.fired==1 and f.owner==g.CROW and g.current()==g.STAG,"first shot remembers lead")
	check(not t.guarded and not t.attempted,"no interception before theft")
	for i in range(1,5):
		if i>1: advance(roundi(f.rules.interval/DT))
		var mask=g.CROW if i%2 else g.STAG
		check(f.fired==i and f.shooter(i)==mask,"shooter "+str(i))
		var arrows=ceili(i/2.0)
		check(g.dealt[mask]==arrows*g.post_shot.rules[mask].damage,"actual owner "+str(i))
	check(enemy.ice>0 and t.attempted and t.guarded and t.foe==null and t.returned==0,"second shot protected once, no replacement arrows")
	advance(ceili(f.left/DT)+1)
	check(f.phase=="idle" and f.sentry<0 and f.sentry_lead<0 and t.guarded,"station ends with tower")
	open_site(1)
	g.hero=f.p
	dummy()
	advance(roundi((f.rules.capture+f.rules.interval)/DT))
	check(f.captured==2 and f.fired==2 and f.shooter(2)==g.STAG and t.foe==null,"no sentry or second theft at next tower")

func spent_station():
	setup()
	g.hero=f.p
	advance(ceili((f.rules.capture+3*f.rules.interval)/DT)+1)
	check(f.phase=="held" and f.fired==4 and not f.station(g,f.p,g.STAG),"empty rack cannot assign a shooter")

func late_station():
	setup()
	g.hero=f.p
	dummy()
	advance(roundi(f.rules.capture/DT))
	check(t.start!=t.end and not t.pincer(g,t.start,t.end),"preview alone cannot be intercepted")
	key(KEY_Q)
	check(f.station(g,f.p,g.CROW) and f.sentry_lead==g.STAG,"deploy after capture and switch")
	check(t.start==Vector2.ZERO and t.end==Vector2.ZERO,"assignment clears projected escape path")
	check(f.owner==g.CROW and f.shooter(2)==g.STAG and f.shooter(3)==g.CROW,"original owner stays on odd shots")
	advance(roundi(f.rules.interval/DT))
	check(t.guarded and g.dealt[g.STAG]==g.post_shot.rules[g.STAG].damage,"late deployment still blocks theft")
	g.finish_wave()
	g.launch_wave()
	check(not f.active and f.sentry<0 and f.sentry_lead<0 and not t.guarded and not t.attempted,"wave resets sentry and theft")

func recover(with_echo):
	setup()
	g.hero=f.p
	advance(roundi((f.rules.capture+f.rules.interval)/DT))
	check(f.fired==2 and f.sentry<0 and t.foe!=null and not t.guarded,"unstaffed second shot stolen")
	if t.foe==null: return
	var runner=t.foe
	key(KEY_Q)
	if with_echo: t.cast(g,g.ECHO,g.hero)
	var dir=runner.p.direction_to(t.end)
	runner.p+=dir*120
	var tangent=runner.p+Vector2.DOWN*t.catch_radius
	var span=dir*80
	var crossed=runner.p-dir
	var across=Vector2.DOWN*80
	check(not t.pincer(g,runner.p,runner.p),"no zero-length catch")
	check(not t.pincer(g,crossed-across,crossed+across),"already traversed path does not count")
	check(t.crossing(t.end-across,t.end+across)!=null,"exit endpoint belongs to the remaining route")
	check(not t.pincer(g,tangent-span+Vector2.DOWN,tangent+span+Vector2.DOWN),"outside catch radius")
	if with_echo:
		var mid=runner.p.lerp(t.end,0.5)
		check(mid.distance_to(runner.p)>t.catch_radius and t.pincer(g,mid-across,mid+across),"cross remaining gold line without touching thief")
	else:
		check(t.pincer(g,tangent-span,tangent+span),"tangent catches at exact radius")
	check(not t.pincer(g,t.start,t.end),"no second recovery")
	var count=2 if with_echo else 1
	check(t.foe==null and runner.hp==0 and t.recovered and t.pending==count and t.returned==0 and g.kills==0,"capture defers refund without a kill")
	dummy()
	advance(ceili(t.rules.repeat_gap/DT)+2)
	check(t.returned==count and t.pending==0 and f.fired==2,"refund independent of normal shot count")
	check(t.owner==g.CROW and g.dealt[g.CROW]==count*g.post_shot.rules[g.CROW].damage and g.dealt[g.STAG]==0,"refund credits original owner")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.outpost
	t=g.thief
	alternate()
	spent_station()
	late_station()
	recover(false)
	recover(true)
	setup()
	advance(ceili(f.rules.window/DT)+1)
	check(f.phase=="hostile" and not f.station(g,f.p,g.STAG),"locked hostile post cannot be occupied")
	print("post sentry failures: ",errors)
	quit(1 if errors else 0)
