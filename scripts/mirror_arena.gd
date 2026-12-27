extends "res://scripts/boss_practice.gd"

const Encounter=preload("res://scripts/mirror_boss.gd")
var carry=false

func configure(game):
	mirror_art=preload("res://scripts/mirror_art.gd").new()
	carry=game.mode=="end"
	if carry: roster=[game.current(),game.pair[1-game.hand]]
	else: roster=Ledger.PAIRS[int(game.page/2)].duplicate()

func prepare_battle():
	var game=get_parent()
	pair=game.pair.duplicate() if carry else roster.duplicate()
	variant_index=Book.BARE if carry or not with_cards else 0
	hunt_seed=game.hunt_seed if carry else 0
	var hook=sound_hook
	sound_hook=Callable()
	begin_hunt(true)
	sound_hook=hook
	if carry:
		# Rebuild in canonical mask order before start_wave initializes both hands.
		collection=game.collection.duplicate()
		deck=(game.other_deck if game.hand else game.deck).duplicate()
		other_deck=(game.deck if game.hand else game.other_deck).duplicate()
		forms=game.forms.duplicate()
		masteries=game.masteries.duplicate()
		awake=game.awake
		gems=game.gems
		starting_variant=game.starting_variant
		variant_index=game.variant_index
	elif with_cards:
		collection=[BAIT,WIND]
		deck=[0,1]
		other_deck=deck.duplicate()
	wave=4
	start_wave()
	if carry:
		if current()!=game.current(): exchange_decks()
		power=game.power
		other_power=game.other_power
		if current()!=roster[0]: exchange_decks()
	mirror=Encounter.new()
	mirror.setup(self)

func command(action):
	if action in ["prev","next","hard"] or (carry and action=="cards"): return
	if action=="lead":
		roster.reverse()
		reset_drill()
		return
	super.command(action)

func round_over():
	return mode=="end"

func _draw():
	buttons.clear()
	if not waiting and not finished:
		draw_fight()
		return
	draw_texture_rect(FOREST,SCREEN,false)
	draw_rect(SCREEN,Color("050b1c99"))
	box(Rect2(141,83,998,552),Color("0a142b"),BLUE)
	label("镜 庭    /    "+("通关加战" if carry else "独立挑战"),179,139,23,GOLD,true)
	mid("满血入场    ·    不计入讨伐册",691,137,17,PALE)
	button(Rect2(944,103,158,48),"返回  Esc","leave")
	draw_rect(Rect2(179,168,922,2),BLUE)
	var center=Vector2(333,318)
	for r in [103,126]:
		draw_arc(center,r,0,TAU,8,Color("244261"),2)
	for i in 4:
		var p=center+Vector2.from_angle(PI/4+i*PI/2)*126
		diamond(p,10,MINT)
		diamond(p,6,BLUE)
	mirror_art.portrait(self,center)
	mid("照夜弓主",333,496,30,WHITE,true)
	if finished:
		mid("镜甲尽碎" if win else "折戟镜庭",793,249,35,MINT if win else GOLD,true)
		mid("反照 %d 次     /     %.1f 秒     /     剩余生命 %d"%[mirror.reflections,elapsed,maxi(0,hp)],793,307,22,WHITE,true)
		if win:
			for i in 2:
				var m=roster[i]
				mid("%s  伤害 %d"%[MASKS[m],roundi(dealt[m])],666+i*246,362,20,HUES[m],true)
		else: mid("弓主剩余生命    %d / %d"%[ceili(maxf(boss.hp,0)),int(boss.maxhp)],793,359,20,PALE)
		var tip="红线锁定后横移，或提前绕到亮柱后。" if last_hit=="照夜穿云箭" else "预警时找箭隙，或迎着弹幕冲刺。"
		mid("换个首发面具，试试能否更快击破镜甲。" if win else "最后一击 · "+last_hit+"    /    "+tip,793,438,18,GOLD)
		mid("按 R 重新准备，可以更换首发面具。",793,484,17,PALE)
	else:
		label("引箭破甲",502,230,32,MINT,true)
		label("让镜柱挡在你和弓主之间，或把蝉蜕假身留在柱后。",502,276,20,WHITE)
		label("锁定时的面具会追加月弩攻击。破甲后换柱再引箭。",502,312,20,WHITE)
		for i in 2:
			var m=roster[i]
			var order=deck if i==0 else other_deck
			var y=375+i*54
			sprite(players[m],Vector2(526,y-7),3)
			label(("首发   " if not i else "后备   ")+MASKS[m],560,y,18,HUES[m],true)
			var names=[]
			for id in order: names.append(card_name(id))
			label(weapon(m).name+"    /    "+(" → ".join(names) if names else "无牌 · 基础技"),689,y,17,WHITE)
			label(post_shot.rules[m].name,560,y+19,14,HUES[m])
		button(Rect2(504,457,178,51),"换首发   Q","lead")
		if carry: mid("保留本局锻造、专精和牌序",884,490,18,GOLD,true)
		else: button(Rect2(696,457,382,51),"换为无牌起手   Tab" if with_cards else "换为蝉蜕 → 聚风   Tab","cards")
	draw_rect(Rect2(179,531,922,2),BLUE)
	mid("WASD 移动    ·    空格冲刺    ·    E 施法    ·    R 重置",466,590,18,PALE)
	button(Rect2(792,551,309,60),"再战一次   Enter" if finished else "挑战弓主   Enter","start",0,true)
