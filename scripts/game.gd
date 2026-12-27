extends "res://scripts/view.gd"

var sounds = {}
var channels = []
var channel = 0
var config = ConfigFile.new()
var accumulator = 0.0
const Checkpoint=preload("res://scripts/checkpoint.gd")
var save_path=""
var menu_press=false
var practice=null
var before_free={}

func _ready():
	prepare_view()
	if get_tree().current_scene==self:
		save_path="user://hunt-v1.dat"
		checkpoint=Checkpoint.read_state(save_path)
	config.load("user://moon.cfg")
	if not save_path.is_empty():
		load_records()
	sound_on=config.get_value("options","sound",true)
	shake_on=config.get_value("options","shake",true)
	subtle=config.get_value("options","subtle",false)==true
	guide=config.get_value("options","guide",true)==true
	trained=config.get_value("options","trained",false)==true
	best=config.get_value("records","best",0)
	best_win=config.get_value("records","win",false)
	if DisplayServer.get_name()!="headless":
		make_audio()
		sound_hook=emit_sound

func load_records():
	var previous=config.get_value("runs","last",{})
	var record=config.get_value("runs","daily",{})
	last_result=previous if Trial.valid_result(previous) else {}
	daily_best=record if Trial.valid_result(record) and record.day!=0 else {}
	ledger=Ledger.new()
	ledger.restore(config.get_value("runs","ledger",{}))
	for r in [last_result,daily_best]:
		if not r.is_empty(): ledger.collect(r)

func save_config():
	if save_path!="user://hunt-v1.dat": return
	config.set_value("options","sound",sound_on)
	config.set_value("options","shake",shake_on)
	config.set_value("options","subtle",subtle)
	config.set_value("options","guide",guide)
	config.set_value("options","trained",trained)
	config.set_value("records","best",best)
	config.set_value("records","win",best_win)
	config.set_value("runs","last",last_result)
	config.set_value("runs","daily",daily_best)
	config.set_value("runs","ledger",ledger.save())
	if config.save("user://moon.cfg")!=OK: save_failed=true

func save_boundary():
	if free_build.active: return
	if save_path.is_empty(): return
	var data={} if mode=="end" else Checkpoint.snapshot(self)
	if not save_failed and data==checkpoint: return
	save_failed=not Checkpoint.write_state(save_path,data)
	if mode=="end" or not save_failed: checkpoint=data

func title_actions():
	return ([] if checkpoint.is_empty() else ["restore"])+["pick","help","daily","ledger","code","free_open","settings"]

func make_audio():
	for i in 12:
		var player=AudioStreamPlayer.new()
		add_child(player)
		channels.append(player)
	var specs={"arrow":[880,260,0.09,0.45],"slash":[380,65,0.14,0.64],"zap":[940,110,0.11,0.35],
		"ember":[1160,96,0.16,0.54],"split":[480,1570,0.12,0.24],
		"frost":[1860,320,0.23,0.32],
		"weave":[410,1010,0.32,0.08],"pluck":[1540,198,0.21,0.16],
		"pursuit":[330,1130,0.19,0.14],"silk":[1250,175,0.22,0.18],
		"raise":[210,548,0.32,0.10],"thud":[155,37,0.28,0.29],"lantern":[600,1420,0.44,0.01],
		"gun":[123,31,0.18,0.61],"ready":[420,1200,0.23,0.02],"swap":[188,950,0.20,0.19],
		"crack":[1600,430,0.105,0.47],"dash":[240,100,0.18,0.78],"hurt":[230,38,0.22,0.32],
		"bell":[191,188,0.72,0.0],"warning":[332,115,0.44,0.08],"parry":[1720,625,0.21,0.16],"boom":[120,22,0.32,0.38],"click":[750,452,0.066,0.05]}
	for id in specs:
		var s=specs[id]
		var wav=AudioStreamWAV.new()
		wav.format=AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate=22050
		var frames=int(s[2]*wav.mix_rate)
		var raw=PackedByteArray()
		raw.resize(frames*2)
		var phase=0.0
		for j in frames:
			var t=float(j)/frames
			phase+=lerpf(s[0],s[1],t)*TAU/wav.mix_rate
			var vol=pow(1-t,2)*minf(t*55,1)
			var sample_value=lerpf(sin(phase),visual_rng.randf_range(-1,1),s[3])
			if id=="bell":
				var overtones=sin(phase*2.72)*0.52+sin(phase*4.13)*0.39+sin(phase*6.8)*0.19
				sample_value=sin(phase)*0.93+overtones*exp(-3*t)
			raw.encode_s16(j*2,int(8400*vol*sample_value))
		wav.data=raw
		sounds[id]=wav

