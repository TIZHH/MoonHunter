extends RefCounted

static var rules=_load_rules()
var active=false
var ranks=[]
var stage=0
var leg=0
var cycle=0
var traded=0
var edit=0
var stats=[0,0,0,0]
var crit_meter=0
var returns=[false,false]
var wind=[0,0]
var mains=[]
var links=[]
var casts=0
var roads=[0,0,0,0,0]
var picks=0
var offers=[]
var focus=0

static func _load_rules():
	var config=JSON.parse_string(FileAccess.get_file_as_string("res://data/free_build.json"))
	# Card IDs must compare as integers when the editor cycles via Array.find.
	for options in [config.mains,config.links]:
		for i in options.size(): options[i]=int(options[i])
	# The final act has only one round. Prefix counts also bound save rewards.
	config.legs_per_stage=int(config.legs_per_stage)
	config.schedule=[]
	config.rewards_before=[0]
	for act in int(config.stages):
		config.schedule.append(config.rewards[act])
		if act+1<config.stages:
			config.schedule.append(config.second_rewards)
			for extra in range(2,config.legs_per_stage): config.schedule.append([])
	for times in config.schedule:
		config.rewards_before.append(config.rewards_before.back()+times.size())
	config.rounds=config.schedule.size()
	config.reward_count=config.rewards_before.back()
	return config

func _init():
	reset()

func reset():
	ranks=[]
	active=false
	stage=0
	leg=0
	cycle=0
	traded=0
	edit=0
	returns.fill(false)
	wind.fill(0)
	stats=[0,0,0,0]
	crit_meter=0
	mains=[-1,-1]
	links=[-1,-1]
	roads.fill(0)
	_reset_round()

func begin(g):
	reset()
	active=true
	g.growth.reset()
	apply(g)

func round_index() -> int:
	return stage*rules.legs_per_stage+leg

func tier(slot=-1) -> int:
	if not ranks.is_empty(): return ranks[slot if slot>=0 else edit]
	return int(rules.stages)-1 if cycle>0 else stage

func reward_times() -> Array:
	return rules.schedule[round_index()]

func _reset_round():
	picks=0
	offers.clear()
	focus=0
	casts=0

func advance() -> bool:
	if stage+1>=rules.stages: return false
	stage+=1
	leg=0
	_reset_round()
	if cycle==0 and stage==1:
		for i in 2: mains[i]=int(rules.first_mains[i])
	if cycle==0 and stage==2:
		for i in 2: links[i]=int(rules.first_links[i])
	return true

func next_round() -> bool:
	if stage+1>=rules.stages: return false
	if leg+1<rules.legs_per_stage:
		leg+=1
		roads[stage]=(roads[stage]+1)%rules.roads[stage].size()
		_reset_round()
	else:
		advance()
		roads[stage]=0
	return true

func continue_run() -> bool:
	if not active or stage!=int(rules.stages)-1: return false
	cycle+=1
	stage=0
	leg=0
	roads.fill(0)
	_reset_round()
	return true

func draft(g):
	if not active: return
	var times=reward_times()
	if picks>=times.size() or g.elapsed<times[picks]: return
	picks+=1
	offers.clear()
	focus=0
	for m in [g.current(),g.pair[1-g.hand]]:
		for id in g.growth.options(m):
			offers.append([m,id])
	if offers.is_empty():
		traded+=1
		g.fx("note",g.hero,g.GOLD,1.0,0,Vector2.ZERO,0,0,"下波 +%d 点"%rules.trade_points)
		return
	g.queued_card=false
	g.mode="growth"
	g.play_fx("ready")

func focus_other_mask():
	if offers.is_empty() or offers.front()[0]==offers.back()[0]: return
	var split=1
	while offers[split][0]==offers.front()[0]: split+=1
	# Both rows are centered. Stay near the same column when a row shrinks.
	var target=split if focus<split else 0
	var source=0 if focus<split else split
	var width=offers.size()-split if focus<split else split
	var offset=roundi((2*width-offers.size())*0.5)
	focus=target+clampi(focus-source+offset,0,width-1)

func points_at(index:int,cycles:int,trades:int) -> int:
	return int(rules.opening_points)+(cycles*rules.rounds+index)*int(rules.points_per_round)+trades*int(rules.trade_points)

func budget() -> int:
	return points_at(round_index(),cycle,traded)

func remaining() -> int:
	var points_left=budget()
	for points in stats: points_left-=points
	return points_left

func adjust(i:int,delta:int) -> bool:
	if not active or i<0 or i>=stats.size() or delta==0: return false
	if delta < -stats[i] or delta>remaining(): return false
	stats[i]+=delta
	return true

func refund():
	stats.fill(0)

func stat(i:int) -> Dictionary:
	return rules.stats[i] if ranks.is_empty() else rules.night_stats[i]

func _factor(i:int) -> float:
	return 1.0+stats[i]*stat(i).step if active and i<stats.size() else 1.0

