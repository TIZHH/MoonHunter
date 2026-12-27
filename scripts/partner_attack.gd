extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/partner_attack.json"))
var pools=[]
var _next=0
var _picked=[]

func _init():
	for i in int(rules[1][2].slots):
		pools.append({"p":Vector2.ZERO,"left":0.0,"power":0.0,"pending":false})

func reset():
	_picked.clear()
	_next=0
	for pool in pools:
		pool.p=Vector2.ZERO
		pool.left=0.0
		pool.power=0.0
		pool.pending=false

func rule(main:int,sub:int) -> Dictionary:
	return rules[main][sub]

func _used(e) -> bool:
	for old in _picked:
		if is_same(e,old): return true
	return false

# Pick from a disk, fan or finite line. Keep one small scratch list for the
# current attack only. A second hit never calls the real weapon callbacks.
func _pick(g,p,radius,axis=Vector2.ZERO,spread=-1.0,half_width=0.0):
	var best=INF
	var target=null
	for e in g.enemies:
		if e.hp<=0 or _used(e): continue
		var delta=e.p-p
		var distance=delta.length_squared()
		if distance>=best: continue
		if half_width>0:
			var along=delta.dot(axis)
			if along<0 or along>radius+e.r or absf(delta.cross(axis))>half_width+e.r: continue
		else:
			if distance>(radius+e.r)*(radius+e.r): continue
			if spread>-1 and delta.dot(axis)<sqrt(distance)*spread: continue
		target=e
		best=distance
	if target!=null: _picked.append(target)
	return target

func _hurt(g,e,sub,amount):
	g.damage(e,amount,false,sub)
	g.burst(e.p,g.HUES[sub],3)

func _frost(g,e,layers):
	g.chill(e,int(layers),g.CROW,false)
	g.fx("cut",e.p,g.HUES[g.CROW],0.19,14)

func frost_blade(g,e):
	_frost(g,e,rule(g.FOX,g.CROW).layers)

func swing(g,mask,sub,origin,dir,w):
	if not g.free_build.active or mask!=g.current() or mask==sub: return
	var r=rule(mask,sub)
	var color=g.HUES[sub]
	var axis=dir.normalized()
	if axis==Vector2.ZERO: axis=Vector2.RIGHT
	_picked.clear()
	if mask==g.FOX:
		if sub==g.WOLF:
			var pool=pools[_next]
			_next=(_next+1)%pools.size()
			pool.p=g.bound(origin+axis*w.reach*r.offset)
			pool.left=r.duration
			pool.power=g.power
			pool.pending=true
			g.fx("ring",pool.p,g.FLAME,0.2,r.radius)
			# Resolve both pulses in tick, outside the blade's weapon_swing.
		else:
			g.fx("fan",origin,color,0.15,w.reach,Vector2.ZERO,axis.angle(),w.arc)
	elif mask==g.WOLF and sub!=g.STAG:
		if sub==g.FOX: axis=-axis
		g.fx("fan",origin,color,0.22,r.reach,Vector2.ZERO,axis.angle(),r.arc)
		for i in int(r.limit):
			var e=_pick(g,origin,r.reach,axis,cos(r.arc*0.5))
			if e==null: break
			if sub==g.CROW: _frost(g,e,r.layers)
			else:
				g.fx("cut",e.p,color,0.18,23,Vector2.ZERO,axis.angle())
				_hurt(g,e,sub,r.damage*g.power)
	else:
		g.fx("ring",origin+axis*20,color,0.15,16)
	_picked.clear()