func emit_sound(id):
	if not sound_on: return
	var ch=channels[channel]
	ch.stream=sounds[id]
	ch.volume_db=-7 if id in ["arrow","gun","zap","slash","crack","split"] else -3
	ch.pitch_scale=visual_rng.randf_range(0.96,1.04)
	ch.play()
	channel=(channel+1)%channels.size()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and mode=="fight":
		queued_card=false
		mode="pause"
		buttons.clear()
		manual=false
		queue_redraw()

func manual_input():
	return not menu_press and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)

func _process(dt):
	if practice!=null: return
	if mode not in ["pause","end"]: clock_time+=dt
	if mode=="fight":
		walking=Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
		cursor=get_local_mouse_position()
		manual=manual_input()
		if impact_time>0:
			impact_time-=dt
		else: accumulator+=minf(dt,0.1)
		while accumulator>=1.0/60 and mode=="fight" and impact_time<=0:
			step(1.0/60)
			accumulator-=1.0/60
		if free_build.active and mode!="fight": buttons.clear()
		if not free_build.active and not trained and guide and not trial_day and swaps>=2:
			trained=true
			save_config()
		if mode in ["reward","end"]: save_boundary()
		if mode=="end":
			if trial_day==0:
				best=maxi(best,kills)
				best_win=best_win or win
			save_config()
	queue_redraw()

func edit_card(id,right):
	if mode=="awaken":
		selected=-1 if right or id==selected else id
		return
	if right:
		selected=-1
		if deck.has(id):
			if bare_start() or deck.size()>2: deck.erase(id)
		elif deck.size()<4: deck.append(id)
	elif selected<0 and not deck.has(id) and deck.size()<4:
		deck.append(id)
	elif selected<0: selected=id
	else:
		var a=deck.find(selected)
		var b=deck.find(id)
		if a>=0: deck[a]=id
		if b>=0: deck[b]=selected
		selected=-1

func free_action(action,v):
	var f=free_build
	if action in ["free_open","free_retry"]:
		if mode=="title":
			before_free={"pair":pair.duplicate(),"variant":variant_index,"day":trial_day}
		elif mode!="free_result": return
		pair=Ledger.PAIRS[0].duplicate()
		variant_index=Book.BARE
		trial_day=0
		f.begin(self)
		begin_hunt(false,false,true)
		hunt_seed=int(f.rules.seed)
		road_flags=0
		reed_selected=true
		star_selected=true
		mode="free_menu"
		return
	if mode!="free_menu": return
	match action:
		"free_pair":
			if f.stage==0:
				pair=Ledger.PAIRS[(Ledger.PAIRS.find(pair)+1)%Ledger.PAIRS.size()].duplicate()
		"free_edit": f.edit=v
		"free_blade":
			if f.stage>0 and f.mains[f.edit]==THROW:
				f.returns[f.edit]=not f.returns[f.edit]
		"free_wind":
			if f.stage>0 and f.mains[f.edit]==WIND:
				f.wind[f.edit]=posmod(f.wind[f.edit]+v,3)
		"free_stat": f.adjust(absi(v)-1,signi(v))
		"free_main","free_link":
			var link=action=="free_link"
			var options=f.rules.links if link else f.rules.mains
			var id=f.links[f.edit] if link else f.mains[f.edit]
			f.select(f.edit,link,options[posmod(options.find(id)+v,options.size())])
		"free_start":
			f.apply(self)
			starting_pair=pair.duplicate()
			accumulator=0.0
			start_wave()
			if f.edit==1: exchange_decks()

