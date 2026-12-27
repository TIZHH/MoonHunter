extends "res://scripts/practice.gd"

# Start at a chosen seam of the real loop. Keep all slots, ranks and the
# first caster's parity, including the second pass of a three-card loop.
var turn=0
var turns=[]
var kind=""

func configure(game):
	turns=game.preview_chain()

func equip(game):
	forms=game.forms.duplicate()
	power=game.power
	awake=game.awake
	collection=game.collection.duplicate()
	deck=game.deck.duplicate()
	slot=turn%deck.size()
	hand=turn%2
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
			KEY_1,KEY_2,KEY_3,KEY_F: return
	super.handle(event)

func draw_training_header(_toggle):
	button(Rect2(1075,10,181,46),"返回选牌   Esc","back")
	mid("上幕复练   %d / %d     %s     ← → 换组"%[turn+1,turns.size(),get_parent().review_line(turn)],640,26,18,GOLD,true)
	var text="本次   "+Book.links[kind].label+"命中！    /    ← → 试另一组" if link_results[turn]==LANDED else Book.links.drills[kind]
	mid(text,640,54,18,MINT,true)

func coaching():
	if link_results[turn]==LANDED: return "连招成功    /    R 再练    ← → 换组    Esc 返回"
	if waiting: return "先按 Q 出"+CARDS[turns[turn][1]]+"    /    等冷却结束，再按 Q 出"+CARDS[turns[(turn+1)%turns.size()][1]]
	if link_results[turn]==UNPLAYED and kind in ["crossfire","recall"]:
		var cue="按住左键，瞄向金环" if kind=="crossfire" else "按住左键，瞄准远处木桩"
		return cue+"    /    "+("现在按 Q" if swap_cd<=0 else "等 Q 就绪")
	if link_results[turn]==ATTEMPTED:
		if kind=="recall" and zones.any(func(z):return z.k=="recall"): return "等紫圈缩到底，落点内的小怪会被拖回来"
		if kind=="net" and thread_corner!=null: return "向侧面走，让木桩落进三角，按 Q 收网"
		if kind=="wire" and enemies.any(func(e):return e.has("wire")): return "已点火，等引信炸回金环"
		return "还没命中    /    R 重试    ← → 换组"
	return ""
