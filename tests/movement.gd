extends SceneTree
const DT=1.0/60
var errors=0
var g

func check(ok,desc):
	if not ok:
		printerr("FAIL ",desc)
		errors+=1

func _initialize():
	call_deferred("run")

func setup(mask,card,awake=false):
	g.pair=[mask,(mask+1)%4]
	g.variant_index=0
	g.begin_hunt()
	g.enemies.clear()
	g.collection=[card,card]
	g.other_deck=[0,1]
	g.awake=0 if awake else -1
	g.next_spawn=999
	g.walking=Vector2.RIGHT
	g.attack_cd=100

func key(k):
	var event=InputEventKey.new()
	event.keycode=k
	event.pressed=true
	g._input(event)

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	for metadata in [g.icons,g.PIGMENT,g.TIPS,g.UP]:
		check(metadata.size()==g.CARDS.size(),"metadata count")
	for mask in 4:
		for plus in [false,true]:
			setup(mask,g.PURSUIT,plus)
			g.cast_card()
			check(g.dash_primed and not g.pursuit_casts,"armed")
			g.attack_cd=100
			g.dash_cd=0.1
			g.do_dash()
			check(g.dash_primed,"failed dash not spent")
			g.dash_cd=0
			g.do_dash()
			check(g.pursuit_casts==int(plus),"start cast")
			var e=g.spawn(g.BOSS,g.CENTER+Vector2.RIGHT*210)
			for i in 9: g.step(DT)
			check(not g.dash_primed and g.dash_cast.is_empty() and g.pursuit_casts==1+int(plus),"end cast")
			check(g.swaps==1 and g.slot==1,"no extra card")
			if mask==g.STAG or mask==g.WOLF:
				check(g.zones.size()==1+int(plus),"persistent objects count")
				if mask==g.STAG: check(g.zones.back().p==g.hero,"dash pillar at end")
			else: check(e.hp<e.maxhp,"direct entry lands")
			g.dash_cd=0
			g.do_dash()
			for i in 9: g.step(DT)
			check(g.pursuit_casts==1+int(plus),"once per card")
			setup(mask,g.SILK,plus)
			g.cast_card()
			var first=g.hero
			var inside=g.spawn(3,first+Vector2(125,10))
			var outside=g.spawn(3,first+Vector2(100,65))
			var beyond=g.spawn(3,first+Vector2(411,6))
			var boss=g.spawn(g.BOSS,first+Vector2(200,10))
			var boss_start=boss.p
			g.hero+=Vector2.RIGHT*320
			check(g.on_thread(inside) and not g.on_thread(outside) and not g.on_thread(beyond),"finite segment")
			inside.slam=inside.p
			inside.windup=0.33
			g.cast_card()
			check(g.thread_hits==0,"switch on cooldown")
			g.card_cd=0
			g.switch_mask()
			g.cast_card()
			check(g.thread_hits==2 and g.thread_anchor==g.hero and g.thread_owner==g.current(),"reap then re-anchor")
			check(is_equal_approx(g.dealt[mask],68*g.Book.techniques.duplicate_multiplier) and boss.p==boss_start,"owner and immovable boss")
			check(inside.windup==0 if plus else inside.windup>0,"awakened interrupt")
			if plus: check(inside.p.distance_to((first+g.hero)/2)<=34.01,"midpoint")
			g.start_wave()
			check(g.thread_anchor==null and not g.dash_primed and g.thread_hits==2,"reset transient data only")
	setup(g.CROW,g.PURSUIT)
	g.collection[1]=g.SILK
	g.cast_card()
	g.card_cd=0
	g.cast_card()
	check(not g.dash_primed,"expire on swap")
	g.enemies.clear()
	var point=g.spawn(3,g.hero)
	check(g.on_thread(point),"stationary anchor")
	setup(g.STAG,g.PURSUIT)
	g.cast_card()
	g.hero=g.FIELD.end-Vector2(2,2)
	g.do_dash()
	g.card_cd=0
	g.cast_card()
	for i in 9: g.step(DT)
	check(g.zones.back().p==g.hero and g.hero.x==g.FIELD.end.x and g.dash_primed,"committed dash survives swap, new charge preserved")
	g.activate("title")
	g.pair=[0,1]
	key(KEY_ENTER)
	key(KEY_TAB)
	key(KEY_TAB)
	key(KEY_TAB)
	check(g.variant_index==2 and g.starter().slice(1)==[8,9],"third starter")
	key(KEY_ENTER)
	var save=g.Checkpoint.snapshot(g)
	check(g.Checkpoint.valid(save) and save.pool==10,"new checkpoint")
	g.finish_wave()
	g.choices=[8,9,1]
	key(KEY_TAB)
	check(g.draft_slot()==0 and g.preview_chain(9)[0][2]==-1,"front insert")
	key(KEY_TAB)
	var plan=g.preview_chain(9)
	check(g.chain_hint(plan,0)=="循环后 +收线聚怪" and plan.size()==3,"first switch has no old anchor")
	g.activate("take",1,true)
	check(g.deck==[0,2,1] and plan[1]==[0,9,-1] and plan[2][0]==0,"single-mask preview and applied middle insert")
	check(g.Checkpoint.restore(g,save) and g.starter().slice(1)==[8,9],"restore starter")
	save.erase("pool")
	check(not g.Checkpoint.valid(save),"legacy rejects modern ids")
	save.starting_variant=0
	save.collection=[0,3]
	save.erase("pursuit_casts")
	save.erase("thread_hits")
	check(g.Checkpoint.restore(g,save) and g.pool_size==8,"load old pool")
	g.finish_wave()
	var offers=g.choices.duplicate()
	g.activate("retry")
	g.finish_wave()
	check(g.choices==offers and offers.max()<8,"legacy retry")
	g.activate("title")
	g.activate("pick")
	g.activate("go")
	check(g.pool_size==10,"new game restores current pool")
	var chains=0
	for mask in 4:
		for movement in [g.PURSUIT,g.SILK]:
			for companion in g.CARDS.size():
				for side in 2:
					setup(mask,movement,true)
					g.collection[side]=companion
					g.awake=1-side
					g.trial_day=20261226
					g.wave=4
					g.lit=8
					g.start_wave()
					for j in 4:
						g.card_cd=0
						g.cast_card()
						g.walking=Vector2.from_angle(j*PI/2.0)
						if g.dash_primed:
							g.dash_cd=0
							g.do_dash()
						for f in 68: g.step(DT)
					check(g.trial.spent==4 and g.swaps==4 and g.slot==0,"one lantern per real switch")
					check(g.hero.is_finite() and g.boss.hp>0 and g.boss.hp<5001,"valid damage")
					check(g.zones.filter(func(z):return z.k=="post").size()<=3,"pillar cap")
					if movement==g.PURSUIT: check(g.pursuit_casts>=4,"awakened endpoints in chain")
					g.trial_day=0
					chains+=1
	print("movement chain samples ",chains)
	print("movement checks failed: ",errors)
	quit(1 if errors else 0)
