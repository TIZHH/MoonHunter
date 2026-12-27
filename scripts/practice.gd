extends "res://scripts/view.gd"

# Independent combat state. Never loads a profile, advances the hunt or picks a reward.
var choice=0
var insert_at=0
var remainder=0.0
var waiting=true
var live_fire=false
var hits_taken=0
var traps_fired=0
var blocked=0
var forge_id=-1
var forge_choice=1
var reversed=false
var compare_base=false

func _ready():
	prepare_view()
	guide=false
	var game=get_parent()
	sound_hook=game.sound_hook
	shake_on=game.shake_on
	subtle=game.subtle
	configure(game)
	restart()

func configure(game):
	if game.mode=="deck":
		forge_id=game.forge_mask()
		forge_choice=game.forge_choices()[forge_id]
	else:
		choice=maxi(0,game.focused_choice())
		insert_at=game.draft_slot()

func equip(game):
	masteries=game.masteries.duplicate()
	forms=game.forms.duplicate()
	power=game.power
	awake=game.awake
	collection=game.collection.duplicate()
	deck=game.deck.duplicate()
	if forge_id>=0:
		if game.wave==3: masteries[forge_id]=forge_choice
		else: forms[forge_id]=forge_choice
	elif not compare_base:
		if deck.size()==4: deck.remove_at(insert_at)
		deck.insert(insert_at,collection.size())
		collection.append(game.choices[choice])
	power=game.build_power(game.wave,deck,collection)

func training_spots():
	return [Vector2(115,-45),Vector2(155,12),Vector2(217,63),Vector2(285,0),Vector2(-170,0),Vector2(-240,60),Vector2(0,175)]

func training_pair(game):
	return [game.current(),game.pair[1-game.hand]] if game.mode in ["deck","reward"] else game.pair.duplicate()

func restart():
	var game=get_parent()
	pair=training_pair(game)
	if reversed and forge_id<0: pair.reverse()
	hunt_seed=731
	begin_hunt(true)
	equip(game)
	if game.mode in ["reward","deck"]:
		starting_variant=game.starting_variant
		other_deck=game.other_deck.duplicate()
		other_power=game.build_power(game.wave,other_deck,collection)
		if reversed: exchange_decks()
	enemies.clear()
	var spots=training_spots()
	if live_fire: spots=[Vector2(-235,0),Vector2(235,0),Vector2(0,-227),Vector2(90,196)]
	for i in spots.size():
		var kind=(1 if i==3 else 2) if live_fire else 3
		var dummy=spawn(kind,CENTER+spots[i])
		dummy.hp=2000
		dummy.maxhp=dummy.hp
		dummy.speed=0
		dummy.erase("slam")
		if live_fire: dummy.cd=0.12 if kind==2 else 0.72
	next_spawn=100
	hits_taken=0
	traps_fired=0
	blocked=0
	waiting=not live_fire
	remainder=0
	attack_cd=0.25

func direct_wave(_dt):
	pass

func hurt(source,_towards=Vector2.ZERO):
	if live_fire and invul<=0:
		hits_taken+=1
		invul=hunter.hurt_invulnerability
		fx("note",hero,RED,0.52,0,Vector2.ZERO,0,0,"中招 · "+source)

func intercept_decoy(z,start,finish):
	if not super.intercept_decoy(z,start,finish): return false
	blocked+=1
	return true

func burst_decoy(z):
	traps_fired+=1
	super.burst_decoy(z)

func finish_wave():
	restart()

func handle(event):
	if event is InputEventMouseMotion: hover=event.position
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_RIGHT: cast_next()
		if event.button_index==MOUSE_BUTTON_LEFT:
			if Rect2(1075,10,181,46).has_point(event.position): leave()
			elif Rect2(24,10,146,46).has_point(event.position): restart()
	if not event is InputEventKey or not event.pressed or event.echo: return
	match event.keycode:
		KEY_ESCAPE,KEY_V: leave()
		KEY_R: restart()
		KEY_F:
			live_fire=not live_fire
			restart()
		KEY_E: cast_next()
		KEY_Q:
			switch_mask()
			if waiting: mask_cd=0
		KEY_SPACE:
			if not waiting: do_dash()
		KEY_TAB:
			if forge_id>=0: reversed=not reversed
			elif get_parent().deck.is_empty(): compare_base=not compare_base
			else: insert_at=(insert_at+1)%mini(4,get_parent().deck.size()+1)
			restart()
		KEY_LEFT,KEY_RIGHT,KEY_1,KEY_2,KEY_3:
			if forge_id>=0:
				if event.keycode==KEY_3: return
				forge_choice=1 if event.keycode in [KEY_LEFT,KEY_1] else 2
			elif event.keycode in [KEY_LEFT,KEY_RIGHT]:
				choice=posmod(choice+(1 if event.keycode==KEY_RIGHT else -1),3)
			else: choice=event.keycode-KEY_1
			compare_base=false
			restart()

func cast_next():
	waiting=false
	cursor=get_local_mouse_position()
	manual=Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	request_card()

func save_preview(game):
	if game.mode=="reward":
		game.preview_choice=choice
		game.preview_slot=insert_at

