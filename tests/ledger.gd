extends SceneTree
const L=preload("res://scripts/ledger.gd")
var g
var errors=0
func _initialize():
	call_deferred("run")

func key(k):
	var e=InputEventKey.new()
	e.keycode=k
	e.pressed=true
	g._input(e)

func check(ok,note):
	if not ok:
		errors+=1
		printerr("FAIL ",note)

func snap(id):
	if DisplayServer.get_name()=="headless": return
	g.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.build/ledger_"+id+".png")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	await snap("title")
	key(KEY_B)
	key(KEY_UP)
	key(KEY_RIGHT)
	check(g.page==11 and g.mode=="ledger","page wrap")
	key(KEY_ENTER)
	key(KEY_ENTER)
	check(g.queen and g.pair==[2,3] and g.mode=="fight","launch empty hunt")
	g.hp=0
	g.step(1.0/60)
	check(g.ledger.records.is_empty() and L.decode(L.encode(g.last_result)).queen,"failure gives code only")
	var count=0
	var offers=[]
	for i in 12:
		for rev in 2:
			for v in 3:
				g.trial_day=0
				g.pair=L.PAIRS[int(i/2)].duplicate()
				if rev: g.pair.reverse()
				g.variant_index=v
				g.begin_hunt()
				g.queen=bool(i%2)
				g.hunt_seed=[0,9261782,4294967295][v]
				g.start_wave()
				offers.clear()
				for j in 4:
					g.finish_wave()
					offers.append(g.choices.duplicate())
					g.activate("take",1,v!=2)
					if j==1:
						g.activate("card",1)
						g.activate("confirm_awake")
					if j==3: g.activate("reverse")
					g.activate("continue")
				g.survived=149.44-v
				g.damage(g.boss,99999)
				g.step(1.0/60)
				var r=g.last_result
				var code=L.encode(r)
				var a=L.decode(code.to_lower())
				check(g.Trial.valid_result(r) and a.seed==g.hunt_seed and a.pair==g.starting_pair and a.variant==v and a.queen==g.queen,"roundtrip "+code)
				var bad=code.left(-1)+("2" if not code.ends_with("2") else "3")
				check(L.decode(bad).is_empty(),"wrong check digit")
				count+=1
	print("codes: ",count," example=",L.encode(g.last_result))
	check(g.ledger.records.size()==12 and g.ledger.duo.size()==12 and g.ledger.elite.is_empty(),"all slots")
	await snap("win")
	key(KEY_B)
	check(g.page==11 and g.ledger.records[11].time==g.last_result.time,"fastest")
	await snap("book")
	key(KEY_J)
	for c in L.encode(g.last_result): key(c.unicode_at(0))
	check(g.mode=="code" and L.decode(g.code_text).seed==g.hunt_seed,"type code")
	await snap("code")
	key(KEY_BACKSPACE)
	key(KEY_ENTER)
	check(g.mode=="code","incomplete")
	key(KEY_ESCAPE)
	key(KEY_ENTER)
	g.checkpoint={"wave":0}
	key(KEY_ENTER)
	check(g.mode=="replace" and g.checkpoint.wave==0,"overwrite protected")
	key(KEY_ESCAPE)
	key(KEY_ENTER)
	key(KEY_Y)
	check(g.mode=="fight" and g.hunt_seed==4294967295 and g.starting_pair==[2,3] and g.queen and g.variant_index==2,"original opening despite later swap")
	for j in 4:
		g.finish_wave()
		check(offers[j]==g.choices,"reproduce offers")
		g.activate("skip")
		if j==1:
			g.activate("card",0)
			g.activate("confirm_awake")
		g.activate("continue")
	var shared=L.encode(g.last_result)
	var old=g.last_result.duplicate(true)
	old.erase("opening")
	old.erase("variant")
	check(L.encode(old)=="" and g.Trial.valid_result(old),"no fake starter")
	var book=L.new()
	book.collect(old)
	old.time+=100
	old.bonus=true
	old.route=2
	book.collect(old)
	check(book.elite==[11] and book.records[11].time<old.time,"slower earns badge")
	old.day=20261226
	old.lit=8
	old.queen=false
	book.collect(old)
	check(book.lanterns and book.records.size()==1,"separate trial")
	var cfg=ConfigFile.new()
	cfg.set_value("runs","ledger",book.save())
	g.config=ConfigFile.new()
	g.config.parse(cfg.encode_to_text())
	g.load_records()
	check(g.ledger.save()==book.save(),"persistence")
	book=L.new()
	book.restore({"records":{7:old,12:[],1:{"day":0}}})
	check(book.records.is_empty(),"bad data")
	g.checkpoint={}
	g.activate("title")
	key(KEY_J)
	for c in shared: key(c.unicode_at(0))
	key(KEY_ENTER)
	key(KEY_ENTER)
	check(g.queen and g.mode=="fight" and g.hunt_seed==4294967295,"code direct launch")
	print("ledger errors: ",errors)
	quit(1 if errors else 0)
