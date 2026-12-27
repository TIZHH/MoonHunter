extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/element_tools.json"))
var fire_time=0.0
var ice_time=0.0
var ice_left=0
var trail_count=0
var fire_owner=-1
var ice_owner=-1
var generations=0
var pulse=0.0
var gust_active=false
var gust_tip=Vector2.ZERO
var anchor=Vector2.ZERO
var feet=Vector2.ZERO
var head=0
var points=PackedVector2Array()
var expires=PackedFloat32Array()

func _init():
	points.resize(int(rules.fire.capacity))
	expires.resize(points.size())

func cast(game,card,plus):
	var duration=rules.duration*(game.Book.techniques.duplicate_multiplier if game.ranked(card) else 1.0)
	if card==game.FIRE:
		gust_active=false
		fire_owner=game.current()
		generations=int(rules.fire.plus_generations) if plus else 0
		fire_time=duration
		head=0
		trail_count=0
		feet=game.hero
		_mark(game.hero)
		_ignite_trail(game)
		pulse=rules.fire.pulse
	elif card==game.ICE:
		ice_owner=game.current()
		ice_time=duration
		ice_left=int(rules.ice.count)

func tick(game,dt):
	if fire_time>0:
		fire_time-=dt
		if fire_time<=0.00001:
			fire_time=0.0
			trail_count=0
		else:
			_move_trail(game,dt)
	if ice_time>0:
		ice_time-=dt
		if ice_time<=0.00001:
			ice_time=0.0
			ice_left=0
		else:
			_intercept(game,dt)

# A separate circular buffer keeps footprints out of the regular wall budget.
func _mark(pos:Vector2):
	var index=(head+trail_count)%points.size()
	points[index]=pos
	expires[index]=fire_time-rules.fire.lifetime
	if trail_count==points.size():
		head=(head+1)%points.size()
	else:
		trail_count+=1
	anchor=pos

# The flying branch shares the bounded trail buffer. Keep the hunter's
# walking anchor independent so no diagonal shortcuts appear on turns.
func start_gust(origin):
	gust_active=true
	gust_tip=origin
	var saved=anchor
	_mark(origin)
	anchor=saved

func extend_gust(point,finished):
	if fire_time<=0:
		gust_active=false
		return
	var saved=anchor
	var stride=rules.fire.spacing
	var step=gust_tip.direction_to(point)*stride
	for i in mini(floori(gust_tip.distance_to(point)/stride),points.size()):
		gust_tip+=step
		_mark(gust_tip)
	if finished:
		if not gust_tip.is_equal_approx(point): _mark(point)
		gust_active=false
	anchor=saved

func _move_trail(game,dt):
	feet=game.hero
	while trail_count>0 and fire_time<=expires[head]:
		head=(head+1)%points.size()
		trail_count-=1
	# Keep one stride behind the player so shooting back through the trail matters.
	var offset=feet-anchor
	var stride=rules.fire.spacing
	var steps=floori(offset.length()/stride)-1
	if steps>0:
		var step=offset.normalized()*stride
		anchor+=step*maxi(0,steps-points.size())
		for i in mini(steps,points.size()): _mark(anchor+step)
	elif trail_count==0:
		_mark(game.hero)
	pulse-=dt
	if pulse<=0:
		pulse=rules.fire.pulse
		_ignite_trail(game)

func _ignite_trail(game):
	for e in game.enemies:
		if e.hp<=0: continue
		var reach=rules.fire.radius+e.r
		for i in trail_count:
			if points[(head+i)%points.size()].distance_squared_to(e.p)>reach*reach: continue
			if e.burn<=0: game.burst(e.p,game.FLAME,4)
			game.ignite(e,generations,fire_owner)
			break

# Footprints still underfoot burn pursuers but cannot heat an outgoing volley.
func fire_crossing(start:Vector2,finish:Vector2):
	if trail_count==0: return null
	var delta=finish-start
	var sq=delta.length_squared()
	var radius_sq=rules.fire.radius*rules.fire.radius
	var stride_sq=rules.fire.spacing*rules.fire.spacing
	var best=INF
	for i in trail_count:
		var point=points[(head+i)%points.size()]
		if point.distance_squared_to(feet)<stride_sq: continue
		var offset=point-start
		var outside=offset.length_squared()-radius_sq
		if outside<=0: return start
		var projected=offset.dot(delta)
		if projected<=0: continue
		var discriminant=projected*projected-sq*outside
		if discriminant<0: continue
		var entry=(projected-sqrt(discriminant))/sq
		if entry<=1.0: best=minf(best,entry)
	if best==INF: return null
	return start+delta*best

