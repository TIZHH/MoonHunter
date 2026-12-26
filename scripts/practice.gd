extends "res://scripts/view.gd"

# Independent combat state. Never loads a profile, advances the hunt or picks a reward.
var choice=0
var insert_at=0
var remainder=0.0
var waiting=true

func _ready():
	prepare_view()
	guide=false
	var game=get_parent()
	sound_hook=game.sound_hook
	shake_on=game.shake_on
	subtle=game.subtle
	choice=maxi(0,game.focused_choice())
	insert_at=game.draft_slot()
	restart()

func restart():
	var game=get_parent()
	pair=game.pair.duplicate()
	hunt_seed=731
	begin_hunt(true)
	forms=game.forms.duplicate()
	power=game.power
	awake=game.awake
	collection=game.collection.duplicate()
	deck=game.deck.duplicate()
	if deck.size()==4: deck.remove_at(insert_at)
	deck.insert(insert_at,collection.size())
	collection.append(game.choices[choice])
	enemies.clear()
	for offset in [Vector2(115,-45),Vector2(155,12),Vector2(217,63),Vector2(285,0),Vector2(-170,0),Vector2(-240,60),Vector2(0,175)]:
		var dummy=spawn(3,CENTER+offset)
		dummy.hp=2000
		dummy.maxhp=dummy.hp
		dummy.speed=0
		dummy.erase("slam")
	next_spawn=100
	waiting=true
	remainder=0

func direct_wave(_dt):
	pass

func hurt(_source,_towards=Vector2.ZERO):
	pass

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
		KEY_Q: cast_next()
		KEY_SPACE:
			if not waiting: do_dash()
		KEY_TAB:
			insert_at=(insert_at+1)%deck.size()
			restart()
		KEY_LEFT,KEY_RIGHT,KEY_1,KEY_2,KEY_3:
			if event.keycode in [KEY_LEFT,KEY_RIGHT]:
				choice=posmod(choice+(1 if event.keycode==KEY_RIGHT else -1),3)
			else: choice=event.keycode-KEY_1
			restart()

func cast_next():
	waiting=false
	cursor=get_local_mouse_position()
	manual=Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	request_swap()

func leave():
	var game=get_parent()
	game.preview_choice=choice
	game.preview_slot=insert_at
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

func draw_hud(slam_left=0.0):
	super.draw_hud(slam_left)
	draw_rect(Rect2(0,0,1280,66),INK)
	button(Rect2(24,10,146,46),"重试   R","reset")
	button(Rect2(1075,10,181,46),"返回选牌   Esc","back")
	mid("试招   "+str(choice+1)+" · "+CARDS[collection.back()]+"     /     ← → 换牌     Tab 换位     /     不消耗奖励",640,26,19,GOLD,true)
	var names=PackedStringArray()
	for i in deck.size():
		var name_text=card_name(deck[i])
		if i==insert_at: name_text="【"+name_text+"】"
		names.append(("▶ " if slot==i else "")+name_text)
	mid("    →    ".join(names),640,53,18,WHITE,true)
	if announcement<=0:
		var c=collection[deck[slot]]
		var msg="按 Q   "+CARDS[c]+" · "+TIPS[c]
		if previous_card>=0: msg+="     +     "+CARDS[previous_card]+"让这招"+Book.link(previous_card).hint
		var y=589 if hero.y<156 else 106
		draw_rect(Rect2(232,y-26,816,38),Color("080e20dc"))
		mid(msg,640,y,18,MINT,true)
