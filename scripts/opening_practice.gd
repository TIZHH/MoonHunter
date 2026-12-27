extends "res://scripts/practice.gd"

static var lessons=JSON.parse_string(FileAccess.get_file_as_string("res://data/lessons.json"))
const ACCEPT=Rect2(893,10,166,46)
var variants=3
var guided=false
var success=""
var completed=[]
var reactions=[]
var partner_preview=[]
var guard_demo=0
var retry_hint=""
var retry_until=0.0

func configure(game):
	variant_index=game.variant_index
	variants=game.variant_count()
	guided=CROW in game.pair and FOX in game.pair

func training_pair(game):
	return partner_preview.duplicate() if not partner_preview.is_empty() else super.training_pair(game)

func cycle_partner(direction):
	var m=current()
	var second=pair[1-hand]
	second=posmod(second+direction,MASKS.size())
	if second==m: second=posmod(second+direction,MASKS.size())
	partner_preview=[m,second]
	reversed=false
	restart()

# Bare practice needs four melee turns on a stationary target. Keep these
# dummies within reach after a slash, without changing live-fire knockback.
func update_enemy(e,dt,lure):
	if deck.is_empty() and not live_fire: e.push=Vector2.ZERO
	super.update_enemy(e,dt,lure)

func direct_wave(dt):
	super.direct_wave(dt)
	if not deck.is_empty() or live_fire or FOX not in pair or STAG not in pair: return
	# A harmless drill needs real incoming shots for the counter field.
	if guard_demo<resonance_uses:
		guard_demo=resonance_uses
		for i in [-1,0,1]:
			var from=hero+Vector2(-198 if hero.x>CENTER.x else 198,76*i)
			projectile(from,from.direction_to(hero)*220)

func equip(_game):
	# begin_hunt already equipped the chosen starter. Never import the last run's gear.
	success=""
	guard_demo=0
	guided=CROW in pair and FOX in pair
	retry_until=0.0

func elemental():
	return variant_index==0 and CROW in pair and WOLF in pair

func relay_drill():
	return variant_index==0 and STAG in pair and WOLF in pair

func training_spots():
	if variant_index==Book.BARE or (not guided and not elemental() and not relay_drill()): return super.training_spots()
	var points=[]
	var arrangement=lessons[variant_index].spots
	if elemental(): arrangement=elements.practice_spots
	if relay_drill(): arrangement=relay.practice_spots
	for p in arrangement: points.append(Vector2(p[0],p[1]))
	return points

func select_opening():
	var game=get_parent()
	game.variant_index=variant_index
	game.pair=pair.duplicate()
	leave()

func handle(event):
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed and ACCEPT.has_point(event.position):
		select_opening()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_UP,KEY_DOWN:
				if deck.is_empty(): cycle_partner(1 if event.keycode==KEY_DOWN else -1)
				return
			KEY_ENTER,KEY_KP_ENTER:
				select_opening()
				return
			KEY_TAB:
				reversed=not reversed
				restart()
				return
			KEY_LEFT,KEY_RIGHT,KEY_1,KEY_2,KEY_3:
				if event.keycode in [KEY_LEFT,KEY_RIGHT]:
					variant_index=posmod(variant_index+(1 if event.keycode==KEY_RIGHT else -1),variants)
				else:
					var index=event.keycode-KEY_1
					if index>=variants: return
					variant_index=index
				restart()
				return
	super.handle(event)

func award(result):
	if not success.is_empty(): return
	success=result
	if guided and variant_index not in completed: completed.append(variant_index)
	fx("ring",hero,GOLD,0.35,74)
	play_fx("ready")

func retry_tip(msg):
	retry_hint=msg
	retry_until=elapsed+4

func relay_feedback(feed,post):
	super.relay_feedback(feed,post)
	if relay_drill() and feed.left<relay.limit and feed.element==FIRE:
		award("引雷传火   点燃 %d 敌"%(int(relay.limit)-feed.left))

func element_reaction(source,freeze,owner):
	var count=super.element_reaction(source,freeze,owner)
	if elemental() and count>0 and freeze==(pair[0]==WOLF):
		if freeze not in reactions: reactions.append(freeze)
		award(("群冻   冻住 %d 个邻敌" if freeze else "飞焰   引燃 %d 个邻敌")%count)
	return count

func pincer(z):
	var bow=dealt[CROW]
	var blade=dealt[FOX]
	super.pincer(z)
	if guided and dealt[CROW]>bow and dealt[FOX]>blade:
		award("夹击成功   冰羽扇与裂空斩都已命中")
	elif guided: retry_tip("夹击没能两招都命中，按 R 重试，朝木桩冲出蓝圈")

func backblast(start,finish,owner):
	var count=super.backblast(start,finish,owner)
	if guided:
		if count>=lessons[1].minimum: award("回爆成功   炸中 %d 敌"%count)
		else: retry_tip("回爆命中 %d 敌    /    按 R 重试，先瞄最左，再瞄最右"%count)
	return count

func reap_thread():
	var net=thread_corner!=null
	var before=thread_hits
	super.reap_thread()
	if guided and net:
		if thread_hits-before>=lessons[2].minimum:
			award("收网成功   围住 %d 敌"%(thread_hits-before))
		else: retry_tip("收网命中 %d 敌    /    按 R 重试，先看左下角的网内目标数"%(thread_hits-before))

