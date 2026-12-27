extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/wind_counter.json"))
var selected=[]
var excluded=[]

# Borrowed buffer. Stable ties preserve firing order across preview and cast.
func preview(game,custom_limit=-1,custom_radius=-1.0):
	selected.clear()
	var limit=int(rules.limit) if custom_limit<0 else int(custom_limit)
	var radius=game.WIND_REACH if custom_radius<0 else custom_radius
	var radius_sq=radius*radius
	if limit==0: return selected
	for b in game.shots:
		if b.mask!=-1 or b.t<=0: continue
		if custom_limit>=0 and (b.has("heavy_coil") or b.has("lamp_spark")): continue
		var distance=game.hero.distance_squared_to(b.p)
		if distance>=radius_sq: continue
		var index=selected.size()
		while index>0:
			var prior=game.hero.distance_squared_to(selected[index-1].p)
			if prior<=distance or is_equal_approx(prior,distance): break
			index-=1
		if index>=limit: continue
		if selected.size()==limit: selected.pop_back()
		selected.insert(index,b)
	return selected

func resolve(game,custom_limit=-1,custom_radius=-1.0,custom_mask=-1):
	var count=preview(game,custom_limit,custom_radius).size()
	if count==0: return 0
	var mask=game.current() if custom_mask<0 else custom_mask
	var color=game.HUES[mask]
	var center=game.wind_center() if custom_mask<0 else game.hero
	# Consume all selected rounds before any on-kill triggers or normal parries.
	var gold=false
	for b in selected:
		gold=gold or b.get("gold_tail",false)
		b.t=0
		game.shots.erase(b)
		game.fx("ring",b.p,game.MINT,0.16,21)
	if gold: game.reward_banner("卷回齐射")
	if mask==game.FOX: game.parries+=count
	for b in selected:
		if b.has("heavy_coil"):
			game.coil_round.explode(game,b,center,mask,"卷雷引爆")
			continue
		var target=game.nearest(center,rules.target_reach)
		if target==null: continue
		game.fx("bolt",b.p,color,0.24,0,target.p)
		game.burst(target.p,color,4)
		match mask:
			game.CROW: game.chill(target,int(rules.frost),mask)
			game.WOLF: game.ignite(target,0,mask)
		# Active casts reset borrow arming before resolve. Reuse normal shatter
		# and direct fuse charge without creating a second projectile or attack.
		game.hit(target,rules.damage,mask)
		if mask==game.STAG:
			excluded.append(target)
			var extra=game.nearest(target.p,rules.jump_reach,excluded)
			excluded.clear()
			if extra!=null:
				game.fx("bolt",target.p,color,0.23,1,extra.p)
				game.combo_hits[mask]+=1
				game.damage(extra,rules.jump_damage*game.power,false,mask)
	selected.clear()
	game.fx("reaction",game.hero,game.MINT,0.67,0,Vector2.ZERO,0,0,"卷弹 × %d"%count)
	game.play_fx("parry")
	game.impact_time=maxf(game.impact_time,0.05)
	return count
