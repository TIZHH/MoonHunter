extends SceneTree

var game
var failures=0

func _initialize():
	call_deferred("run")

func press(key):
	var event=InputEventKey.new()
	event.pressed=true
	event.keycode=key
	game._input(event)

func check(ok,msg):
	if not ok:
		failures+=1
		printerr("FAIL ",msg)

func run():
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.sound_on=false
	game.pair=[game.CROW,game.FOX]
	game.hunt_seed=16
	game.begin_hunt(true)
	game.collection=[game.ECHO,game.SILK,game.SHADE,game.FUSE]
	game.deck=[0,1,2,3]
	game.other_deck=[3,1]
	game.finish_wave()
	game.choices=[game.WIND,game.ICE,game.FIRE]
	game.preview_choice=0
	game.preview_slot=1
	var before=game.Checkpoint.snapshot(game).duplicate(true)
	press(KEY_V)
	var p=game.practice
	p.set_process(false)
	press(KEY_TAB)
	check(p.deck==[0,1,4,3] and p.other_deck==[3,1],"full deck replacement")
	press(KEY_T)
	check(p.deck==[4] and p.next_card()==game.WIND and p.waiting,"single card")
	var shots=p.shots.duplicate(true)
	check(p.wind_counter.preview(p).size()==3,"ready wind volley")
	press(KEY_E)
	check(p.wind_counter.preview(p).is_empty(),"wind consumed volley")
	press(KEY_Q)
	check(p.current()==game.FOX and p.next_card()==game.WIND,"same candidate after Q")
	press(KEY_TAB)
	check(p.current()==game.FOX and p.deck.is_empty() and p.other_deck.is_empty(),"same mask without cards")
	check(p.shots==shots and p.waiting,"identical bare volley")
	press(KEY_TAB)
	check(p.current()==game.FOX and p.next_card()==game.WIND,"restore candidate on partner")
	press(KEY_RIGHT)
	check(p.current()==game.FOX and p.next_card()==game.ICE and p.shots==shots,"ice comparison")
	press(KEY_R)
	check(p.shots==shots,"reset without extra bullets")
	press(KEY_T)
	check(p.deck==[0,1,4,3] and p.other_deck==[3,1] and p.collection[4]==game.ICE,"restore slot and reserve")
	press(KEY_ESCAPE)
	check(game.practice==null and game.Checkpoint.snapshot(game)==before,"run unchanged")
	check(game.preview_choice==1 and game.preview_slot==2,"retain preview")
	press(KEY_C)
	game.activate("sample",game.WIND)
	press(KEY_V)
	p=game.practice
	p.set_process(false)
	for i in game.CARDS.size():
		check(p.catalog and p.deck==[0] and p.next_card()==i,"all ten solo lessons")
		press(KEY_Q)
		press(KEY_E)
		check(p.borrowed.left==0,"catalog isolates card from loan")
		var m=p.current()
		press(KEY_TAB)
		check(p.deck.is_empty() and p.other_deck.is_empty() and p.current()==m,"same bare mask")
		press(KEY_RIGHT)
	press(KEY_ESCAPE)
	press(KEY_ESCAPE)
	check(game.mode=="reward" and game.Checkpoint.snapshot(game)==before,"catalog leaves draft untouched")
	print("solo practice failures: ",failures)
	quit(1 if failures else 0)