func draw_training_header(toggle):
	button(ACCEPT,"选用  Enter","accept",0,true)
	button(Rect2(1075,10,181,46),"取消   Esc","back")
	var title=("★ " if variant_index in completed else "")+starter()[0]
	var progress="本次完成 %d/%d"%[completed.size(),mini(variants,3)] if guided else "自由练习"
	if deck.is_empty():
		var assist=bond.rules.reserve[pair[1-hand]]
		mid("无牌试招   /   ↑ ↓ 换搭档    Tab 换首发    ← → 换起手    "+toggle,532,26,17,GOLD,true)
		mid(MASKS[current()]+" · "+traits.rules.primary[current()].name+"    +    "+MASKS[pair[1-hand]]+" · "+assist.name+"      /      "+bond.combo(self).name+"    "+bond.combo(self).tip,532,53,17,MINT,true)
		return
	if elemental(): progress="冰火顺序 %d/2"%reactions.size()
	if relay_drill(): progress="接力练习"
	mid(title+"    /    "+progress+"    /    ← → 换起手    Tab 换首发    "+toggle,532,26,17,GOLD,true)
	var seq=PackedStringArray()
	for i in 2:
		var mask=current()
		seq.append(("▶ " if i==slot else "")+MASKS[mask]+" · "+CARDS[collection[deck[i]]])
	var goal="    /    "+lessons[variant_index].goal if guided else ""
	if elemental(): goal="    /    先点燃再冻结，触发群冻" if pair[0]==WOLF else "    /    先冻结再点燃，触发飞焰"
	if relay_drill(): goal="    /    让雷杖借火点燃后排"
	if not success.is_empty(): goal="    /    ★ "+success
	mid("   →   ".join(seq)+goal,532,53,17,MINT if not success.is_empty() else WHITE,true)
	if elapsed>25: mid("%d 秒后重置"%ceili(30-elapsed),93,93,15,GOLD,true)

func coaching():
	if deck.is_empty():
		if waiting: return "按 E 试"+Book.technique(current(),-1).name+"    /    普攻命中四轮后，按方向 + 空格释放共鸣"
		if bond.ready: return "按 D + 空格试「"+bond.combo(self).name+"」    /    "+bond.combo(self).tip
		if resonance_uses>0: return "已触发共鸣 × %d    /    ↑ ↓ 换搭档比较    Tab 换首发    Enter 选用"%resonance_uses
		return traits.rules.primary[current()].tip+"    /    后备"+bond.rules.reserve[pair[1-hand]].name+"    %d / %d"%[bond.count,int(bond.rules.interval)]
	if relay_drill() and not live_fire:
		if not success.is_empty(): return "接力已点火    /    鸣鹿的假身消失前也能传雷"
		if swaps==0 and current()!=WOLF: return "按 Q 切烬狼，再按 E 铺火"
		if swaps==0: return "松开左键，E 回响会铺两次火径"
		if current()==WOLF: return "Q 切鸣鹿，E 放蝉蜕，让假身接力穿火"
		return "等 E 就绪放蝉蜕，瞄准绿色假身，让接力线穿火    /    R 重试"
	if elemental():
		if not success.is_empty():
			return "冰火两招都已掌握    /    Enter 带回选人页" if reactions.size()==2 else "按 Tab 交换首发，试试另一种冰火顺序"
		if live_fire: return ""
		if pair[0]==CROW:
			return "按 E 留身冻住近敌，烬狼残影会补枪点火" if swaps==0 else "用留身让烬狼补枪    /    R 重试"
		if swaps==0: return "按 E 挂引信，烬狼第一枪会铺下火线"
		return "按 Q 切霜鸦，再按 E 冻住着火的木桩" if current()==WOLF else "按 E 冻住着火的木桩"
	if not guided: return ""
	if not success.is_empty(): return "← → 试另一套    /    Enter 带回选人页    /    R 再练一次"
	if elapsed<retry_until: return retry_hint
	if live_fire: return ""
	var c=collection[deck[slot]]
	var cast="按 E" if card_cd<=0 else "出牌就绪后按 E"
	match variant_index:
		0:
			if pending_pincer()!=null: return "按住 D 向右走出蓝圈，或 D + 空格冲出，让两招夹住木桩"
			if c==SHADE: return cast+" 打出留身，蓝圈出现后向右冲刺"
			if swaps: return "留身已结束，按 R 重试    /    蓝圈出现后 3 秒内向右出圈"
			return "按 E 用聚风把木桩拉到一起，先留在原地"
		1:
			for e in enemies:
				if e.has("wire"): return "橙线已点燃，等引信爆炸，观察火光沿线炸回金环"
			if c==THROW: return "按住左键瞄准最左侧木桩，"+cast+" 远投，记住金环位置"
			if previous_card!=THROW: return "按 E 打出引信，下一张远投后再接引信"
			return "按住左键瞄准最右侧木桩，"+cast+"，让金线穿过多只木桩"
		2:
			if thread_anchor!=null:
				if thread_corner==null: return cast+" 切逐影，接着按 D + 空格冲刺留点"
				return "按 S 向下走，圈住至少两只带粉色菱形的木桩，"+cast+" 收网"
			if dash_primed: return "按住 D 再按空格，向右冲刺留下青点"
			if thread_corner!=null: return "沿 D 向右走到木桩群右侧，"+cast+" 用牵丝定粉点"
			return "按 E 打出"+CARDS[c]+"，准备逐影冲刺"
	return ""
