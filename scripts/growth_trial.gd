extends "res://scripts/growth_range.gd"

const DT=1.0/60.0
var trial_art=preload("res://scripts/growth_trial_art.gd").new()
var residue=0.0
var ui_pressed=false

func _ready():
	prepare_view()

func open(host,choice,apply_card,practice=Lesson.NONE):
	residue=0.0
	hover=Vector2(-1,-1)
	buttons.clear()
	subtle=host.subtle
	guide=host.guide
	shake_on=host.shake_on

	# Pitch variation shares audio channels, never the hunt's random stream.
	sound_hook=host.emit_sound.bind(visual_rng) if host.sound_hook.is_valid() else Callable()
	setup(host,choice,apply_card,practice)
	show()
	queue_redraw()

func advance(dt):
	if not get_window().has_focus() and DisplayServer.get_name()!="headless" and get_tree().current_scene==get_parent(): return
	if practice_finished():
		queue_redraw()
		return
	clock_time+=dt
	walking=Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	cursor=get_local_mouse_position()
	manual=not ui_pressed and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if impact_time>0:
		impact_time-=dt
	else:
		residue+=minf(dt,0.1)
	while residue>=DT and impact_time<=0:
		residue-=DT
		step(DT)
	queue_redraw()

func _show_shape(mask,id):
	if not showcase or mask not in pair or not growth.is_shape(id): return
	open(get_parent(),[mask,id],true)

func _practice(next=false):
	if next:
		match lesson:
			Lesson.SWAP: lesson=Lesson.HAMMER
			Lesson.HAMMER: lesson=Lesson.PINCER
			Lesson.PINCER: lesson=Lesson.CROSSFIRE
			Lesson.CROSSFIRE: lesson=Lesson.CLASH
			Lesson.CLASH: lesson=Lesson.SWAP
	residue=0.0
	buttons.clear()
	restarts+=1
	_restart_range()
	queue_redraw()

func handle(event):
	if event is InputEventMouseMotion: hover=event.position
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT:
			ui_pressed=false
			if event.pressed:
				for button_info in buttons:
					if not button_info[0].has_point(event.position): continue
					ui_pressed=true
					if button_info[1]=="trial_leave": return true
					if button_info[1]=="trial_swap" and not practice_finished(): switch_mask()
					if button_info[1]=="trial_reset": _practice()
					if button_info[1]=="trial_lesson": _practice(true)
					if button_info[1]=="trial_toggle": open(get_parent(),offer,not enhanced)
					if button_info[1]=="trial_shape": _show_shape(offer[0],button_info[2])
					return false
		elif event.pressed and event.button_index==MOUSE_BUTTON_RIGHT and not practice_finished():
			cursor=event.position
			request_card()
		return false
	if not event is InputEventKey or not event.pressed or event.echo: return false
	if practice_finished() and event.keycode in [KEY_Q,KEY_E,KEY_SPACE]: return false
	match event.keycode:
		KEY_ESCAPE,KEY_V: return true
		KEY_R:
			if lesson!=Lesson.NONE: _practice()
			else: open(get_parent(),offer,enhanced)
		KEY_TAB:
			if king_drill or duet_drill or reaver_drill: return false
			if lesson!=Lesson.NONE: _practice(true)
			else: open(get_parent(),offer,not enhanced)
		KEY_LEFT,KEY_RIGHT:
			if showcase:
				var i=growth.SHAPES.find(offer[1])
				var offset=1 if event.keycode==KEY_RIGHT else -1
				_show_shape(offer[0],growth.SHAPES[posmod(i+offset,growth.SHAPES.size())])
		KEY_Q:
			if showcase: _show_shape(pair[1-hand],offer[1])
			else: switch_mask()
		KEY_E:
			cursor=get_local_mouse_position()
			request_card()
		KEY_SPACE: do_dash()
	return false

func draw_hud(_slam_left=0.0):
	if hammer_drill or crossfire_drill or clash_drill: night_art.loot(self)
	trial_art.hud(self)
