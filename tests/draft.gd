extends SceneTree

const Book=preload("res://scripts/card_book.gd")
const N=1000
var errors=0

func check(ok,note):
	if not ok:
		if errors<5: printerr("FAIL ",note)
		errors+=1

func _initialize():
	call_deferred("run")

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.activate("code")
	g.code_text="EBT6-TD27-J"
	g.activate("replay")
	g.activate("go")
	check(not g.weighted_draft and g.starter()[0]=="踏雪双斩" and g.queen,"legacy invite")
	var old=g.Checkpoint.snapshot(g)
	old.erase("weighted")
	g.begin_hunt()
	check(g.weighted_draft and g.Checkpoint.restore(g,old) and not g.weighted_draft,"legacy save")
	for wave in range(1,5):
		var rng=RandomNumberGenerator.new()
		rng.seed=g.hunt_seed*10+5+wave
		var pool=range(10)
		var expected=[]
		for i in 3: expected.append(pool.pop_at(rng.randi_range(0,pool.size()-1)))
		g.finish_wave()
		check(g.choices==expected,"legacy sequence")
	check(g.Ledger.encode(g.Trial.summary(g))=="EBT6-TD27-J","legacy roundtrip")
	g.begin_hunt()
	var state=g.Checkpoint.snapshot(g)
	state.weighted=1
	check(not g.Checkpoint.valid(state),"bad flag")
	state.weighted=true
	g.weighted_draft=false
	check(g.Checkpoint.restore(g,state) and g.weighted_draft,"new save")
	var report=[]
	for weighted in [false,true]:
		var coverage={}
		var offers=[]
		offers.resize(10)
		offers.fill(0)
		for s in N:
			var seen={}
			for wave in range(1,5):
				var row=Book.offers(s,wave,10,weighted)
				check(row.size()==3 and row[0]!=row[1] and row[1]!=row[2] and row[0]!=row[2],"same row duplicate")
				for id in row:
					offers[id]+=1
					seen[id]=seen.get(id,0)+1
					if weighted: check(seen[id]<=2,"three copies")
			if weighted: check(seen.size()==10,"missed a card")
			coverage[seen.size()]=coverage.get(seen.size(),0)+1
		report.append({"weighted":weighted,"seeds":N,"coverage":coverage,"offers":offers})
	print(report)
	var file=FileAccess.open("res://.build/draft.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"  "))
	file.close()
	print("draft failures: ",errors)
	quit(1 if errors else 0)