func strike(g,mask,sub,victim,origin,dir):
	if not g.free_build.active or mask!=g.current() or mask==sub or victim==null: return
	var r=rule(mask,sub)
	var p=victim.p
	var axis=dir.normalized()
	if axis==Vector2.ZERO: axis=Vector2.RIGHT
	var color=g.HUES[sub]
	_picked.clear()
	match mask:
		g.CROW:
			if sub==g.FOX:
				var side=axis.orthogonal()
				g.fx("beam",g.bound(p-side*r.reach),color,0.18,r.width,g.bound(p+side*r.reach))
				g.fx("cut",p,color,0.21,29,Vector2.ZERO,side.angle())
				# Prioritize the center, then alternate edges of the cross-cut.
				for i in int(r.limit):
					var e=_pick(g,p,r.reach,side,-1.0,r.width)
					if e==null: e=_pick(g,p,r.reach,-side,-1.0,r.width)
					if e==null: break
					_hurt(g,e,sub,r.damage*g.power)
					side=-side
			elif sub==g.WOLF:
				g.fx("pulse",p,g.FLAME,0.23,r.radius)
				g.burst(p,g.GOLD,5)
				_area(g,p,r,g.power)
			else:
				_picked.append(victim)
				for i in int(r.limit):
					var fork=axis.rotated(-r.spread if i==0 else r.spread)
					var e=_pick(g,p,r.reach,fork,-1.0,r.width)
					g.fx("bolt",p,color,0.2,1,e.p if e!=null else g.bound(p+fork*r.reach))
					if e!=null: _hurt(g,e,sub,r.damage*g.power)
		g.FOX:
			if sub==g.STAG:
				_picked.append(victim)
				g.fx("bolt",origin,color,0.19,1,p)
				for i in int(r.limit):
					var e=_pick(g,p,r.reach)
					if e==null: break
					g.fx("bolt",p,color,0.22,1,e.p)
					p=e.p
					_hurt(g,e,sub,r.damage*g.power)
		g.WOLF:
			if sub==g.STAG:
				_picked.append(victim)
				var end=g.bound(p+axis*r.reach)
				g.fx("beam",p,color,0.18,r.width,end)
				g.fx("bolt",p,g.WHITE,0.19,1,end)
				for i in int(r.limit):
					var e=_pick(g,p,r.reach,axis,-1.0,r.width)
					if e==null: break
					_hurt(g,e,sub,r.damage*g.power)
		g.STAG:
			if sub==g.CROW:
				g.fx("beam",origin,color,0.21,r.width,p)
				if victim.hp>0:
					_picked.append(victim)
					_frost(g,victim,r.layers)
				for i in (int(r.limit)-_picked.size()):
					if p==origin: break
					var e=_pick(g,p,p.distance_to(origin),p.direction_to(origin),-1.0,r.width)
					if e==null: break
					_frost(g,e,r.layers)
			elif sub==g.FOX:
				_execute(g,p,r)
			else:
				g.fx("ring",p,g.FLAME,0.22,32)
				if victim.hp>0:
					if victim.burn>0:
						_hurt(g,victim,sub,r.damage*g.power)
					else:
						g.ignite(victim,0,sub,false)
						victim.burn=r.duration
	_picked.clear()

func _execute(g,p,r):
	var target=null
	var lowest=INF
	for e in g.enemies:
		if e.hp<=0 or p.distance_to(e.p)>r.radius+e.r: continue
		var ratio=float(e.hp)/e.maxhp
		if ratio>=lowest: continue
		target=e
		lowest=ratio
	if target==null: return
	var finisher=lowest<=r.threshold
	g.fx("cut",target.p,g.HUES[g.FOX],0.21,38 if finisher else 21)
	if finisher: g.fx("ring",target.p,g.GOLD,0.18,31)
	_hurt(g,target,g.FOX,(r.finisher if finisher else r.damage)*g.power)

func _area(g,p,r,power):
	_picked.clear()
	for i in int(r.limit):
		var e=_pick(g,p,r.radius)
		if e==null: break
		if r.has("burn") and e.burn<=0:
			g.ignite(e,0,g.WOLF)
			e.burn=r.burn
		_hurt(g,e,g.WOLF,r.damage*power)
	_picked.clear()

func tick(g,dt):
	var r=rule(g.FOX,g.WOLF)
	for pool in pools:
		if pool.left<=0: continue
		if pool.pending:
			pool.pending=false
			_area(g,pool.p,r,pool.power)
		var before=pool.left
		pool.left=maxf(0.0,before-dt)
		if before>r.duration-r.delay and pool.left<=r.duration-r.delay:
			_area(g,pool.p,r,pool.power)
			g.fx("ring",pool.p,g.GOLD,0.18,r.radius)

func draw(g):
	var r=rule(g.FOX,g.WOLF)
	for pool in pools:
		if pool.left<=0: continue
		var p=pool.p.round()
		var alpha=minf(1.0,pool.left*8)
		g.draw_circle(p,r.radius,Color(g.FLAME,0.15*alpha))
		g.draw_arc(p,r.radius,0,TAU,24,Color(g.FLAME,0.8*alpha),2)
		var count=5 if g.subtle else 10
		for i in count:
			var foot=(p+Vector2.from_angle(TAU*i/count)*r.radius*(0.49 if i%2 else 0.85)).round()
			var height=7+(int(g.elapsed*15)+i*3)%5*2
			g.draw_rect(Rect2(foot.x-4,foot.y-height,8,height),Color(g.FLAME,alpha))
			g.draw_rect(Rect2(foot.x-2,foot.y-6,4,7),Color(g.GOLD,alpha))
