extends "res://scripts/practice.gd"

# Start at a chosen seam of the real loop. Keep all slots, ranks and the
# caster's own order, even when the reserve mask is being edited.
var turn=0
var turns=[]
var kind=""

func configure(game):
	turns=game.preview_chain()
	live_fire=turns[turn][1]==BAIT

func restart():
	super.restart()
	if live_fire: waiting=true
	if live_fire and kind=="counter" and Book.techniques.styles[turns[(turn+1)%turns.size()][1]]=="贯":
		for offset in decoy.return_fire.practice_spots:
			var dummy=spawn(3,CENTER+Vector2(offset[0],offset[1]))
			dummy.speed=0
			dummy.hp=2000
			dummy.maxhp=2000
			dummy.erase("slam")

func drill_text():
	if kind!="counter": return Book.links.drills[kind]
	if not live_fire: return "按 F 换成射手，试试吸弹后反击"
	if waiting: return Book.links.drills[kind]
	if traps_fired>0: return "已经引爆，普通补招仍在    /    R 重试，这次留住吸来的弹"
	var card=turns[(turn+1)%turns.size()][1]
	if Book.techniques.styles[card]=="贯": return "贯式穿射    /    瞄准右边一排，每存一弹多穿一个目标"
	return "环式散射    /    一弹一个目标，金点标出即将命中的敌人"

func equip(game):
	forms=game.forms.duplicate()
	masteries=game.masteries.duplicate()
	power=game.power
	awake=game.awake
	collection=game.collection.duplicate()
	deck=game.deck.duplicate()
	slot=turn%deck.size()
	kind=drill_kind(turns[turn][1],turns[(turn+1)%turns.size()][1])

func save_preview(_game):
	pass

func handle(event):
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_LEFT,KEY_RIGHT,KEY_TAB:
				turn=posmod(turn+(-1 if event.keycode==KEY_LEFT else 1),turns.size())
				restart()
				return
			KEY_1,KEY_2,KEY_3: return
	super.handle(event)

func draw_training_header(_toggle):
	button(Rect2(1075,10,181,46),"返回选牌   Esc","back")
	mid("上幕复练   %d / %d     %s     ← → 换组    "%[turn+1,turns.size(),get_parent().review_line(turn)]+_toggle,640,26,17,GOLD,true)
	var text="本次   "+Book.links[kind].label+"命中！    /    ← → 试另一组" if link_results[turn]==LANDED else drill_text()
	mid(text,640,54,18,MINT,true)

func coaching():
	if link_results[turn]==LANDED: return "连招成功    /    R 再练    ← → 换组    Esc 返回"
	if waiting: return "先按 E 出"+CARDS[turns[turn][1]]+"    /    等冷却结束，再按 E 出"+CARDS[turns[(turn+1)%turns.size()][1]]
	if link_results[turn]==UNPLAYED and kind in ["crossfire","recall"]:
		var cue="按住左键，瞄向金环" if kind=="crossfire" else "按住左键，瞄准远处木桩"
		return cue+"    /    "+("现在按 E" if card_cd<=0 else "等 E 就绪")
	if link_results[turn]==ATTEMPTED:
		if kind=="recall" and zones.any(func(z):return z.k=="recall"): return "等紫圈缩到底，落点内的小怪会被拖回来"
		if kind=="net" and thread_corner!=null: return "向侧面走，让木桩落进三角，按 E 收网"
		if kind=="wire" and enemies.any(func(e):return e.has("wire")): return "已点火，等引信炸回金环"
		return "还没命中    /    R 重试    ← → 换组"
	return ""
