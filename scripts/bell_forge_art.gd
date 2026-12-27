extends RefCounted

# Gold dashes show where to lure the Keeper. Reserve mint and solid
# rails for the actual closed gate, which is safe only from furnace fire.
func preview(g,lane):
	g.draw_rect(lane,Color(g.GOLD,0.05))
	for x in [lane.position.x,lane.end.x]:
		g.draw_dashed_line(Vector2(x,lane.position.y),Vector2(x,lane.end.y),Color(g.GOLD,0.8),2,10)
	for y in [lane.position.y,lane.end.y]:
		g.draw_dashed_line(Vector2(lane.position.x,y),Vector2(lane.end.x,y),Color(g.GOLD,0.8),2,10)

func clock(g):
	var lanes=g.bell_lanes
	var k=g.bell_forge
	if not lanes.warning:
		g.mid("已反击" if k.fired else "钟响",892,39,18,g.MINT if k.fired else g.GOLD,true)
		return
	var color=g.RED if lanes.danger(g,g.hero) else g.MINT
	var left=ceilf((lanes.windup-lanes.age)*10)/10
	g.mid("反送待发" if k.relayed else "炉火回响",892,23,17,color,true)
	g.mid("%.1f 秒"%left,892,47,17,g.WHITE,true)
	g.draw_rect(Rect2(844,53,94*(1.0-lanes.progress),3),color)

func label_y(g):
	# A decoy can pull the gates to the opposite edge from the player.
	# Prefer the other end of the screen if the gate would be obscured.
	var y=593 if g.hero.y<162 else 105
	for at in g.bell_forge.targets:
		if absf(at.x-640)>300 or absf(at.y-y)>79: continue
		var other=105 if y==593 else 593
		if absf(g.hero.y-other)>60 or absf(g.hero.x-640)>300: return other
	return y

# Chapter four sends power to the other grate at once. Here the two
# charging cords must end on the keeper, even with a second lane in play.
func _charge(g,k):
	var hue=g.HUES[k.partner]
	var at=k.gate
	var center=g.boss.p
	var total=at.distance_to(center)
	var progress=clampf(g.bell_lanes.progress,0,1)
	var rim=k.radius+8
	for i in 12:
		var start=i*PI/6-PI/2
		var color=g.WHITE if i<progress*12 else hue
		g.draw_arc(at,rim,start+0.04,start+PI/6-0.04,4,g.INK,8)
		g.draw_arc(at,rim,start+0.04,start+PI/6-0.04,4,color,4)
	# At melee range the keeper can stand directly on the shutter. Use a
	# halo around its feet instead of reversing the direction of a short ray.
	if total<rim+76:
		for side in [-1,1]:
			var angle=PI/2 if side>0 else -PI/2
			g.draw_arc(center,71,angle-0.55,angle+0.55,13,g.INK,6)
			g.draw_arc(center,71,angle-0.55,angle+0.55,13,hue,3)
			g.diamond(center+Vector2(0,71*side),6,g.WHITE)
		return
	var dir=at.direction_to(center)
	var first=at+dir*rim
	var last=center-dir*55
	var n=dir.orthogonal()
	g.draw_line(first,last,Color(g.INK,0.8),10)
	for side in [-1,1]:
		var side_vec=n*3*side
		g.draw_line(first+side_vec,last+side_vec,hue,2)
	var steps=maxi(1,ceili(first.distance_to(last)/100))
	for i in steps:
		var step=0.58 if g.subtle else fposmod(g.elapsed*2.9,1.0)
		var tip=first.lerp(last,(i+step)/steps)
		for side in [-1,1]:
			var tail=tip-dir*10+n*side*7
			g.draw_line(tip,tail,g.INK,6)
			g.draw_line(tip,tail,g.WHITE,3)

func floor_art(g):
	var k=g.bell_forge
	if not k.active or g.boss==null or g.boss.hp<=0: return
	var lanes=g.bell_lanes
	var art=g.kiln_art
	if k.safe:
		art.lane(g,k.lane,true)
		art.gate(g,k.gate,"cold")
		if not lanes.warning: return
		# The second, still dangerous, grate cannot be shut with a second shot.
		for i in k.targets.size():
			if i==k.selected: continue
			art.lane(g,lanes.rects[i],false)
			art.gate(g,k.targets[i],"hot")
		if k.relayed and not k.fired: _charge(g,k)
	elif lanes.warning:
		for p in k.targets: art.target(g,k,p,lanes.progress)

func _beacon(g,k,p):
	# Show the corners of an occluded target at the edge of the silhouette.
	# They are visual pointers, never an enlarged hit radius.
	if p.distance_to(g.boss.p)>70 and p.distance_to(g.hero)>40: return
	var offset=k.radius+14
	for i in 4:
		var d=Vector2.from_angle(PI/4+i*PI/2)
		var at=p+d*offset
		if at.distance_to(g.hero)<34 or at.distance_to(g.boss.p)<54: continue
		for side in [-1,1]:
			var tail=at+d.rotated(side*PI/4)*12
			g.draw_line(at,tail,g.INK,7)
			g.draw_line(at,tail,g.GOLD,3)
		g.diamond(at,4,g.WHITE)

func _badge(g,k):
	var at=g.kiln_art.badge_position(g,k.gate)
	if at==null: return
	var rect=Rect2(at-Vector2(44,15),Vector2(88,30))
	g.draw_rect(rect,g.INK)
	g.draw_rect(rect,g.MINT,false,2)
	if k.relayed:
		g.mid(g.MASKS[k.partner],at.x-18,at.y+6,16,g.HUES[k.partner],true)
		g.mid("待发",at.x+18,at.y+6,16,g.WHITE,true)
	else:
		g.draw_rect(Rect2(at.x-35,at.y-10,21,21),g.MINT)
		g.mid("E",at.x-25,at.y+6,16,g.INK,true)
		g.mid("蓄力",at.x+13,at.y+6,17,g.WHITE,true)

func overlay(g):
	var k=g.bell_forge
	if not k.active or not g.bell_lanes.warning or g.boss==null or g.boss.hp<=0: return
	if k.safe:
		if not k.fired and (k.relayed or (g.card_cd<=0 and k.can_relay(g))): _badge(g,k)
		return
	var index=g.kiln_aim() if g.manual else -1
	for i in k.targets.size():
		var p=k.targets[i]
		if i==index: g.kiln_art.sight(g,k,p)
		else: _beacon(g,k,p)