func activate(action,v=0,right=false):
	if action=="free_leave": action="title"
	if action=="title" and free_build.active:
		blade.reset()
		wind_evo.reset()
		free_build.reset()
		pair=before_free.pair
		variant_index=before_free.variant
		trial_day=before_free.day
		before_free.clear()
		hand=0
	if action.begins_with("free_"):
		play_fx("click")
		buttons.clear()
		free_action(action,v)
		queue_redraw()
		return
	if action=="mirror_arena":
		if practice!=null or not mirror_available(): return
		practice=preload("res://scripts/mirror_arena.gd").new()
		add_child(practice)
		return
	if action in ["boss_practice","span_practice"]:
		if mode!="ledger" or practice!=null: return
		if action=="span_practice": practice=preload("res://scripts/span_practice.gd").new()
		else: practice=preload("res://scripts/boss_practice.gd").new()
		add_child(practice)
		return
	var solo_catalog=mode=="library" and action=="demo" and library_first>=0
	if solo_catalog: action="practice"
	if mode=="library" and action in ["sample","demo"] and practice==null:
		if action=="sample" and library_first in [-1,v]:
			library_first=-1 if library_first==v else v
			queue_redraw()
			return
		practice=preload("res://scripts/library_practice.gd").new()
		practice.cards=[THROW,ECHO] if action=="demo" else [library_first,v]
		library_first=-1
		add_child(practice)
		return
	if action=="review" and mode=="reward" and practice==null:
		if deck.is_empty(): return
		practice=preload("res://scripts/review_practice.gd").new()
		practice.turn=v
		add_child(practice)
		return
	if action=="practice" and practice==null:
		if mode=="pick" and pair.size()==2:
			practice=preload("res://scripts/opening_practice.gd").new()
		elif solo_catalog or mode=="reward" or (mode=="deck" and forge_mask()>=0):
			practice=preload("res://scripts/practice.gd").new()
			if solo_catalog:
				practice.catalog=true
				practice.choice=library_first
				library_first=-1
		else: return
		add_child(practice)
		return
	if action=="pick_reward":
		action="take"
		right=right or deck.size()<4
	play_fx("click")
	buttons.clear()
	match action:
		"quit": get_tree().quit()
		"library":
			library_first=-1
			if mode=="library": mode=library_from
			else:
				library_from=mode
				mode="library"
		"title","pick","settings","help","pause":
			queued_card=false
			if action=="pick" and mode!="replace": variant_index=Book.BARE
			if action=="title" or (action=="pick" and mode!="replace"):
				pending_day=0
				pending_ferry=true
				pending_glade=false
				rematch=false
				invite={}
			mode=action
			title_index=0
		"ledger":
			if mode=="end" and not trial_day: page=Ledger.slot(pair,queen)
			mode="ledger"
		"page":
			page=v
			copied_until=0
		"code":
			code_text=""
			mode="code"
		"paste":
			var pasted=Ledger.clean(DisplayServer.clipboard_get().left(40))
			code_text=pasted if not Ledger.decode(pasted).is_empty() else "?"
		"copy_code":
			var text=Ledger.encode(last_result if mode=="end" else ledger.records.get(page,{}))
			if not text.is_empty():
				DisplayServer.clipboard_set(text)
				copied_until=Time.get_ticks_msec()+1500
		"replay":
			if mode=="code":
				invite=Ledger.decode(code_text)
				if invite.is_empty(): return
			else:
				var r=ledger.records.get(page,{})
				invite=Ledger.decode(Ledger.encode(r))
				if invite.is_empty():
					invite={"pair":Ledger.PAIRS[int(page/2)].duplicate(),"queen":bool(page%2),"variant":Book.BARE}
			pair=invite.pair.duplicate()
			variant_index=invite.variant
			pending_ferry=invite.get("ferry",true)
			pending_glade=invite.get("glade",false)
			pending_day=0
			rematch=false
			mode="pick"
		"daily":
			invite={}
			pending_day=Trial.today()
			rematch=false
			mode="daily"
		"trial_pick":
			variant_index=0
			mode="pick"
		"redraft":
			pending_day=trial_day
			pending_ferry=ferry_enabled
			pending_glade=glade_selected
			rematch=true
			pair=starting_pair.duplicate()
			variant_index=starting_variant
			mode="pick"
		"compare":
			if not prior_result.is_empty(): comparing=not comparing
		"restore":
			comparing=false
			if not Checkpoint.restore(self,checkpoint):
				checkpoint={}
				mode="title"
				title_index=0
		"reverse":
			pair.reverse()
			if mode=="deck":
				hand=1-hand
				if hand: exchange_decks()
				selected=-1
		"edit_mask":
			if mode not in ["reward","deck","awaken"]: return
			exchange_decks()
			selected=-1
			preview_slot=3
			save_boundary()
		"variant": variant_index=(variant_index+1)%variant_count()
		"first_road":
			if mode=="pick" and not pending_day:
				var forest=not pending_ferry and not pending_glade
				pending_ferry=pending_glade
				pending_glade=forest
		"mask":
			if pair.has(v): pair.erase(v)
			else:
				if pair.size()==2: pair.pop_back()
				pair.append(v)
		"go","retry","replace":
			if mode=="pick" and pair.size()!=2: return
			if mode=="pick" and not checkpoint.is_empty():
				mode="replace"
				return
			if mode=="end" and starting_pair.size()==2:
				pair=starting_pair.duplicate()
				variant_index=starting_variant
			if pair.size()==2:
				accumulator=0.0
				if mode in ["pick","replace"]: trial_day=pending_day
				comparing=false
				if not invite.is_empty():
					hunt_seed=invite.get("seed",randi())
					queen=invite.queen
					road_flags=invite.get("roads",ALL_ROADS)
					bell_enabled=invite.get("bells",true)
					shell_enabled=invite.get("shell",true)
					thief_enabled=invite.get("thief",true)
					valve_enabled=invite.get("valve",true)
					cave_selected=invite.get("cave",false)
					reed_selected=invite.get("reed",false)
					star_selected=invite.get("star",false)
					wire_selected=invite.get("wire",false)
					brute_enabled=invite.get("brute",true)
					burrow_enabled=invite.get("burrow",true)
					coil_enabled=invite.get("coil",true)
					lamp_enabled=invite.get("lamp",true)
					wisp_enabled=invite.get("wisp",true)
					glint_enabled=invite.get("glint",true)
					ferry_enabled=pending_ferry
					glade_selected=pending_glade
					weighted_draft=invite.get("weighted",true)
					pool_size=CARDS.size()
					begin_hunt(true)
					invite={}
				else:
					if rematch:
						ferry_enabled=pending_ferry
						glade_selected=pending_glade
					begin_hunt(action=="retry" or rematch,pending_ferry,pending_glade)
				rematch=false
				save_boundary()
		"resume": mode="fight"
		"sound":
			sound_on=not sound_on
			save_config()
		"shake":
			shake_on=not shake_on
			save_config()
		"subtle":
			subtle=not subtle
			save_config()
		"guide":
			guide=not guide or trained
			trained=false
			save_config()
		"fullscreen":
			var full=DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
		"take","skip":
			preview_choice=-1
			if action=="take":
				collection.append(choices[v])
				if right: deck=order_with_card(collection.size()-1)
			mode="awaken" if wave>=2 and awake<0 and not collection.is_empty() else "deck"
			if forge_mask()>=0:
				for m in pair: forge_choices()[m]=forms[m] if wave==3 and forms[m] else 1
			preview_slot=3
			selected=-1
		"forge":
			if mode!="deck" or forge_mask()<0 or v not in [1,2]: return
			forge_choices()[forge_mask()]=v
			play_fx("ready")
			save_boundary()
		"preview_slot": preview_slot=v
		"confirm_awake":
			if mode=="awaken" and selected>=0 and selected<collection.size():
				awake=selected
				mode="deck"
				selected=-1
				play_fx("ready")
		"card": edit_card(v,right)
		"destination":
			if mode=="deck" and road_option():
				if wave==1:
					if reed_selected:
						reed_selected=false
						road_flags|=1
					elif cave_selected:
						cave_selected=false
						reed_selected=true
					elif road_flags&1: road_flags&=~1
					else: cave_selected=true
				elif wave==2:
					if star_selected:
						star_selected=false
						road_flags|=Outpost.FLAG
					elif road_flags&Outpost.FLAG: road_flags&=~Outpost.FLAG
					else: star_selected=true
				elif wave==3:
					if wire_selected:
						wire_selected=false
						road_flags|=2
					elif road_flags&2: road_flags&=~2
					else: wire_selected=true
				play_fx("ready")
				save_boundary()
			elif mode=="deck" and wave==4 and trial_day==0:
				queen=not queen
				save_boundary()
		"fork":
			if mode=="deck" and wave==2 and hp>=2 and not collection.is_empty() and not hunt.route:
				mode="fork"
				route_focus=1
				copy_focus=awake
		"choose_route": route_focus=v
		"choose_copy": copy_focus=v
		"back_deck": mode="deck"
		"challenge":
			if mode!="fork" or wave!=2 or hp<2 or hunt.route or copy_focus<0 or copy_focus>=collection.size(): return
			hunt.route=route_focus
			hunt.source=copy_focus
			hp-=1
			selected=-1
			start_wave()
			save_boundary()
		"continue":
			selected=-1
			start_wave()
			save_boundary()
	if mode in ["deck","awaken"] and action in ["take","skip","reverse","card","confirm_awake"]:
		save_boundary()
	queue_redraw()

