extends RefCounted

# The low wall stops bodies and hostile shots. Player attacks can fly
# over it, but only crossing the actual opening can call a reserve.
func slide(g,old:Vector2,to:Vector2,radius:float) -> Vector2:
	var f=g.alley
	if f.pieces.is_empty(): return to
	var p=to
	for i in f.pieces.size():
		if i==f.broken: continue
		var box=f.pieces[i].grow(radius)
		var a=box.position
		var b=box.end
		# Resolve the axes separately so diagonal movement slides along the wall.
		if old.y>a.y and old.y<b.y:
			if old.x<=a.x and p.x>a.x: p.x=a.x
			elif old.x>=b.x and p.x<b.x: p.x=b.x
			elif old.x>a.x and old.x<b.x and p.x>a.x and p.x<b.x:
				# A newly raised slab can overlap an existing pursuer.
				p.x=a.x if old.x<f.wall.x else b.x
		if p.x>a.x and p.x<b.x:
			if old.y<=a.y and p.y>a.y: p.y=a.y
			elif old.y>=b.y and p.y<b.y: p.y=b.y
	return p

# Use the same segment clipping for the warning, live projectile and
# manual attacks grazing a corner of the opening.
func contact(rect:Rect2,a:Vector2,b:Vector2) -> float:
	var delta=b-a
	var lo=0.0
	var hi=1.0
	for axis in 2:
		if is_zero_approx(delta[axis]):
			if a[axis]<rect.position[axis] or a[axis]>=rect.end[axis]: return INF
			continue
		var near=(rect.position[axis]-a[axis])/delta[axis]
		var far=(rect.end[axis]-a[axis])/delta[axis]
		lo=maxf(lo,minf(near,far))
		hi=minf(hi,maxf(near,far))
		if hi<lo: return INF
	return lo

func first_stop(f,a,b,pad) -> float:
	var t=INF
	for i in f.pieces.size():
		if i!=f.broken: t=minf(t,contact(f.pieces[i].grow(pad),a,b))
	return t

func block(g,a,shot):
	var t=first_stop(g.alley,a,shot.p,g.SHOT_RADIUS)
	if t==INF: return false
	shot.p=a.lerp(shot.p,t)
	g.fx("ring",shot.p,g.GOLD,0.18,17)
	g.burst(shot.p,g.GOLD,3)
	return true

func steer(g,e,target,dir):
	var f=g.alley
	if f.pieces.is_empty() or (e.p.x-f.wall.x)*(target.x-f.wall.x)>=0: return dir
	var pad=e.r+2
	var high=f.pieces[0].position.y-pad
	var low=f.pieces[2].end.y+pad
	var y=lerpf(e.p.y,target.y,(f.wall.x-e.p.x)/(target.x-e.p.x))
	if y<=high or y>=low: return dir
	var best=INF
	var aisle=e.p.y
	for option in [high,low,f.gap.y if f.broken>=0 else INF]:
		if option<g.FIELD.position.y or option>g.FIELD.end.y: continue
		if absf(option-y)<best:
			best=absf(option-y)
			aisle=option
	if f.broken>=0 and absf(y-f.gap.y)<f.rules.height*0.5-pad: return dir
	var side=signf(e.p.x-f.wall.x)
	var x=f.wall.x+side*(f.rules.half+pad)
	if absf(e.p.y-aisle)<pad*0.5: x=f.wall.x-side*(f.rules.half+pad)
	return e.p.direction_to(Vector2(x,aisle))
