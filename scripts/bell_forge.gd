extends "res://scripts/forge_gate.gd"

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/bell_forge.json"))
var relayed=false
var fired=false
var selected=-1
var gate=Vector2.ZERO
var hint=""

func clear():
	reset_gate()
	relayed=false
	fired=false
	selected=-1
	gate=Vector2.ZERO
	hint=""

func _valid(g) -> bool:
	var lanes=g.bell_lanes
	if not g.free_build.active or g.wave!=4 or g.queen or g.trial_day: return false
	if (g.road_flags & lanes.FORGE)==0 or g.bell_kind!=lanes.FORGE: return false
	return lanes.id==lanes.FORGE and g.boss!=null and g.boss.hp>0

func _position(g,strip:Rect2,y:float) -> Vector2:
	# Keep the first gate in reach of a basic fox swing from either edge
	# of the targeted lane, including at the four corners of the field.
	var inward=1.0 if y<=strip.get_center().y else -1.0
	var low=strip.position.y+radius
	var high=strip.end.y-radius
	var best=Vector2(strip.get_center().x,clampf(y+inward*rules.offset,low,high))
	var spacing=radius+g.boss.r+rules.gap
	if best.distance_to(g.boss.p)>=spacing: return best
	for offset in [-inward*rules.offset,inward*rules.max_offset,-inward*rules.max_offset]:
		var other=Vector2(best.x,clampf(y+offset,low,high))
		if other.distance_squared_to(g.boss.p)>best.distance_squared_to(g.boss.p): best=other
		if best.distance_to(g.boss.p)>=spacing: break
	return best

func begin(g,target:Vector2):
	clear()
	var lanes=g.bell_lanes
	if not _valid(g) or not lanes.warning or lanes.rects.is_empty(): return
	for strip in lanes.rects: targets.append(_position(g,strip,target.y))
	active=true
	hint="左键打铜闸关火 · 青道按 E 反击"

func hit(g,a:Vector2,b:Vector2,pad:float,reserve:int) -> bool:
	if not active or safe or not _valid(g) or not g.bell_lanes.warning: return false
	if reserve<0 or reserve>=g.MASKS.size(): return false
	var which=pick(a,b,pad)
	if which<0 or which>=g.bell_lanes.rects.size(): return false
	selected=which
	gate=targets[which]
	lane=g.bell_lanes.rects[which]
	partner=reserve
	safe=true
	hint="铜闸已关 · 站在青道按 E 蓄力"
	g.fx("ring",gate,g.MINT,0.26,radius+14)
	g.burst(gate,g.MINT,7)
	g.play_fx("ready")
	return true

func can_relay(g) -> bool:
	if not active or not safe or relayed or not _valid(g): return false
	var lanes=g.bell_lanes
	# Use the keeper's exact lane index, including at shared boundaries.
	return lanes.warning and g.bound(g.hero)==g.hero and lanes.preview(g,lanes.FORGE,g.hero)==lane

func relay(g) -> bool:
	if not can_relay(g): return false
	relayed=true
	hint=g.MASKS[partner]+g.post_shot.rules[partner].name+"待发 · 可以离开青道"
	g.fx("ring",gate,g.HUES[partner],0.3,radius+20)
	g.fx("note",gate+Vector2.UP*36,g.GOLD,0.58,0,Vector2.ZERO,0,0,"反送就绪")
	g.play_fx("parry")
	return true

func prompt(g) -> String:
	if not active: return ""
	var lanes=g.bell_lanes
	if not lanes.warning:
		if fired: return hint
		if safe and lanes.danger(g,g.hero): return "另一道炉火已喷发"
		if safe and not (lanes.escaped and lanes.resonant): return hint
		return lanes.hint
	var left=lanes.windup-lanes.age
	var ready=minf(g.card_cd,maxf(g.mask_cd,g.other_card_cd))<left
	if not safe:
		if not ready: return "离开橙道反噬守钟者" if lanes.resonant else "左键关闸免火，或横移躲开"
		return "左键关闸，青道按 E 反击  ·  或离开橙道反噬" if lanes.resonant else hint
	var here=lanes.preview(g,lanes.FORGE,g.hero)
	if relayed:
		if here!=lane and lanes.rects.has(here): return "反送就绪 · 快离开红道"
		return hint
	if not ready:
		if lanes.danger(g,g.hero): return "快离开红道 · 青道免火"
		if lanes.resonant: return "离开所有炉排可反噬 · 青道免火"
		return "青道免火 · 注意躲避敌弹"
	if here!=lane: return "移入青道按 E · "+g.MASKS[partner]+"反击"
	if g.card_cd<=0: return "青道免火 · 按 E 让"+g.MASKS[partner]+"反送"
	if maxf(g.mask_cd,g.other_card_cd)<g.card_cd:
		if g.mask_cd<=0: return "青道免火 · Q 换面后按 E 反击"
		return "青道免火 · 换面冷却后按 Q、E"
	return "青道免火 · 等待 E 冷却"

func impact(g) -> bool:
	if not active or fired or not _valid(g) or g.bell_lanes.warning: return false
	if not relayed:
		if safe: hint="铜闸已关 · 青道免火"
		return false
	# Spend before any death callbacks. The new weakness applies only after
	# both the base return and the reserved mask's single follow-up bolt.
	fired=true
	var boss=g.boss
	var before=boss.hp
	g.damage(boss,rules.damage,false,partner)
	var label=g.MASKS[partner]+"反送"
	if boss.hp>0:
		g.post_shot.fire(g,gate,partner,boss)
		label=g.MASKS[partner]+g.post_shot.rules[partner].name
	if boss.hp>0: boss.weak=maxf(boss.weak,rules.weak)
	hint=label+(" · 守钟者易伤" if boss.hp>0 else " · 击倒守钟者")
	g.fx("note",boss.p,g.GOLD,0.8,0,Vector2.ZERO,0,0,"反送  −%d"%roundi(before-maxf(0,boss.hp)))
	g.fx("ring",boss.p,g.HUES[partner],0.3,boss.r+40)
	g.burst(boss.p,g.GOLD,10)
	g.play_fx("crack")
	g.impact_time=maxf(g.impact_time,0.048)
	return true
