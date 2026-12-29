extends "res://tests/ferry_play.gd"

# Optional comparison, not a win-rate test. Run headless with isolated user://.
# Pass -- ready hold swap to limit the routes, or -- pierce 12712 for one run.
# Match night_endurance's route and 60 Hz clock but heal each step, keeping
# damage, knockback and normal invulnerability. Picks cost no simulation time.
const SEEDS=[12712,12801,13101]
const ROUTES=["pierce","multi","ready","hold","swap","duo"]
const START=248
const SPLIT=257
const END=264

func _pick(route,log):
	var n=g.night
	var t=snappedf(g.elapsed,0.01)
	if g.mode=="night_stat":
		var slot=log.stats.size()%3
		log.stats.append([t,n.stat_offers[slot]])
		g.activate("night_stat",slot)
		return
	var shape=4 if route=="pierce" else 0
	var arrows=route in ["pierce","multi"]
	if g.mode=="growth":
		# Force only a legal form, independent of its chance to be offered.
		if arrows and shape in g.growth.options(g.CROW):
			f.offers[0]=[g.CROW,shape]
		elif n.skills_left(g) and (not arrows or log.gold.size()%2==1):
			g.activate("night_e")
	if g.mode=="night_skill":
		# Finish Crow's four E upgrades before Wolf's, even during a swap.
		if n.editing!=0 and f.ranks[0]<4: g.activate("night_edit")
		log.gold.append([t,g.pair[n.editing],n.choices(g)[0][1]])
		g.activate("night_skill",0)
	else:
		var offer=f.offers[0]
		log.gold.append([t,offer[0],g.growth.card(offer[0],offer[1]).name])
		g.activate("growth_take",0)

func _actions(route,log):
	var target=g.CENTER+Vector2(cos(g.elapsed*0.65)*386,sin(g.elapsed*1.3)*163)
	for item in g.night.loot.active:
		if item.kind==1:
			target=item.p
			break
	g.walking=g.hero.direction_to(target)
	var hold=route in ["hold","swap"] and log.casts.is_empty() and g.elapsed>=246.0 and g.elapsed<252.5
	if hold and (g.elapsed<250.4 or not g.enemies.any(func(e):
		return e.has("rank_until") and e.p.distance_to(g.hero)<=200)): return
	if g.current()==g.CROW and g.card_cd<=0:
		g.request_card()
		if g.elapsed>=START and g.elapsed<END: log.casts.append(snappedf(g.elapsed,0.01))
	# No holding: swap after a ring connects, use the other ready E, return
	# as soon as Q allows. Both skills consume their normal cooldowns.
	if route=="duo" and g.elapsed>=START:
		if g.mask_cd>0: return
		if g.current()==g.WOLF:
			g.switch_mask()
		elif g.elapsed<END and g.other_card_cd<=0 and g.night.reactions.opportunity(g)!=null and not log.casts.is_empty():
			g.switch_mask()
			g.request_card()
			log.wolf.append(snappedf(g.elapsed,0.01))
		return
	if route!="swap" or g.mask_cd>0 or log.casts.is_empty(): return
	if g.current()==g.WOLF:
		g.switch_mask()
	elif log.swap==0 and g.elapsed<SPLIT and g.night.reactions.opportunity(g)!=null:
		g.switch_mask()
		log.swap=snappedf(g.elapsed,0.01)

func _sample(route,run_seed):
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.free_build
	g.new_hunt(true)
	g.hunt_seed=run_seed
	g.launch_wave()
	var log={"seed":run_seed,"route":route,"stats":[],"gold":[],"casts":[],"wolf":[],"swap":0,
		"hurt":[],"path":[],"pickup":[],"mean":[0.0,0.0],"peak":[0,0]}
	for frame in 300*60:
		while g.mode!="fight":
			if g.mode not in ["night_stat","growth","night_skill"]:
				check(false,"unexpected "+g.mode)
				return []
			_pick(route,log)
		_actions(route,log)
		if frame%60==0 and frame>=START*60 and frame<=END*60:
			log.path.append([roundi(g.hero.x),roundi(g.hero.y)])
		var immune=g.invul
		var gold=g.night.gold
		var levels=g.night.pending
		g.hp=g.night.loot.rules.health
		g.step(DT)
		# [time, gold, levels] on collection. gold/stats above log each
		# actual choice, including any that were held for a safe opening.
		if g.night.gold>gold or g.night.pending>levels:
			log.pickup.append([snappedf(g.elapsed,0.01),g.night.gold-gold,g.night.pending-levels])
		if frame<START*60 or frame>=END*60: continue
		var i=int(frame>=SPLIT*60)
		log.mean[i]+=g.enemies.size()
		log.peak[i]=maxi(log.peak[i],g.enemies.size())
		if g.invul>immune: log.hurt.append([snappedf(g.elapsed,0.01),g.last_hit])
	log.mean[0]/=(SPLIT-START)*60
	log.mean[1]/=(END-SPLIT)*60
	log.shatter=g.night.reactions.splash_count
	print(JSON.stringify(log))
	g.free()
	return log.mean

func run():
	var args=OS.get_cmdline_user_args()
	var seeds=SEEDS.filter(func(id): return str(id) in args)
	if seeds.is_empty(): seeds=SEEDS
	var routes=ROUTES.filter(func(route): return route in args)
	if routes.is_empty(): routes=ROUTES
	for route in routes:
		var totals=Vector2.ZERO
		for run_seed in seeds:
			var avg=_sample(route,run_seed)
			if avg.is_empty(): quit(1); return
			totals+=Vector2(avg[0],avg[1])
		print(route," average ",totals/seeds.size())
	quit(int(errors>0))