func leave():
	var game=get_parent()
	save_preview(game)
	game.practice=null
	game.buttons.clear()
	game.queue_redraw()
	hide()
	set_process(false)
	queue_free()

func _process(dt):
	if not get_window().has_focus(): return
	clock_time+=dt
	walking=Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	cursor=get_local_mouse_position()
	manual=Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if waiting: choose_aim()
	elif impact_time>0: impact_time-=dt
	else:
		remainder+=minf(dt,0.1)
		while remainder>=1.0/60 and not waiting:
			remainder-=1.0/60
			step(1.0/60)
	queue_redraw()

func draw_training_header(toggle):
	button(Rect2(1075,10,181,46),"返回锻造   Esc" if forge_id>=0 else "返回选牌   Esc","back")
	if forge_id>=0:
		var style=Armory.styles[forge_choice]
		mid("试锻   "+weapon(forge_id).name+" · "+style+("式专精" if masteries[forge_id] else "式首击")+Armory.openers[forge_id][style].title+"    /    ← → 换武器    Tab 换首发    /    "+toggle,640,26,17,GOLD,true)
	elif get_parent().deck.is_empty():
		var name_text=CARDS[get_parent().choices[choice]]
		var hint="无牌    /    Tab 装上"+name_text if compare_base else "装入"+name_text+"    /    Tab 试无牌"
		mid(hint+"    /    ← → 换牌    /    "+toggle,640,26,18,GOLD,true)
	else:
		mid("试招   "+str(choice+1)+" · "+CARDS[collection.back()]+"     /     ← → 换牌     Tab 换位     /     "+toggle,640,26,19,GOLD,true)
	var names=PackedStringArray()
	for i in deck.size():
		var name_text=card_name(deck[i])
		if forge_id>=0:
			var upcoming=current()
			if not opener_name(upcoming,collection[deck[i]]).is_empty(): name_text="★"+name_text
		elif i==insert_at and hand==0: name_text="【"+name_text+"】"
		names.append(("▶ " if slot==i else "")+name_text)
	mid("无牌  /  "+Book.technique(current(),-1).name if deck.is_empty() else "    →    ".join(names),640,53,18,WHITE,true)

func coaching():
	return ""

func draw_hud(slam_left=0.0):
	super.draw_hud(slam_left)
	draw_rect(Rect2(0,0,1280,66),INK)
	button(Rect2(24,10,146,46),"重试   R","reset")
	draw_training_header("F 回木桩" if live_fire else "F 练弹反与诱敌")
	if live_fire:
		var stats="弹反 %d    吸弹 %d    引爆 %d    中招 %d"%[parries,blocked,traps_fired,hits_taken]
		draw_rect(Rect2(430,610,420,32),Color("080e20ed"))
		mid(stats,640,633,17,MINT,true)
	if announcement<=0 and deck.is_empty():
		mid("E  "+Book.technique(current(),-1).name+" · "+Book.techniques.base_tips[current()]+"     /     Q 切换面具",640,105,18,MINT,true)
	elif announcement<=0:
		var c=collection[deck[slot]]
		var msg=("按 E   " if card_cd<=0 else "下一招   ")+CARDS[c]+" · "+TIPS[c]
		var shadow=pending_pincer()
		if shadow!=null: msg="朝敌人走出蓝圈或冲刺    /    "+pincer_skills(shadow)+" 从两头夹击"
		elif live_decoy()!=null and post_ready: msg="现在按空格    /    引爆假身，同时穿柱发动"+SURGE_NAMES[current()]
		elif live_decoy()!=null: msg="空格引爆假身，或等它消失，把吸来的弹留给下一招"
		elif saved_rounds()>0: msg="假身已存弹    /    "+("按住左键瞄准，让敌人排成一线再按 E" if Book.techniques.styles[c]=="贯" else "下一次 E 会从假身原位向四周散射")
		elif post_ready: msg="空格   "+post_hint+"    /    换"+MASKS[pair[1-hand]]+"冲刺可发动"+SURGE_NAMES[pair[1-hand]]
		elif live_fire and current()==FOX and card_cd<=0: msg="等红弹亮起金圈，再按 E 让赤狐弹反"
		elif thread_corner!=null: msg="走远按 E 定下第二点" if thread_anchor==null else "横向移动围成三角    /    按 E 收网，网内每个目标受击一次"
		elif dash_primed and c==SILK: msg="先按空格冲刺留下青点    /    走远后再用牵丝"
		elif previous_card==THROW and c==FUSE: msg="按住左键瞄准另一端的敌人    /    E 点火，引信爆炸时沿线炸回金环"
		elif next_bonus_kind() in ["crossfire","recall"]: msg=Book.links.drills[next_bonus_kind()]
		elif previous_card>=0: msg+="     +     "+CARDS[previous_card]+"让这招"+Book.link(previous_card).hint
		var lesson=coaching()
		if not lesson.is_empty(): msg=lesson
		var y=589 if hero.y<156 else 106
		draw_rect(Rect2(232,y-26,816,38),Color("080e20dc"))
		mid(msg,640,y,18,MINT,true)