func _intercept(game,dt):
	var radius_sq=rules.ice.radius*rules.ice.radius
	var initial=ice_left
	var i=0
	while i<game.shots.size() and ice_left>0:
		var b=game.shots[i]
		if b.mask==-1 and b.t>0:
			var finish=b.p+b.v*minf(dt,b.t)
			var contact=Geometry2D.get_closest_point_to_segment(game.hero,b.p,finish)
			if game.hero.distance_squared_to(contact)<=radius_sq:
				b.t=0
				game.shots.remove_at(i)
				if b.get("gold_tail",false): game.reward_banner("冰晶截弹")
				ice_left-=1
				_freeze(game,contact)
				continue
		i+=1
	if ice_left==0: ice_time=0.0
	if initial!=ice_left:
		game.impact_time=maxf(game.impact_time,0.035)
		game.play_fx("frost")

func _freeze(game,contact):
	var color=game.HUES[game.CROW]
	game.fx("ring",contact,color,0.18,24)
	game.burst(contact,color,6)
	var target=null
	var best=rules.ice.freeze_reach*rules.ice.freeze_reach
	for e in game.enemies:
		if e.hp<=0 or e.immune>0 or e.ice>0: continue
		var distance=contact.distance_squared_to(e.p)
		if distance<best:
			best=distance
			target=e
	if target!=null:
		game.fx("bolt",contact,color,0.2,1,target.p)
		game.chill(target,int(rules.ice.layers),ice_owner)

func draw(game):
	for i in trail_count:
		var index=(head+i)%points.size()
		var p=points[index].round()
		var alpha=clampf(minf(fire_time,fire_time-expires[index])*3,0.25,1)
		var phase=(int(game.elapsed*11)+index*3)%5
		var height=11+phase*2
		var lean=3 if phase<2 else -3
		game.draw_rect(Rect2(p.x-12,p.y-4,24,9),Color("d33b3e",0.55*alpha))
		game.draw_rect(Rect2(p.x-8,p.y-9,16,12),Color("ef5233",alpha))
		game.draw_rect(Rect2(p.x-5,p.y-height,10,height+1),Color(game.FLAME,alpha))
		game.draw_rect(Rect2(p.x-2+lean,p.y-height-5,4,7),Color(game.FLAME,alpha))
		game.draw_rect(Rect2(p.x-4,p.y-6,8,8),Color(game.GOLD,alpha))
		game.draw_rect(Rect2(p.x-2,p.y-height*0.6,4,height*0.6),Color("fff49c",alpha))
		if not game.subtle:
			game.draw_rect(Rect2(p.x-lean*2,p.y-height-7,3,4),Color(game.GOLD,alpha))
			game.draw_rect(Rect2(p.x+lean*3-2,p.y-11,4,8),Color(game.FLAME,alpha))
	if ice_left==0: return
	var radius=rules.ice.radius
	var color=game.HUES[game.CROW]
	game.draw_arc(game.hero,radius,0,TAU,48,Color(color,0.35),1.5)
	for i in ice_left:
		var angle=game.elapsed*rules.ice.speed+TAU*i/ice_left
		var p=(game.hero+Vector2.from_angle(angle)*radius).round()
		if not game.subtle:
			game.draw_arc(game.hero,radius,angle-0.42,angle,8,Color(color,0.8),3)
		for row in range(-4,5):
			var half=10-2*absi(row)
			var y=p.y+row*3-1
			game.draw_rect(Rect2(p.x-half-2,y,half*2+4,3),game.INK)
			game.draw_rect(Rect2(p.x-half,y,half,3),color if row<=0 else Color("359edd"))
			game.draw_rect(Rect2(p.x,y,half,3),Color("48bdf8") if row<=0 else Color("2462ad"))
		game.draw_rect(Rect2(p.x-2,p.y-10,3,17),game.WHITE)
		game.draw_rect(Rect2(p.x-6,p.y-4,10,3),game.WHITE)