func _input(event):
	if practice!=null:
		practice.handle(event)
		return
	# A press that starts on a menu must not aim the first shot at the button.
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		menu_press=event.pressed and mode!="fight"
	if event is InputEventMouseMotion:
		if mode!="library": preview_choice=-1
		hover=event.position
		if mode=="title":
			var actions=title_actions()
			for b in buttons:
				if b[0].has_point(hover) and b[1] in actions: title_index=actions.find(b[1])
	if event is InputEventMouseButton and event.pressed:
		var right=event.button_index==MOUSE_BUTTON_RIGHT
		if not right and event.button_index!=MOUSE_BUTTON_LEFT: return
		if mode=="fight" and right:
			cursor=event.position
			manual=manual_input()
			request_card()
			return
		for b in buttons:
			if b[0].has_point(event.position) and (not right or b[1] in ["card","take","pick_reward"]):
				activate(b[1],b[2],right)
				return
	if not event is InputEventKey or not event.pressed or event.echo: return
	var k=event.keycode
	if k==KEY_KP_ENTER: k=KEY_ENTER
	if k>=KEY_KP_0 and k<=KEY_KP_9: k=KEY_0+(k-KEY_KP_0)
	if mode=="free_menu":
		if k>=KEY_1 and k<=KEY_4: activate("free_stat",(k-KEY_1+1)*(-1 if event.shift_pressed else 1))
		if k in [KEY_A,KEY_D]: activate("free_main",-1 if k==KEY_A else 1)
		if k in [KEY_W,KEY_S]: activate("free_link",-1 if k==KEY_W else 1)
		if k==KEY_TAB: activate("free_pair")
		if k==KEY_Q: activate("free_edit",1-free_build.edit)
		if k==KEY_F:
			var f=free_build
			activate("free_blade" if f.mains[f.edit]==THROW else "free_wind",-1 if event.shift_pressed else 1)
		if k==KEY_ENTER: activate("free_start")
		if k==KEY_ESCAPE: activate("title")
		return
	if mode=="free_result":
		if k==KEY_R: activate("free_retry")
		if k==KEY_ESCAPE: activate("title")
		return
	if mode=="code":
		if k==KEY_ESCAPE: activate("ledger")
		elif k==KEY_ENTER: activate("replay")
		elif k==KEY_V and event.ctrl_pressed: activate("paste")
		elif k==KEY_BACKSPACE and not code_text.is_empty(): code_text=code_text.left(-1)
		elif k==KEY_DELETE: code_text=""
		elif k>=KEY_0 and k<=KEY_Z and Ledger.LETTERS.contains(String.chr(k)):
			if code_text=="?" or code_text.length()>=Ledger.MAX_LENGTH or not Ledger.decode(code_text).is_empty(): code_text=""
			code_text+=String.chr(k)
		return
	if mode in ["deck","awaken","reward"] and k==KEY_E:
		activate("edit_mask")
		return
	if mode in ["deck","awaken"] and k>=KEY_1 and k<=KEY_7:
		var order=deck+reserve_cards()
		var ix=k-KEY_1
		if ix<order.size():
			hover=Vector2(-1,-1)
			activate("card",order[ix],event.shift_pressed)
		return
	if k==KEY_F11: activate("fullscreen")
	if k==KEY_H and mirror_available():
		activate("mirror_arena")
		return
	if k==KEY_M: activate("sound")
	if k==KEY_T and mode in ["pause","end"]:
		activate("title")
		return
	if k==KEY_C and not free_build.active and mode in ["help","pick","pause","reward","deck","awaken","library"]:
		activate("library")
		return
	if k==KEY_ESCAPE:
		match mode:
			"fight": activate("pause")
			"pause": activate("resume")
			"pick","help","settings","end","daily","ledger": activate("title")
			"library": activate("library")
			"replace": activate("pick")
			"fork": activate("back_deck")
			"deck","awaken": selected=-1
		return
	match mode:
		"title":
			var actions=title_actions()
			if k==KEY_DOWN or k==KEY_UP: title_index=posmod(title_index+(1 if k==KEY_DOWN else -1),actions.size())
			if k==KEY_ENTER: activate(actions[title_index])
			if k==KEY_P: activate("free_open")
			if k==KEY_D: activate("daily")
			if k==KEY_B: activate("ledger")
			if k==KEY_J: activate("code")
		"ledger":
			if k in [KEY_LEFT,KEY_RIGHT]: activate("page",page^1)
			if k in [KEY_UP,KEY_DOWN]: activate("page",posmod(page+(2 if k==KEY_DOWN else -2),12))
			if k==KEY_V: activate("boss_practice")
			if k==KEY_T: activate("span_practice")
			if k==KEY_J: activate("code")
			if k==KEY_ENTER: activate("replay")
			if k==KEY_C: activate("copy_code")
		"daily":
			if k==KEY_ENTER: activate("trial_pick")
		"replace":
			if k==KEY_Y: activate("replace")
			if k==KEY_N: activate("title")
		"help":
			if k==KEY_ENTER: activate("pick")
		"library":
			if k==KEY_V: activate("demo")
		"settings":
			if k>=KEY_1 and k<=KEY_5: activate(["sound","shake","fullscreen","subtle","guide"][k-KEY_1])
			if k==KEY_ENTER: activate("title")
		"pick":
			if k==KEY_V: activate("practice")
			if k==KEY_G and not pending_day: activate("first_road")
			if k==KEY_TAB and pair.size()==2: activate("variant")
			if k==KEY_Q and pair.size()==2: activate("reverse")
			if k>=KEY_1 and k<=KEY_4: activate("mask",k-KEY_1)
			if k==KEY_ENTER and pair.size()==2: activate("go")
		"fight":
			if k==KEY_SPACE: do_dash()
			if k==KEY_Q: switch_mask()
			if k==KEY_E:
				cursor=get_local_mouse_position()
				manual=manual_input()
				request_card()
		"reward":
			if k==KEY_V: activate("practice")
			if k==KEY_R: activate("review",review_turn())
			var choice=focused_choice()
			if k in [KEY_LEFT,KEY_RIGHT]:
				var direction=1 if k==KEY_RIGHT else -1
				if choice<0: preview_choice=0 if direction==1 else choices.size()-1
				else: preview_choice=posmod(choice+direction,choices.size())
				hover=Vector2(-1,-1)
			var pick_action="take" if event.ctrl_pressed else "pick_reward"
			if k==KEY_ENTER and choice>=0: activate(pick_action,choice,event.shift_pressed)
			if k==KEY_0: activate("skip")
			if k>=KEY_1 and k<=KEY_3: activate(pick_action,k-KEY_1,event.shift_pressed)
			if k==KEY_TAB: preview_slot=(draft_slot()+1)%mini(4,deck.size()+1)
		"awaken":
			if k==KEY_ENTER: activate("confirm_awake")
		"deck":
			if k==KEY_V and forge_mask()>=0: activate("practice")
			if k in [KEY_LEFT,KEY_RIGHT]: activate("forge",1 if k==KEY_LEFT else 2)
			if k==KEY_TAB: activate("reverse")
			if k==KEY_G: activate("destination")
			if k==KEY_F: activate("fork")
			if k==KEY_ENTER: activate("continue")
		"fork":
			if k in [KEY_LEFT,KEY_RIGHT,KEY_TAB]: activate("choose_route",3-route_focus)
			if k>=KEY_1 and k<KEY_1+collection.size(): activate("choose_copy",(deck+reserve_cards())[k-KEY_1])
			if k==KEY_ENTER: activate("challenge")
		"pause":
			if k==KEY_ENTER: activate("resume")
		"end":
			if k==KEY_ENTER: activate("daily" if trial_day else "go")
			if k==KEY_R: activate("retry")
			if k==KEY_TAB: activate("redraft")
			if k==KEY_V: activate("compare")
			if k==KEY_B: activate("ledger")
			if k==KEY_C: activate("copy_code")
