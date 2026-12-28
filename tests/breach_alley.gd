extends "res://tests/ferry_play.gd"

func setup():
	g.new_hunt()
	for i in 2: g.free_build.advance()
	g.wave=2
	g.camp_action("free_road",9-g.free_build.rules.roads[2].size())
	check(g.free_build.roads[2]==9 and g.alley_selected,"reverse from star selects the alley")
	g.launch_wave()
	g.free_build.picks=g.free_build.rules.rewards[2].size()
	g.enemies.clear()
	g.attack_cd=INF
	g.next_spawn=INF
	check(f.active and not g.roller.active and not g.star.active and g.stage.id==0,"only the alley is live")
	g.elapsed=f.rules.events[0]-1.5*DT
	frames(1)
	check(f.phase=="idle" and f.index==0 and f.pieces.is_empty(),"no wall before first warning")

func start():
	setup()
	frames(1)
	var ready=f.index==1 and f.phase=="track" and f.foe!=null and f.pieces.size()==3
	check(ready and f.dir==Vector2.LEFT and f.slot==1 and f.broken==-1,"first charge lines up with the middle slab")
	return ready

func advance(seconds):
	g.elapsed+=seconds
	f.tick(g,seconds)

func track():
	if not start(): return
	var wall=f.wall
	frames(28,Vector2.UP)
	check(f.slot==0 and f.wall==wall and is_equal_approx(f.source.y,g.hero.y),"tracking follows the hunter across fixed slabs")
	advance(f.left-DT)
	check(f.phase=="track" and f.broken==-1,"no early breach")
	advance(f.left)
	var source=f.source
	var stop=f.end_pos
	check(f.phase=="lock" and not f.lured and f.slot==0,"upper course locks")
	frames(30,Vector2.DOWN)
	check(f.source==source and f.slot==0 and f.end_pos==stop,"hunter movement cannot redirect a locked charge")
	advance(f.left)
	check(f.phase=="charge" and f.broken==-1,"wall intact until collision")
	advance(f.left)
	check(f.phase=="stun" and f.broken==0 and f.gap==f.pieces[0].get_center(),"only the selected slab opens")
	check(f.foe.p.is_equal_approx(stop) and f.foe.weak>0 and g.hp==8 and f.hits==0,"beast stops vulnerable at the wall")
	advance(f.left)
	check(f.phase=="idle" and f.foe==null and f.pieces.is_empty(),"retirement removes the whole wall")

func lure():
	if not start(): return
	var point=f.pieces[2].get_center()+Vector2.LEFT*220
	var z=g.zone("bait",point,4.0)
	z.caught=0
	advance(f.left)
	check(f.phase=="lock" and f.lured and f.slot==2 and f.source.y==point.y,"decoy overrides the middle lane")
	g.zones.clear()
	advance(f.left)
	advance(f.left)
	check(f.phase=="stun" and f.broken==2 and g.hp==8,"expired decoy still determines the breach")

func miss(offset):
	if not start(): return
	g.hero.y=g.FIELD.position.y
	advance(f.left)
	check(f.phase=="lock" and f.slot==-1 and f.source.y<f.pieces[0].position.y,"tracking outside wall span")
	g.hero.y=f.source.y+offset
	advance(f.left)
	check(f.phase=="charge" and g.hp==8,"no damage during warning")
	for i in 180:
		if f.phase!="charge": break
		g.invul=0
		advance(DT)
	var expected=1 if offset<=f.rules.width else 0
	check(f.phase=="miss" and f.broken==-1 and f.hits==expected and g.hp==8-expected,"one hit through the tangent, none one pixel beyond")
	advance(f.left)
	check(f.phase=="idle" and f.foe==null and f.pieces.is_empty(),"miss also releases the wall")

func sidestep():
	if not start(): return
	frames(52,Vector2.UP)
	advance(f.left)
	check(f.slot==-1 and f.phase=="lock","ordinary walking can bait a charge past the wall")
	frames(22,Vector2.DOWN)
	check(absf(f.source.y-g.hero.y)>f.rules.width and g.dash<=0,"leave the locked line without dashing")
	advance(f.left)
	frames(ceili(f.left/DT)+1)
	check(f.phase=="miss" and f.hits==0 and g.hp==8,"sidestep stays safe through the entire charge")

func corners():
	setup()
	var low=g.FIELD.position
	var high=g.FIELD.end
	var points=[low,Vector2(high.x,low.y),high,Vector2(low.x,high.y)]
	for i in points.size():
		g.hero=points[i]
		g.elapsed=f.rules.events[i]-DT*0.5
		advance(DT)
		check(f.phase=="track" and f.index==i+1 and f.hits==0 and f.broken==-1,"next charge is independent")
		if f.pieces.size()!=3:
			check(false,"three complete slabs at every corner")
			return
		for piece in f.pieces:
			check(g.bound(piece.position)==piece.position and g.bound(piece.end)==piece.end,"whole wall fits inside arena")
		check((g.hero-f.wall).dot(f.dir)>0 and (f.wall-f.source).dot(f.dir)>0,"wall lies between beast and hunter")
		var slot=0 if i<2 else 2
		advance(f.left)
		check(f.slot==slot and f.pieces[slot].has_point(Vector2(f.wall.x,f.source.y)),"edge clamp targets the nearest end slab")
		advance(f.left)
		advance(f.left)
		check(f.phase=="stun" and f.broken==slot and f.hits==0 and g.hp==8,"edge slab catches the full sweep")
		advance(f.left)
	check(f.index==4 and f.phase=="idle" and g.elapsed<30,"last charge and recovery fit before camp")

func cleanup():
	if not start(): return
	advance(f.left)
	advance(f.left)
	advance(f.left*0.25)
	g.damage(f.foe,9999,false,g.CROW)
	check(f.phase=="idle" and f.foe==null and f.pieces.is_empty() and g.kills==1,"mid-charge kill cancels the wall")
	advance(1.0)
	check(f.index==1 and f.phase=="idle" and g.hp==8 and g.kills==1,"no delayed impact or duplicate kill")
	if not start(): return
	advance(f.left)
	g.start_wave()
	check(f.active and f.index==0 and f.phase=="idle" and f.foe==null and f.pieces.is_empty(),"restart clears locked course")
	g.enemies.clear()
	g.elapsed=f.rules.events[0]-0.5*DT
	advance(DT)
	advance(f.left)
	advance(f.left)
	advance(f.left)
	check(f.phase=="stun" and f.broken==1 and f.index==1,"retry can break the center slab again")
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.finish_wave()
	g.launch_wave()
	check(not f.active and f.phase=="idle" and f.foe==null and f.broken==-1 and f.pieces.is_empty(),"act four drops the gap and stunned beast")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.alley
	track()
	lure()
	miss(0)
	miss(f.rules.width)
	miss(f.rules.width+1)
	sidestep()
	corners()
	cleanup()
	print("breach alley failures: ",errors)
	quit(1 if errors else 0)