func reach() -> float:
	return _factor(5)

func pickup() -> float:
	return _factor(6)

func dash_haste() -> float:
	return _factor(7)

func projectile_size() -> float:
	return 1.0 if ranks.is_empty() else _factor(8)

func projectile_speed() -> float:
	return 1.0 if ranks.is_empty() else _factor(9)

func instant_haste() -> float:
	if not active or ranks.is_empty() or stats.size()<=9: return 1.0
	return 1.0+stats[9]*stat(9).instant_step

# Accumulate the fraction on actual contacts only. At 125% each hit
# already doubles and every fourth hit triples. A miss spends nothing.
func crit() -> int:
	if ranks.is_empty() or stats[4]==0: return 1
	crit_meter+=stats[4]*roundi(100*stat(4).step)
	var extra=floori(crit_meter/100.0)
	crit_meter%=100
	return 1+extra

func power() -> float:
	return _factor(0)

func haste() -> float:
	return _factor(1)

func speed() -> float:
	return _factor(2)

func skill_haste() -> float:
	return _factor(3)

func cooldown() -> float:
	return 1.0/skill_haste()

func select(slot:int,is_link:bool,card:int) -> bool:
	if not active or slot<0 or slot>1: return false
	if tier()<(2 if is_link else 1): return false
	var options=rules.links if is_link else rules.mains
	if not options.has(card): return false
	if is_link: links[slot]=card
	else: mains[slot]=card
	return true

func tip(card:int) -> String:
	return "施放面具基础技" if card<0 else rules.tips.get(str(card),"")

func apply(g):
	if not active: return
	# Pair order stays fixed during combat. The host switches to the chosen
	# lead after start_wave, which resets the equipment to slot zero.
	g.hand=0
	g.slot=0
	g.other_slot=0
	_reset_round()
	equip(g)

func equip(g):
	g.slot=0
	g.other_slot=0
	g.collection=[]
	g.deck=[]
	g.other_deck=[]
	for i in 2:
		if mains[i]<0: continue
		var order=g.deck if i==g.hand else g.other_deck
		order.append(g.collection.size())
		g.collection.append(mains[i])
	g.awake=-1

func _shade(g,mask,dir):
	var helper=g.zone("shade",g.hero,g.shade_rules.lifetime)
	helper.mask=g.pair[1-g.hand]
	helper.partner=mask
	helper.anchor=g.hero
	helper.armed=true
	helper.follow=tier(g.hand)>=4
	helper.facing=dir
	helper.attack_at=-1.0
	if g.outpost.active: g.outpost.station(g,helper.anchor,helper.mask)

func blade_ready(g) -> bool:
	return active and tier(g.hand)>=3 and mains[g.hand]==g.THROW and returns[g.hand]

func cast(g,mask,card,origin,dir,point) -> bool:
	if not active or mask!=g.current() or card!=mains[g.hand]: return false
	var link=links[g.hand]
	var form=wind[g.hand] if tier(g.hand)>=3 and card==g.WIND else 0
	casts+=1
	if link<0: return true
	# Dispatch only the linked effect. The main attack has already resolved;
	# echo replays the stored technique without casting another card.
	match link:
		g.ECHO:
			var delay=rules.echo_delay
			if form==2:
				# Each echo keeps its own destination even if the next cast replaces the gust.
				origin=g.wind_evo.dest
				point=origin
				delay=g.wind_evo.duration
			for i in (2 if tier(g.hand)>=4 else 1):
				g.delayed.append([g.elapsed+delay*(i+1),mask,origin,dir,point,card])
			g.fx("ring",origin,g.Book.COLORS[link],delay,42)
		g.FIRE:
			g.buff=g.FIRE
			g.buff_plus=tier(g.hand)>=4
			g.buff_end=g.elapsed+g.ElementTools.rules.duration
			g.elements_tool.cast(g,g.FIRE,g.buff_plus)
			if form==2: g.elements_tool.start_gust(g.wind_evo.start)
			g.fx("ring",g.hero,g.FLAME,0.22,36)
		g.SHADE:
			_shade(g,mask,dir)
			g.fx("ring",g.hero,g.HUES[g.pair[1-g.hand]],0.25,40)
		_: return false
	var name=g.CARDS[card] if card>=0 else "基础"
	if form: name="风盾" if form==1 else "游龙"
	if blade_ready(g):
		name="回刃"
		g.blade.launch(g,mask,origin)
	g.last_card=g.Book.technique(mask,card).name+" · "+name+"＋"+g.CARDS[link]
	g.play_fx(g.Book.actions.sound[link])
	# A one-card loadout has no next-card seam; never carry a previous
	# throw, bait volley or hand index into the other mask's setup.
	g.previous_card=-1
	g.previous_turn=-1
	g.shown_link=-1
	g.link_notice=""
	g.reserve_bait=null
	return true
