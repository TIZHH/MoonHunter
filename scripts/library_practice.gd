extends "res://scripts/review_practice.gd"

var cards=[]

func configure(_game):
	live_fire=BAIT in cards
	library_volley=not live_fire and (WIND in cards or ICE in cards)

func coaching():
	if library_volley and link_results[turn]==UNPLAYED and not live_fire:
		var hint=volley_hint()
		if not hint.is_empty(): return hint
	return super.coaching()

func training_pair(game):
	return game.pair.duplicate() if game.pair.size()==2 else [CROW,FOX]

func equip(_game):
	# A clean two-card loop, independent of both the paused run and the draft.
	collection=cards.duplicate()
	deck=[0,1]
	turns=preview_chain()
	slot=turn
	kind=drill_kind(cards[turn],cards[1-turn])

func handle(event):
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_TAB:
		reversed=not reversed
		restart()
		return
	super.handle(event)

func draw_training_header(_toggle):
	button(Rect2(1075,10,181,46),"返回图鉴   Esc","back")
	var line=MASKS[turns[turn][0]]+" · "+CARDS[cards[turn]]+" → "+MASKS[turns[1-turn][0]]+" · "+CARDS[cards[1-turn]]
	mid("图鉴试练     "+line+"     /     ← → 换牌序     Tab 换面具     "+_toggle,640,26,17,GOLD,true)
	var text=drill_text()
	if link_results[turn]==LANDED: text=Book.links[kind].label+"命中！    /    ← → 反过来试试"
	mid(text,640,54,18,MINT,true)
