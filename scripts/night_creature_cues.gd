extends RefCounted

const SIDES=[-1,1]
const BLADES=[[
	"....bbbbbb...",
	"..bbwwwwwab..",
	".bwwbaaaaab..",
	"bwbb.bccaab..",
	"bb...bbbabb..",
	".....bawab...",
	"....bawab....",
	"...bawab.....",
	"..bbabbb...bb",
	"..baaccb.bbwb",
	"..baaaaabwwb.",
	"..bawwwwwbb..",
	"...bbbbbb...."
],[
	"....bbbb.....",
	"....bwwwbb...",
	".....bbawwb..",
	"......bbaawb.",
	"......bbcaawb",
	".....baabcaab",
	"..bbbawabbb..",
	"baacbaab.....",
	"bwaacbb......",
	".bwaabb......",
	"..bwwabb.....",
	"...bbwwwb....",
	".....bbbb...."
]]
var _blades=[]
var _spent_blades=[]
const CUT_MARK=[
	".......bb...bb",
	"......bab..bab",
	".....bawb.bawb",
	"....bawabbawab",
	"...bawabbawab.",
	"..bawabbawab..",
	".bawabbawab...",
	"baabbbaabb....",
	"bbb..bbb......"
]
var _cut_mark:Texture2D
const FUSE_SHARD=[
	"...bb..",
	"..bwb..",
	".bwabb.",
	".bwaab.",
	"bwaadb.",
	"bwaacb.",
	".badb..",
	"..bb..."
]
var _fuse_shard:Texture2D
const WINGS=[Color("ffbc65"),Color("ff92dc")]
const FEATHER=[
	"bbbb....",
	"bwwab...",
	".bwaab..",
	".bbcabb.",
	"..bdaacb",
	"...bbccb",
	".....bbb"
]
const FIRE_GUARD=[
	"....bbbbb....",
	".bbbwwwwwbbb.",
	"bwwwybbbywwwb",
	"bwybbbabbbywb",
	"bybbbaabbbbyb",
	"bybabaybaabyb",
	"bybaayyyaabyb",
	".bybaywyabyb.",
	".bybbyyybbyb.",
	"..byybbbyyb..",
	"...bbyyybb...",
	".....byb.....",
	"......b......"
]
const CAUGHT=[
	"........bb.",
	".......bwwb",
	"......bwwab",
	".bb..bwwab.",
	"bwwbbwwab..",
	"bawwwwab...",
	".baaaab....",
	"..baab.....",
	"...bb......"
]
const WEB_KNOT=[
	".bb.............bb.",
	"bawb...........bwab",
	".baabbb.....bbbaab.",
	"..bbbaabbbbbaabbb..",
	".bb..bbbawabbb..bb.",
	"baabbbaaabaaabbbaab",
	".bbaaabb...bbaaabb.",
	"...bbb.......bbb..."
]
const LEAF=[
	"..bbbb",
	".baawb",
	"bawacb",
	"bwacb.",
	"bacb..",
	"bb...."
]
const SPARK=[
	"...bbbb",
	"..baab.",
	".baab..",
	"baaaabb",
	"bbbaab.",
	"..bab..",
	".bab...",
	".bb...."
]
const TOWER_MARK=[
	"......bbbb...",
	".b...bwwb..b.",
	"byb.bwab..byb",
	"bybbwaabbbbyb",
	"bybawwaaabbyb",
	".bybbbawbbyb.",
	"..bybbabbyb..",
	"...bbabbbb...",
	"....bbdbb....",
	"...bdawadb...",
	"....bcacb....",
	"...bdcacdb...",
	"..bdawwwadb..",
	".bcccccccccb.",
	"..bbbbbbbbb.."
]
const BELL=[
	".....bbb.....",
	"....bawab....",
	"...bbbbbbb...",
	"..bwwaaaacb..",
	"..bwaaaaacb..",
	"..bwaaaaacb..",
	"..baaaaaacb..",
	".baaaaaaaacb.",
	"bcccccccccccb",
	"bwwaaaaaaaaab",
	"bbbbbbbbbbbbb",
	"....bawab....",
	".....bbb....."
]
const BADGE_DIRS=[Vector2.DOWN,Vector2.RIGHT,Vector2.LEFT,Vector2.UP]
const CHARGE_STAR=[
	"....bbb....",
	"....bab....",
	"...baaab...",
	"..baaaaab..",
	"bbaabbbaabb",
	"baabbbbbaab",
	"bbaabbbaabb",
	"..baaaaab..",
	"...baaab...",
	"....bab....",
	"....bbb...."
]
const CHARGE_EMBER=[
	".....bb....",
	"....baab...",
	"....byab...",
	".bb.bbyab..",
	".bab.byaab.",
	".baabbyyab.",
	"bayabyyyabb",
	"bayyyyyyaab",
	"bayywwayyab",
	"baywwwwyyab",
	".baywwyyab.",
	"..baaaaab..",
	"...bbbbb..."
]
var _charge_ember:Texture2D
var _charge_star:Texture2D
var _gold_bell:Texture2D
var _tower_bell:Texture2D
var _shield:Texture2D
var _gold_shield:Texture2D
var _hammer_shield:Texture2D
var _check:Texture2D
var _web_mat:Texture2D
var _web_hot:Texture2D
var _web_hunter:Texture2D
var _web_runner:Texture2D
var _leaf:Texture2D
var _sweep_leaf:Texture2D
var _spark:Texture2D
var _tower_mark:Texture2D
var _arc_nodes=PackedVector2Array()
var _lure_arc=PackedVector2Array()
var _feather:Texture2D
var _fire_guard:Texture2D
var _gold_feather:Texture2D

func warning(g,e,r):
	match e.species:
		"reaver":
			_blade_lane(g,e.p,e.lock,r.radius,false)
			_blade_clock(g,e.lock,r.radius,e.windup/r.windup)
			# Only show the thrower's direction. The return path depends
			# on how far it can walk while the blade is in the air.
			var offset=e.reaver_flank-e.p
			if offset.length()>=48:
				var axis=offset.normalized()
				g.night.forms.chevron(g,e.p+axis*38,axis,7,g.MINT)
				g.night.forms.chevron(g,e.p+axis*48,axis,7,g.MINT)
		"bat":
			if not e.get("bat_hit",false): _swoop(g,e,r)
		"spider":
			var remaining=e.windup+(e.charge if e.charge>0 else r.duration)
			var left=clampf(remaining/(r.windup+r.duration),0,1)
			var kind=g.night.snare.kind(g,e)
			_jump(g,e,r)
			if kind.is_empty(): _zone(g,e.lock,r.radius,0,left)
			else: _snare_zone(g,e.lock,r.radius,left,kind)
		"lantern":
			_heal(g,e,r,clampf(e.windup/e.get("heal_duration",r.windup),0,1))
		"moth":
			_wings(g,e,r,clampf(e.windup/r.windup,0,1))
		"bomb":
			if e.get("tower_fuse",false): _tower_badge(g,e)
			var beetle=g.night.creatures.crack_target(g,e)
			if beetle!=null: _shell_link(g,e,beetle)
			var delayed=e.get("fuse_delay",0.0)>0
			var span=e.fuse_span if delayed else r.windup
			_zone(g,e.p,r.radius,0,clampf(e.windup/span,0,1),e.r,delayed)
		"mantis":
			_slice(g,e,r,clampf(e.windup/r.windup,0,1))
		"oracle":
			_zone(g,e.lock,r.radius,r.inner,clampf(e.windup/r.windup,0,1))
			if g.night.active or e.has("practice_cast"): _chime(g,e,r)

func _blade_clock(g,at,radius,left):
	var turn=clampf(left,0,1)*TAU
	g.draw_arc(at,radius,0,TAU,28,g.INK,5)
	if turn>0:
		g.draw_arc(at,radius,-PI/2,turn-PI/2,28,g.RED if left>0.25 else g.WHITE,3)

func _blade_lane(g,start,end,radius,returning):
	var length=start.distance_to(end)
	if length<1: return
	var axis=start.direction_to(end)
	var edge=axis.orthogonal()*radius
	g.draw_line(start,end,Color(g.RED,0.13),radius*2)
	for side in SIDES:
		g.draw_line(start+edge*side,end+edge*side,Color(g.RED,0.58),1.5)
	if length<46: return
	var a=start+axis*19
	var b=end-axis*16
	g.draw_dashed_line(a,b,g.INK,5,8)
	g.draw_dashed_line(a,b,g.RED,2,8)
	if length<72: return
	var point=start.lerp(end,0.62)
	g.night.forms.chevron(g,point,axis,7,g.WHITE)
	if returning: g.night.forms.chevron(g,point-axis*11,axis,7,g.GOLD)

# Two hand-drawn angles and their quarter turns. Cache the spent palette
# separately so a harmless returning blade never flashes dangerous red.
func _blade_frames(g,frames,hue):
	frames.resize(4)
	for i in 2:
		var image=g.Pixels.bitmap(BLADES[i],hue)
		frames[i]=ImageTexture.create_from_image(image)
		image.rotate_90(CLOCKWISE)
		frames[i+2]=ImageTexture.create_from_image(image)

# The marker predicts a cut, never a safe place to stand. Draw it before
# the lane and the blade so the warning and the parry ring take priority.
func _cut_marks(g,b):
	var previous=null
	for foe in g.night.creatures.reaver.targets(g,b):
		if _cut_mark==null: _cut_mark=g.Pixels.texture(CUT_MARK,g.MINT)
		var best=-INF
		var badge=foe.p
		for dir in BADGE_DIRS:
			var point=foe.p+dir*(foe.r+24)
			if not g.FIELD.has_point(point): continue
			var path=Geometry2D.get_closest_point_to_segment(point,b.p,b.home)
			var gap=minf(point.distance_squared_to(path),point.distance_squared_to(g.hero))
			if previous!=null: gap=minf(gap,point.distance_squared_to(previous))
			if gap>best:
				best=gap
				badge=point
			if gap>=36*36: break
		var axis=badge.direction_to(foe.p)
		g.sprite(_cut_mark,badge,2)
		g.night.forms.chevron(g,(badge+axis*18).round(),axis,5,g.MINT)
		previous=badge

func reaver_cut(g,f,t):
	var along=Vector2.from_angle(f.a)
	var edge=along.rotated(-0.72)
	var spread=1-pow(1-t,3)
	var alpha=minf(1,2.5*(1-t))
	var hue=Color(f.c,alpha)
	var white=Color(g.WHITE,alpha)
	var ink=Color(g.INK,alpha)
	# Split the two halves of a single slash, then shed square sparks.
	for side in SIDES:
		var base=f.p+edge.orthogonal()*(side*spread*11)
		var start=(base+edge*(side*f.r*t)).round()
		var end=(base+edge*(side*(f.r+8+spread*16))).round()
		g.draw_line(start,end,ink,9)
		g.draw_line(start,end,hue,6)
		g.draw_line(start,start.lerp(end,0.76),white,3)
		if g.subtle: continue
		for i in 3:
			var chip=base+along*(i*10*spread)+edge*side*(i*6+spread*17)
			var p=(chip+edge.orthogonal()*side*(8+i*4)*spread).round()
			g.draw_rect(Rect2(p-Vector2(3,3),Vector2(7,7)),ink)
			g.draw_rect(Rect2(p-Vector2(1,1),Vector2(4,4)),white if i==1 else hue)
	if t<0.4:
		var size=14*(1-2.5*t)
		g.diamond(f.p,size,hue)
		g.diamond(f.p,size*0.6,white)

func reaver_blade(g,b):
	var r=g.night.creatures.by_id.reaver
	var spent=b.get("spent",false)
	var outbound=b.stage=="out"
	var target=b.tip if outbound else b.home
	var frames=_spent_blades if spent else _blades
	if frames.is_empty(): _blade_frames(g,frames,g.PALE if spent else g.RED)
	var p=b.p.round()
	if not spent:
		if not outbound: _cut_marks(g,b)
		_blade_lane(g,b.p,target,r.radius,not outbound)
		if b.stage=="wait": _blade_clock(g,p,r.radius,b.left/r.pause)
		elif outbound: g.diamond(target,5,g.RED)
		if not g.subtle:
			var spin=g.elapsed*14
			for side in SIDES:
				var angle=spin+PI*0.5*side
				g.draw_arc(p,14,angle-1.1,angle,6,Color(g.RED,0.78),3)
	var index=floori(g.elapsed*(10 if g.subtle else 18))%4
	g.sprite(frames[index],p,2,Color("8ea9cbba") if spent else g.WHITE)

# Gold predicts a break. The mint shield and timer only appear on contact.
# Keep this marker off the flight path or hammer shaft and the red rim.
func _shield_preview(g,e,beetle,hammer=false):
	if hammer and _hammer_shield==null:
		# A solid gold face stays readable over grass and the red countdown.
		var rows=[]
		for row in g.impact_art.BROKEN_SHIELD: rows.append(row.replace("a","w").replace("c","a"))
		_hammer_shield=g.Pixels.texture(rows,g.GOLD)
	elif not hammer and _gold_shield==null: _gold_shield=g.Pixels.texture(g.impact_art.BROKEN_SHIELD,g.GOLD)
	var end=e.slam if hammer else e.lock
	var best=-INF
	var side=Vector2.DOWN
	for dir in BADGE_DIRS:
		var p=beetle.p+dir*(beetle.r+39)
		if not g.FIELD.has_point(p): continue
		var path=Geometry2D.get_closest_point_to_segment(p,e.p,end)
		var gap=minf(p.distance_squared_to(path),p.distance_squared_to(g.hero))
		if hammer:
			var rim_gap=absf(p.distance_to(end)-g.SLAM_RADIUS)
			gap=minf(gap,4*rim_gap*rim_gap)
			for plant in g.glade.patches:
				gap=minf(gap,p.distance_squared_to(plant))
		if gap>best:
			best=gap
			side=dir
		if gap>=46*46: break
	var badge=(beetle.p+side*(beetle.r+39)).round()
	g.sprite(_hammer_shield if hammer else _gold_shield,badge,2)
	g.night.forms.chevron(g,badge-side*21,-side,5,g.MINT)

func hammer_shields(g,guard) -> bool:
	var ready=false
	for target in g.enemies:
		if g.night.hammer.can_break(g,guard,target):
			_shield_preview(g,guard,target,true)
			ready=true
	return ready

func _swoop(g,e,r):
	var beetle=g.night.creatures.bat.preview(g,e)
	if beetle!=null: _shield_preview(g,e,beetle)
	# Only the remaining segment is dangerous. The two rounded ends follow
	# the same swept contact radius as the bat, including at a clipped wall.
	var start=e.launch if e.windup>0 else e.p
	var radius=e.r+g.PLAYER_RADIUS
	var length=start.distance_to(e.lock)
	var left=clampf(e.windup/r.windup,0,1)
	var light=g.GOLD if left>0.25 else g.WHITE
	var rim=Color(g.RED,0.86)
	if length<1:
		_arc(g,start,radius,rim)
		return
	var axis=start.direction_to(e.lock)
	var normal=axis.orthogonal()
	var angle=axis.angle()
	g.draw_line(start,e.lock,Color(g.RED,0.09 if left>0.25 else 0.16),radius*2)
	for side in SIDES:
		var edge=normal*side*radius
		g.draw_line(start+edge,e.lock+edge,g.INK,4)
		g.draw_line(start+edge,e.lock+edge,rim,2)
		var end=e.lock if side>0 else start
		var a=angle-PI*0.5*side
		g.draw_arc(end,radius,a,a+PI,16,g.INK,4)
		g.draw_arc(end,radius,a,a+PI,16,rim,2)
	# Keep the claws visible and the arrowhead fixed as the clock fills.
	if length<=24: return
	var tail=start+axis*18
	g.draw_line(tail,e.lock,g.INK,6)
	g.draw_line(tail,e.lock,g.RED,3)
	if e.windup>0: g.draw_line(tail,tail.lerp(e.lock,1-left),light,2)
	g.night.forms.chevron(g,e.lock,axis,8,light)

func _bell(g,hue):
	if hue==g.MINT:
		if _tower_bell==null: _tower_bell=g.Pixels.texture(BELL,hue)
		return _tower_bell
	if _gold_bell==null: _gold_bell=g.Pixels.texture(BELL,g.GOLD)
	return _gold_bell

# Keep the badge inside the safe area, clear of the hunter and tower crown.
func _bell_site(g,center,inner,tower):
	var best=-INF
	var pos=center
	for dir in BADGE_DIRS:
		var p=center+dir*(inner-18)
		if not g.FIELD.grow(12).has_point(p): continue
		var gap=p.distance_squared_to(g.hero)
		if tower!=null:
			var stem=Geometry2D.get_closest_point_to_segment(p,tower.p,tower.p+Vector2.UP*45)
			gap=minf(gap,p.distance_squared_to(stem))
		if gap>=38*38: return p
		if gap>best:
			best=gap
			pos=p
	return pos

func _chime(g,e,r):
	var chime=g.night.creatures.chime
	var tower=chime.tower(g,e)
	var held=chime.progress(e)
	var hue=g.MINT if tower!=null else g.GOLD
	var p=_bell_site(g,e.lock,r.inner,tower)
	var ready=held>=1.0
	# The outer red telegraph still hurts, even when a tower holds the center.
	if ready and not g.subtle: g.draw_circle(e.lock,r.inner-4,Color(hue,0.09))
	for s in SIDES:
		var angle=0.0 if s>0 else PI
		if held>0:
			var span=held*0.87
			_arc(g,e.lock,r.inner-9,hue,angle-span,angle+span)
		if ready:
			var near=p+Vector2.RIGHT*s*15
			var offset=0 if g.subtle else roundi(sin(g.elapsed*16)*2)
			g.draw_arc(near,6+offset,angle-0.9,angle+0.9,6,g.INK,6)
			g.draw_arc(near,6+offset,angle-0.9,angle+0.9,6,hue,3)
	g.sprite(_bell(g,hue),p,2,Color.WHITE if ready else g.PALE.darkened(0.25))

func chime_return(g,f,t):
	var alpha=minf(1,(1-t)*4)
	var travel=minf(1,t*1.6)
	var axis=f.p.direction_to(f.to)
	var pulse=f.p.lerp(f.to,travel)
	var tail=f.p.lerp(f.to,t*t)
	if tail.distance_squared_to(pulse)>4:
		g.draw_line(tail,pulse,Color(g.INK,alpha),6)
		g.draw_line(tail,pulse,Color(f.c,alpha),3)
	if travel<1:
		g.sprite(_bell(g,f.c),pulse,2)
		if not g.subtle:
			for i in 2:
				var angle=axis.angle()
				g.draw_arc(pulse,19+8*i,angle-0.8,angle+0.8,8,f.c,3)
	else:
		var spread=(t-0.625)/0.375
		g.draw_arc(f.to,12+spread*f.r*0.6,0,TAU,24,Color(f.c,alpha),3)
		g.diamond(f.to,13*alpha,Color(g.WHITE,alpha))

# The bolt belongs to the beast. After lock only this badge remains, even
# if the tower is replaced. Draw it beneath the shell link and fuse clock.
func _tower_badge(g,e,axis=Vector2.ZERO):
	var hue=g.HUES[g.STAG]
	for dir in BADGE_DIRS:
		if dir.dot(axis)>0.86: continue
		var p=e.p+dir*(e.r+(20 if dir==Vector2.DOWN else 28))
		if not g.FIELD.has_point(p) or p.distance_squared_to(g.hero)<32*32: continue
		g.sprite(_sweep_icon(g,hue),p.round(),3,hue)
		return

func tower_lure(g,e):
	# Immobilised enemies skip target selection and may still hold an old site.
	if e.ice>0 or e.get("bound_until",0)>g.elapsed: return
	var axis=e.p.direction_to(e.tower_target)
	_tower_badge(g,e,axis)
	var start=e.p+axis*(e.r+16)
	# Stop short of the life ring, or above the antlers for a vertical lure.
	var end=e.tower_target-axis*(65 if axis.y>0.83 else 34)
	var gap=(end-start).dot(axis)
	if gap<14: return
	var hue=g.HUES[g.STAG]
	var span=minf(64,gap)
	var offset=0.5 if g.subtle else fposmod(g.elapsed*1.9,1.0)
	var tail=start+axis*(gap-span)*offset
	if gap>span:
		g.draw_dashed_line(start,end,g.INK,4,6)
		g.draw_dashed_line(start,end,hue,2,6)
	if _lure_arc.is_empty(): _lure_arc.resize(5)
	var bend=axis.orthogonal()*minf(5,span*0.1)
	_lure_arc[0]=tail.round()
	_lure_arc[1]=(tail+axis*span*0.34+bend).round()
	_lure_arc[2]=(tail+axis*span*0.46-bend).round()
	_lure_arc[3]=(tail+axis*span*0.64).round()
	_lure_arc[4]=(tail+axis*span).round()
	g.draw_polyline(_lure_arc,g.INK,6)
	g.draw_polyline(_lure_arc,hue,3)
	g.night.forms.chevron(g,_lure_arc[4],axis,6,g.WHITE)

func _shell_link(g,bomb,beetle):
	# Keep the blast perimeter above this cue. Brackets identify the fuse
	# even when its partner is too close to draw the link between them.
	var axis=bomb.p.direction_to(beetle.p)
	var a=bomb.p+axis*(bomb.r+4)
	var b=beetle.p-axis*(beetle.r+4)
	if (b-a).dot(axis)>10:
		g.draw_line(a,b,g.INK,6)
		g.draw_dashed_line(a,b,g.GOLD,3,5)
		var progress=0.6 if g.subtle else fposmod(g.elapsed*2,1.0)
		g.night.forms.chevron(g,a.lerp(b,progress),axis,5,g.GOLD)
	for side in SIDES:
		var tip=(bomb.p+Vector2.RIGHT*side*(bomb.r+4)).round()
		g.night.forms.chevron(g,tip,Vector2.LEFT*side,7,g.MINT)
	var front=beetle.dir
	var cross=front.orthogonal()
	var p=beetle.p+Vector2.DOWN*2*sin(g.elapsed*7+beetle.phase)+front*(beetle.r+5)
	var crack=PackedVector2Array([p-front*6-cross*7,p+front*3-cross*2,p-front*3+cross*2,p+front*6+cross*7])
	g.draw_polyline(crack,g.INK,7)
	g.draw_polyline(crack,g.WHITE,3)

func open_shell(g,e):
	# The same split shield as the last elite clash, with its own clock.
	if _shield==null: _shield=g.Pixels.texture(g.impact_art.BROKEN_SHIELD,g.MINT)
	var p=(e.p+Vector2.UP*(e.r+34)).round()
	if p.y<92 or (p.distance_to(g.hero)<48 and e.p.y<562):
		p=(e.p+Vector2.DOWN*(e.r+29)).round()
	g.sprite(_shield,p,2)
	var left=(e.shell_until-g.elapsed)/g.night.creatures.by_id.beetle.opening
	g.draw_rect(Rect2(p.x-18,p.y+10,36,7),g.INK)
	g.draw_rect(Rect2(p.x-16,p.y+12,ceili(32*clampf(left,0,1)),3),g.MINT)

func shell_break(g,f,t):
	# Split the front arc into two gold plates peeling off its normal.
	var spread=1.0-pow(1.0-t,3)
	var fade=minf(1.0,3.0*(1.0-t))
	var face=Vector2.from_angle(f.a)
	var p=f.p+face*(f.r+5)
	var hue=Color(g.GOLD,fade)
	for side in SIDES:
		var wing=face.orthogonal()*side
		var origin=f.p+wing*spread*(11 if g.subtle else 26)
		var angle=f.a+side*(0.52+0.5*spread)
		g.draw_arc(origin,f.r+5,angle-0.43,angle+0.43,6,Color(g.INK,fade),8)
		g.draw_arc(origin,f.r+5,angle-0.43,angle+0.43,6,hue,4)
		if g.subtle: continue
		for i in 3:
			var at=(p+wing*spread*(21+i*14)+face*spread*(21-i*16)-Vector2.DOWN*13*sin(t*PI)).round()
			g.draw_rect(Rect2(at-Vector2(5,4),Vector2(10,8)),Color(g.INK,fade))
			g.draw_rect(Rect2(at-Vector2(3,2),Vector2(6,4)),hue if i!=1 else Color(f.c,fade))
	g.diamond(p,10*(1-t),Color(g.WHITE,fade))

func _arc(g,p,radius,color,start=0.0,end=TAU):
	g.draw_arc(p,radius,start,end,48,g.INK,6)
	g.draw_arc(p,radius,start,end,48,color,3)

func _ice_chip(g,p,dir,alpha):
	if p.distance_squared_to(g.hero)<26*26: return
	if _fuse_shard==null: _fuse_shard=g.Pixels.texture(FUSE_SHARD,g.HUES[g.CROW])
	g.sprite(_fuse_shard,p,2,Color(Color.WHITE,alpha),dir.x<0)

func frost_fuse(g,f,t):
	var spread=1.0-pow(1.0-t,3)
	var fade=minf(1.0,2.5*(1.0-t))
	for i in 4:
		var dir=Vector2.from_angle((i+0.5)*PI*0.5)
		var at=(f.p+dir*(f.r+12+spread*(12 if g.subtle else 35))).round()
		if not g.subtle:
			var tail=(at-dir*(1-t)*18).round()
			g.draw_line(tail,at,Color(f.c,fade),3)
			g.draw_rect(Rect2(tail+dir.orthogonal()*7,Vector2(4,4)),Color(g.WHITE,fade))
		_ice_chip(g,at,dir,fade)

func _zone(g,p,radius,inner,left,bomb_radius=0.0,delayed=false):
	var wash=Color(g.RED,0.19 if left<0.25 else 0.11)
	if inner>0:
		# Keep the safe center clear even when other warnings overlap it.
		g.draw_arc(p,(radius+inner)*0.5,0,TAU,64,wash,radius-inner)
		_arc(g,p,inner,g.RED)
	else:
		g.draw_circle(p,radius,wash)
	_arc(g,p,radius,g.RED)
	var light=g.WHITE if left<0.25 else g.GOLD
	# The ice moves with the fuse, never with the red damage boundary.
	# Keep crystals on the diagonals, away from the shield-link arrows.
	var countdown=lerpf(maxf(inner,bomb_radius)+5.0,radius-(17 if delayed else 5),left)
	_arc(g,p,countdown,g.HUES[g.CROW] if delayed else light)
	if delayed and countdown>36:
		for i in 4:
			var axis=Vector2.from_angle((i+0.5)*PI*0.5)
			_ice_chip(g,p+axis*countdown,axis,1.0)
	var count=8 if bomb_radius>0 else 4
	for i in count:
		var dir=Vector2.from_angle(TAU*i/count)
		var tip=p+dir*(radius-7)
		g.draw_line(tip,tip+dir*12,g.RED,4)
		if bomb_radius>0:
			for side in SIDES:
				g.draw_line(tip,tip+dir.rotated(side*0.72)*9,light,3)

func jump_lift(g,e):
	var room=maxf(0.0,minf(e.launch.y,e.lock.y)-g.FIELD.position.y)
	return minf(room,clampf(e.launch.distance_to(e.lock)*0.22,24,60))

func _jump(g,e,r):
	# Only the endpoint can spring a trap. The path stays gold across grass.
	var lift=jump_lift(g,e)
	var progress=1.0-e.charge/r.duration if e.charge>0 else 0.0
	for i in 10:
		var t=i*0.1
		if t<progress: continue
		var u=t+0.06
		var a=e.launch.lerp(e.lock,t)+Vector2.UP*(4*lift*t*(1-t))
		var b=e.launch.lerp(e.lock,u)+Vector2.UP*(4*lift*u*(1-u))
		g.draw_line(a,b,g.INK,5)
		g.draw_line(a,b,g.GOLD,2)

func _snare_zone(g,p,radius,left,kind):
	# Inward teeth and a tick also distinguish the safe landing by shape.
	if _check==null: _check=g.Pixels.texture(CAUGHT,g.MINT)
	var hue=g.MINT
	if kind=="wire": hue=g.HUES[g.STAG]
	elif kind=="ice": hue=g.HUES[g.CROW]
	elif kind=="fire" or kind=="both": hue=g.GOLD
	if not g.subtle: g.draw_circle(p,radius,Color(g.MINT,0.10))
	_arc(g,p,radius,g.MINT)
	_arc(g,p,radius-7,g.WHITE,-PI/2,-PI/2+TAU*left)
	for i in 4:
		var dir=Vector2.from_angle(PI*0.25+i*PI*0.5)
		g.night.forms.chevron(g,p+dir*(radius-12),-dir,8,hue)
	var badge=p+Vector2.UP*radius
	if badge.y<g.FIELD.position.y: badge=p+Vector2.DOWN*radius
	if badge.distance_to(g.hero)<36:
		badge=p+Vector2.RIGHT*(radius if p.x<g.CENTER.x else -radius)
	g.sprite(_check,badge,3)

func snared(g,e):
	# Bind the legs while keeping the spider's eyes and health visible.
	var p=e.p.round()+Vector2.DOWN*7
	for s in SIDES:
		var d=Vector2(18,s*7)
		g.draw_line(p-d,p+d,g.INK,6)
		g.draw_line(p-d,p+d,g.MINT,3)
		g.diamond(p+d,3,g.WHITE)
	g.diamond(p,5,g.INK)
	g.diamond(p,3,g.WHITE)

# Rasterize the sagging cross threads once on a two-pixel grid. Knots
# stay fixed on the ground even as the outer lifetime ring runs down.
func _weave():
	var img=Image.create(77,77,false,Image.FORMAT_RGBA8)
	var hot=Image.create(77,77,false,Image.FORMAT_RGBA8)
	var mid=Vector2(38,38)
	for i in 8:
		var a=Vector2.from_angle(i*PI/4)
		var b=Vector2.from_angle((i+1)*PI/4)
		for radius in [8,16,25,36]:
			var start=mid+a*radius
			var end=mid+b*radius
			var sag=mid+(a+b)*radius*0.35
			for j in 41:
				var t=j/40.0
				var point=start.lerp(sag,t).lerp(sag.lerp(end,t),t)
				var thread=Color("898cd8") if j<5 or j>35 else Color("6269ac")
				var texel=Vector2i(point.round())
				img.set_pixelv(texel,thread)
				hot.set_pixelv(texel,Color("ff792e"))
		for j in 39:
			var point=Vector2i((mid+a*j).round())
			var hue=Color("969fe3") if i%2==0 else Color("afb9f1")
			if j==16 or j==25 or j==36: hue=Color("e0eaff")
			img.set_pixelv(point,hue)
			hot.set_pixelv(point,Color("ffe387") if j%4==0 else Color("ffbb49"))
	_web_hot=ImageTexture.create_from_image(hot)
	return ImageTexture.create_from_image(img)

func web_floor(g,web):
	if _web_mat==null: _web_mat=_weave()
	var p=web.p.round()
	var radius=web.rules.radius
	var left=clampf((web.until-g.elapsed)/web.rules.duration,0,1)
	var alpha=0.32+0.68*minf(1,left*5)
	var occupied=web.count>0
	var tint=Color("affff5") if occupied else Color.WHITE
	var hue=g.MINT if occupied else Color("bbbcff")
	var scale=radius/38.0
	g.draw_circle(p,radius,Color(Color("151539"),0.56*alpha))
	g.sprite(_web_mat,p+Vector2.DOWN*2,scale,Color(g.INK,alpha))
	g.sprite(_web_mat,p,scale,Color(tint,0.86*alpha))
	g.draw_arc(p,radius,0,TAU,48,Color(Color("4c5180"),alpha),2)
	if left>0: g.draw_arc(p,radius,-PI/2,TAU*left-PI/2,48,Color(hue,alpha),2)
	if g.subtle: return
	# A short ripple follows the landing. The solid boundary never moves.
	var age=g.elapsed-web.born_at
	if age<0.28:
		var t=clampf(age/0.28,0,1)
		g.draw_arc(p,radius*(0.28+0.72*t),0,TAU,32,Color(hue,1-t),3)
	for i in 8:
		var axis=Vector2.from_angle(i*PI/4)
		var knot=(p+axis*radius).round()
		g.draw_rect(Rect2(knot-Vector2(3,3),Vector2(6,6)),Color(g.INK,alpha))
		g.draw_rect(Rect2(knot-Vector2(2,2),Vector2(4,4)),Color(hue,alpha))
		var glint=fposmod(age*0.68+i*0.375,1.0)
		if glint>0.32: continue
		var at=(p+axis*radius*(0.34+glint*1.7)).round()
		g.draw_rect(Rect2(at-Vector2(2,2),Vector2(4,4)),Color(g.WHITE,alpha*sin(glint*PI/0.32)))

func web_feet(g,p,r,hunter):
	if _web_hunter==null:
		_web_hunter=g.Pixels.texture(WEB_KNOT,g.GOLD)
		_web_runner=g.Pixels.texture(WEB_KNOT,g.MINT)
	var foot=p+Vector2.DOWN*(r+11 if hunter else r+4)
	g.sprite(_web_hunter if hunter else _web_runner,foot,2)

# Mark just the contact knot. The perimeter still belongs to the web timer.
func web_ready(g,web,point):
	if _charge_ember==null: _charge_ember=g.Pixels.texture(CHARGE_EMBER,g.FLAME)
	var at=point.round()
	var side=Vector2.UP if at.y<=web.p.y else Vector2.DOWN
	var lift=0 if g.subtle else roundi(2*sin(g.elapsed*12))
	var badge=at+side*(23+lift)
	if badge.distance_squared_to(g.hero)<32*32 or not g.FIELD.grow(-16).has_point(badge):
		badge=at-side*(23+lift)
	g.sprite(_charge_ember,badge,2)
	g.diamond(at,8,g.INK)
	g.diamond(at,6,g.GOLD)
	g.diamond(at,3,g.FLAME)

# A bright stitch runs from the actual impact to the hub, then branches
# only towards the positions captured when the runners caught fire.
func _web_stitch(g,a,b,t):
	if t<0 or t>=1.45: return
	var h=a.lerp(b,minf(t,1)).round()
	var tail=a.lerp(b,clampf(t-0.54,0,1)).round()
	var alpha=minf(1,(1.45-t)*2.3)
	g.draw_line(tail,h,Color(Color("bf442c"),alpha),7)
	g.draw_line(tail,h,Color(g.GOLD,alpha),3)
	g.draw_rect(Rect2(h-Vector2(3,3),Vector2(6,6)),Color(g.WHITE,alpha))
	if not g.subtle:
		var flame=h-Vector2(0,7)
		g.sprite(_charge_ember,flame,1,Color(Color.WHITE,alpha),a.x>b.x)

func web_burn(g,web):
	var t=(g.elapsed-web.burn_at)/web.rules.flash
	if t<0 or t>=1: return
	# A pre-cast wall may consume the web before its first visible frame.
	if _web_mat==null: _web_mat=_weave()
	if _charge_ember==null: _charge_ember=g.Pixels.texture(CHARGE_EMBER,g.FLAME)
	var p=web.burn_p.round()
	var scale=web.rules.radius/38.0
	var origin=(p-Vector2.ONE*38.5*scale).round()
	var point=(web.contact-origin)/scale
	var alpha=clampf((1-t)*2.2,0,1)
	# Reveal the hot copy of the same pixel threads outwards from the
	# contact texel. No new textures are generated during the animation.
	var size=ceilf(2+t*122)
	var region=Rect2(point.floor()-Vector2.ONE*size,Vector2.ONE*size*2).intersection(Rect2(0,0,77,77))
	g.sprite(_web_mat,p,scale,Color(Color.WHITE,0.65*alpha))
	if region.has_area():
		var dest=Rect2(origin+region.position*scale,region.size*scale)
		g.draw_texture_rect_region(_web_hot,dest,region,Color(Color.WHITE,alpha))
	_web_stitch(g,web.contact,p,t/0.27)
	var spread=(t-0.27)/0.36
	for i in web.embers.size():
		var target=web.embers[i]
		_web_stitch(g,p,target,spread)
		if spread<1: continue
		var age=(t-0.63)/0.37
		for side in SIDES:
			var spark=target+Vector2(side*(10+age*18),-12-age*21)
			g.draw_rect(Rect2(spark.round(),Vector2(4,6)),Color(g.GOLD,alpha))
	if g.subtle or spread<=0: return
	# Small tongues follow the eight spokes even when the player escapes
	# by burning an empty web. Keep these well below the hit flashes.
	for i in 8:
		var progress=clampf(spread*0.79-i%3*0.09,0,1)
		if progress<=0: continue
		var tip=p+Vector2.from_angle(i*PI/4)*web.rules.radius*progress
		g.sprite(_charge_ember,tip.round()-Vector2(0,6),1,Color(Color.WHITE,alpha),i%2==0)

func web_catch(g,f,t):
	var alpha=minf(1.0,(1-t)*3)
	var shade=Color(f.c,alpha)
	var spread=1.0-pow(1.0-t,3)
	var radius=lerpf(f.r,22.0,spread)
	var prev=f.p+Vector2.RIGHT*radius
	for i in range(1,9):
		var axis=Vector2.from_angle(TAU*i/8.0)
		var vertex=(f.p+axis*radius).round()
		var point=f.p.direction_to(prev.lerp(vertex,0.5))*(radius*0.76)+f.p
		g.draw_line(prev,point,shade,2)
		g.draw_line(point,vertex,shade,2)
		prev=vertex
		if g.subtle: continue
		if _leaf==null: _leaf=g.Pixels.texture(LEAF,g.MINT)
		var leaf=f.p+axis*(22+spread*(23+10*(i%3)))-Vector2.DOWN*21*sin(t*PI)
		g.sprite(_leaf,leaf,2,Color(Color.WHITE,alpha),axis.x<0)
		g.diamond(vertex,3,Color(g.WHITE,alpha))

func _heal(g,e,r,left):
	if not e.has("patient") or e.patient.hp<=0: return
	var target=e.patient.p
	var axis=e.p.direction_to(target)
	var distance=e.p.distance_to(target)
	var a=e.p+axis*minf(e.r+3,distance*0.25)
	var b=target-axis*minf(e.patient.r,distance*0.25)
	g.draw_line(a,b,g.INK,5)
	g.draw_line(a,b,g.MINT,2)
	if g.night.creatures.heal_cut.open(g,e):
		# The four corners bound the exact strip. Neither thin tail is playable.
		var start=e.p+axis*r.margin
		var end=target-axis*r.margin
		var tick=minf(10,(distance-2*r.margin)*0.4)
		g.draw_line(start,end,Color(g.MINT,0.15),r.width*2)
		g.draw_line(start,end,g.INK,8)
		g.draw_line(start,end,g.MINT,4)
		for side in SIDES:
			var inward=axis.orthogonal()*side
			for tip in SIDES:
				var corner=(start if tip<0 else end)-inward*r.width
				var edge=corner-axis*tip*tick
				var foot=corner+inward*minf(8,r.width)
				g.draw_line(corner,edge,g.INK,6)
				g.draw_line(corner,foot,g.INK,6)
				g.draw_line(corner,edge,g.MINT,3)
				g.draw_line(corner,foot,g.MINT,3)
		var site=g.tower_cut_site()
		if site!=null: _tower_site(g,site,axis)
	# The pulse reaches the patient on the last frame of the heal.
	var pulse=b.lerp(a,left).round()
	if distance>50: g.night.forms.chevron(g,pulse,axis,7,g.WHITE)
	else: g.diamond(pulse,4,g.WHITE)
	var p=target.round()+Vector2(13 if axis.x>=0 else -13,-13)
	g.draw_line(p-Vector2(9,0),p+Vector2(9,0),g.INK,8)
	g.draw_line(p-Vector2(0,9),p+Vector2(0,9),g.INK,8)
	g.draw_line(p-Vector2(8,0),p+Vector2(8,0),g.MINT,4)
	g.draw_line(p-Vector2(0,8),p+Vector2(0,8),g.MINT,4)

# Opposing pixel blades bracket the cut. Leave the arrow's centre line
# open, including when the projectile passes through the mark.
func arrow_cut(g,point,dir):
	var lift=0 if g.subtle else roundi(1.5*sin(g.elapsed*15))
	var normal=dir.orthogonal()
	for side in SIDES:
		for wing in SIDES:
			for i in 4:
				var p=(point+normal*side*(8+3*i+lift)+dir*wing*(2+3*i)).round()
				g.draw_rect(Rect2(p-Vector2(3,3),Vector2(7,7)),g.INK)
				g.draw_rect(Rect2(p-Vector2(2,2),Vector2(5,5)),g.WHITE if i==0 else g.GOLD)

# Keep the direction mark outside the incoming arrow's 14 px parry ring.
# The reflected arrow uses the same stepped point, with longer red barbs.
func _fox_tip(g,tip,dir,ready):
	var cross=dir.orthogonal()
	var steps=4 if ready else 6
	for layer in 2:
		var width=4 if layer==0 else 2
		var block=Vector2.ONE*width
		for i in steps:
			var hue=g.GOLD if i>0 else g.WHITE
			if not ready and i>=4: hue=g.HUES[g.FOX]
			for side in SIDES:
				if i==0 and side>0: continue
				var at=(tip-dir*i*3+cross*side*i*2).round()
				g.draw_rect(Rect2(at-block,block*2+Vector2.ONE),g.INK if layer==0 else hue)

func fox_return_ready(g,b):
	if b.v==Vector2.ZERO: return
	var dir=-b.v.normalized()
	var tip=(b.p+dir*35).round()
	var tail=(b.p+dir*21).round()
	g.draw_line(tail,tip,g.INK,7)
	g.draw_line(tail,tip,g.GOLD,3)
	_fox_tip(g,tip,dir,true)

func fox_return(g,e):
	var tip=(e.p+e.dir*9).round()
	var span=minf(e.origin.distance_to(e.p),42 if g.subtle else 60)
	var tail=(e.p-e.dir*span).round()
	g.draw_line(tail,tip,g.INK,9)
	g.draw_line(tail,tip,g.HUES[g.FOX],6)
	g.draw_line(tail.lerp(tip,0.28).round(),tip,g.GOLD,4)
	g.draw_line(tail.lerp(tip,0.58).round(),tip,g.WHITE,2)
	if span>28:
		for side in SIDES:
			var wing=e.dir.orthogonal()*side
			var notch=(e.p-e.dir*18).round()
			var end=(notch-e.dir*10+wing*7).round()
			g.draw_line(notch,end,g.INK,7)
			g.draw_line(notch,end,g.FLAME,4)
	_fox_tip(g,tip,e.dir,false)

# Split at the actual entry point, so the next arrow position stays visible
# even when several enemies are struck in a single frame.
func fox_return_hit(g,f,t):
	var dir=Vector2.from_angle(f.a)
	var spread=1-pow(1-t,3)
	var alpha=minf(1,2*(1-t))
	var center=f.to.lerp(f.p,spread*0.6)
	for side in SIDES:
		var normal=dir.orthogonal()*side
		var start=(center+normal*(4+t*f.r)).round()
		var end=(center+normal*(10+spread*(f.r+9))+dir*spread*12).round()
		g.draw_line(start,end,Color(g.INK,alpha),8)
		g.draw_line(start,end,Color(f.c,alpha),5)
		g.draw_line(start,start.lerp(end,0.65),Color(g.WHITE,alpha),2)
		if g.subtle: continue
		for i in 2:
			var at=(end+dir*(i*21-11)*spread+normal*i*7).round()
			g.draw_rect(Rect2(at-Vector2(3,3),Vector2(7,7)),Color(g.INK,alpha))
			g.draw_rect(Rect2(at-Vector2(2,2),Vector2(5,5)),Color(g.FLAME if i else g.WHITE,alpha))

func _tower_site(g,site,axis):
	# Bracket the actual foot of the tower. Keep the icon off the pulse.
	var hue=g.HUES[g.STAG]
	if _tower_mark==null: _tower_mark=g.Pixels.texture(TOWER_MARK,hue)
	var side=axis.orthogonal()
	if (site-g.hero).dot(side)<0: side=-side
	if not g.FIELD.grow(-12).has_point(site+side*40): side=-side
	var lift=0 if g.subtle else roundi(2*sin(g.elapsed*12))
	g.sprite(_tower_mark,(site+side*(40+lift)).round(),2)
	for s in SIDES:
		g.night.forms.chevron(g,(site+side*s*8).round(),-side*s,6,hue)

func tower_cut(g,f,t):
	# The arc originates at the crystal, not the ground contact. Keep the
	# full path readable under low FX without moving sparks or side flashes.
	var tip=f.p.round()+Vector2.UP*45
	var axis=Vector2.from_angle(f.a)
	var alpha=minf(1,(1-t)*2)
	var hue=Color(f.c,alpha)
	var light=Color(g.WHITE,alpha)
	if _arc_nodes.is_empty(): _arc_nodes.resize(8)
	for side in SIDES:
		var end=(f.to if side<0 else f.to+axis*f.arc).round()
		var width=minf(9,tip.distance_to(end)*0.09)
		var ray=tip.direction_to(end)
		var normal=ray.orthogonal()*side
		# A vertical link runs through the tower. Bend the lower fork
		# around its plinth so the crystal and both antlers stay visible.
		var bend=clampf((ray.y-0.7)/0.3,0,1)*width*3.6
		if normal.dot(g.CENTER-tip)>0: bend=-bend
		_arc_nodes[0]=tip
		_arc_nodes[7]=end
		for i in range(1,7):
			var offset=width*(1 if i%2 else -1)
			if not g.subtle: offset*=0.76+0.24*sin(i*3.7+t*13)
			var u=i/7.0
			_arc_nodes[i]=(tip.lerp(end,u)+normal*(offset+bend*sin(PI*u))).round()
		if width>1:
			g.draw_polyline(_arc_nodes,Color(g.INK,alpha),8)
			g.draw_polyline(_arc_nodes,hue,5)
			g.draw_polyline(_arc_nodes,light,2)
		var progress=minf(1,t*2.6)
		var spark=end
		if not g.subtle and progress<1:
			var step=progress*7
			var index=floori(step)
			spark=_arc_nodes[index].lerp(_arc_nodes[index+1],step-index)
		g.diamond(spark,8,hue)
		g.diamond(spark,4,light)
		if g.subtle or progress<1: continue
		for i in 4:
			var dir=Vector2.from_angle(i*PI*0.5+0.6)
			var p=(end+dir*(9+22*t)).round()
			g.draw_line(p,p+dir*7,hue,4)
			g.draw_rect(Rect2(p-Vector2(2,2),Vector2(4,4)),light)

func heal_cut(g,f,t):
	# The snapped halves recoil toward the original endpoints, but their
	# light now travels to the hunter, even if a dash carried them away.
	var axis=Vector2.from_angle(f.a)
	var snap=1.0-pow(maxf(0,1-2*t),2)
	var fade=clampf(3*(1-t),0,1)
	for side in SIDES:
		var end=f.to if side<0 else f.to+axis*f.arc
		var normal=axis.orthogonal()*side
		var shard=f.p.lerp(end,0.55)
		if snap<1:
			var tip=f.p.lerp(end,snap)+normal*(10*sin(snap*PI))
			g.draw_line(end,tip,Color(g.INK,1-snap),7)
			g.draw_line(end,tip,Color(f.c,1-snap),4)
			g.diamond(tip,5,Color(g.WHITE,1-snap))
		var spark=(shard.lerp(g.hero,t*t)+normal*sin(t*PI)*(10 if g.subtle else 30)).round()
		g.diamond(spark,8,Color(g.INK,fade))
		g.diamond(spark,6,Color(f.c,fade))
		g.diamond(spark,3,Color(g.WHITE,fade))
		if g.subtle: continue
		for i in 3:
			var ray=normal.rotated((i-1)*0.7)
			var pos=(f.p+ray*(23+snap*(20+8*i))).round()
			g.draw_rect(Rect2(pos-Vector2(2,2),Vector2(5,5)),Color(g.WHITE if i==1 else f.c,1-t))

func feather_guard(g,z):
	# One crest per live charge, away from the usual centre-line impact.
	if _fire_guard==null: _fire_guard=g.Pixels.texture(FIRE_GUARD,g.FLAME)
	var at=z.p+z.axis*0.72
	if at.distance_squared_to(g.hero)<42*42: at=z.p-z.axis*0.72
	g.sprite(_fire_guard,at,2)

func feather_target(g,b,point):
	var dir=b.v.normalized()
	var side=dir.orthogonal()
	var lift=0 if g.subtle else roundi(2*sin(g.elapsed*16))
	for s in SIDES:
		g.night.forms.chevron(g,point+side*s*(13+lift),-side*s,7,g.GOLD)
	g.diamond(point,11,g.INK)
	g.diamond(point,8,g.GOLD)
	g.diamond(point,4,g.WHITE)
	var distance=point.distance_to(b.p)
	if distance<44: return
	var start=point-dir*minf(distance-18,110)
	g.draw_dashed_line(start,point-dir*13,g.INK,5,6)
	g.draw_dashed_line(start,point-dir*13,g.GOLD,2,6)

func feather_burst(g,f,t):
	if _gold_feather==null: _gold_feather=g.Pixels.texture(FEATHER,g.GOLD)
	var dir=Vector2.from_angle(f.a)
	var alpha=minf(1,3*(1-t))
	var spread=1-pow(1-t,3)
	# Mark the actual blast limit on frame one. The broken wings peel
	# back against the incoming round, leaving the hot centre clear.
	for i in 8:
		var angle=i*TAU/8+f.a
		g.draw_arc(f.p,f.r,angle-0.29,angle+0.29,6,Color(g.GOLD,1-t),3)
		if g.subtle: continue
		var axis=Vector2.from_angle(angle)
		var ember=(f.p+axis*spread*f.r*(0.72+0.15*(i%2))-Vector2.DOWN*t*17).round()
		g.draw_rect(Rect2(ember-Vector2(4,4),Vector2(8,8)),Color(f.c,alpha))
		g.draw_rect(Rect2(ember-Vector2(2,7),Vector2(4,8)),Color(g.GOLD,alpha))
	for signum in SIDES:
		var at=f.p+(dir.orthogonal()*signum-dir*0.4)*(12+spread*f.r*0.48)
		at.y-=sin(t*PI)*12
		g.sprite(_gold_feather,at,2 if g.subtle else 3,Color(Color.WHITE,alpha),signum>0)
	var flash=maxf(0,1-t*2)
	if flash>0:
		g.diamond(f.p,25*flash,Color(f.c,flash))
		g.diamond(f.p,16*flash,Color(g.WHITE,flash))

# Draw behind the runner, never ahead of it or past the actual wall contact.
func fire_charge(g,e):
	var span=minf(g.night.fire_charge.rules.trail,(e.p-e.fire_origin).dot(e.dir))
	var cross=e.dir.orthogonal()
	var phase=0 if g.subtle else floori(g.elapsed*21)
	for d in range(floori((span-9)/5)*5,10,-5):
		var heat=1.0-d/span
		var flicker=(phase+floori(d/5))%3-1
		var at=(e.p-e.dir*d+cross*flicker*2).round()
		var size=Vector2.ONE*(3+roundi(heat*6))
		g.draw_rect(Rect2(at-size,size*2),Color("bb3c23"))
		size-=Vector2.ONE*2
		g.draw_rect(Rect2(at-size,size*2),g.FLAME if heat<0.5 else g.GOLD)
		if heat>0.64:
			g.draw_rect(Rect2(at-Vector2(2,2),Vector2(4,4)),g.WHITE)
		if not g.subtle and flicker!=0 and d>20:
			var spark=at+cross*flicker*12
			g.draw_rect(Rect2(spark.round()-Vector2(2,2),Vector2(4,4)),g.GOLD)

# The contact badge marks the hit site, separate from the small burn
# indicator. Low FX keeps this flame still and skips the sparks.
func charge_ember(g,f,t):
	if _charge_ember==null: _charge_ember=g.Pixels.texture(CHARGE_EMBER,g.FLAME)
	var alpha=minf(1,3*(1-t))
	var up=f.p.y>g.FIELD.position.y+f.r+42
	var lift=Vector2.UP if up else Vector2.DOWN
	var badge=f.p+lift*(f.r+23+(0 if g.subtle else 15*t))
	g.sprite(_charge_ember,badge,2,Color(Color.WHITE,alpha))
	if g.subtle: return
	var axis=Vector2.from_angle(f.a)
	for side in SIDES:
		var dir=axis.orthogonal()*side
		var spark=(f.p+dir*(f.r+21*t)+axis*(12*t)-Vector2.DOWN*(14*t)).round()
		g.draw_rect(Rect2(spark-Vector2(4,4),Vector2(8,8)),Color(f.c,1-t))
		g.draw_rect(Rect2(spark-Vector2(2,2),Vector2(4,4)),Color(g.GOLD,1-t))

# A hollow pair waits. Only a real lock fills the cores and turns them red.
# Mount the stars behind the runner, away from its lane and the wire shield.
func double_charge(g,e):
	if _charge_star==null: _charge_star=g.Pixels.texture(CHARGE_STAR,Color.WHITE)
	var locked=e.windup>0 or e.charge>0
	var axis=e.dir if locked else (Vector2.RIGHT if g.hero.x>=e.p.x else Vector2.LEFT)
	var best=-INF
	var badge=e.p
	var safe=g.FIELD.grow_individual(-21,-11,-21,-11)
	for side in BADGE_DIRS:
		var gap=e.r+(36 if side.x!=0 else 31)
		var site=(e.p+side*gap).clamp(safe.position,safe.end)
		if (site-e.p).dot(side)<gap-1: continue
		var score=-side.dot(axis)
		if e.has("fire_origin") and score>0.7: score-=1.5
		if site.distance_squared_to(g.hero)<42*42: score-=2
		if score>best:
			best=score
			badge=site.round()
	var hue=g.RED if locked else g.GOLD
	for i in e.duo_order:
		var at=badge+Vector2(20*i-10*(e.duo_order-1),0)
		g.sprite(_charge_star,at,2,hue)
		if locked: g.draw_rect(Rect2(at-Vector2(3,3),Vector2(6,6)),g.WHITE)

func wing_order(g,e):
	# Only the marks are visible on the waiting moth. One or two stars
	# identify the firing order even when the pair spawns on opposite sides.
	if _feather==null: _feather=g.Pixels.texture(FEATHER,g.PALE)
	var p=(e.p+Vector2.UP*(e.r+29)).round()
	if p.y<g.FIELD.position.y or (p.distance_to(g.hero)<40 and e.p.y<g.FIELD.end.y-40):
		p=(e.p+Vector2.DOWN*(e.r+22)).round()
	var active=e.windup>0
	var lift=0 if g.subtle or not active else roundi(sin(g.elapsed*20)*2)
	for side in SIDES:
		g.sprite(_feather,p+Vector2(side*(9+5*e.wing_order),lift),2,Color.WHITE if active else g.PALE,side>0)
	for i in e.wing_order:
		var at=p+Vector2(12*i-6*(e.wing_order-1),0)
		g.diamond(at,8,g.INK)
		g.diamond(at,6,WINGS[e.wing_order-1])
		if active: g.diamond(at,3,g.WHITE)

func wing_tail(g,b):
	var axis=b.v.normalized()
	for i in 2:
		var at=(b.p-axis*19+axis.orthogonal()*SIDES[i]*7).round()
		g.diamond(at,6,g.INK)
		g.diamond(at,4,WINGS[i])

func has_gap(g,e,r):
	var distance=clampf((e.lock-e.p).dot(e.dir),0,r.preview)
	return distance*sin(r.angle)-g.SHOT_HIT_RADIUS>=15 and g.FIELD.has_point(e.p+e.dir*distance)

func _wing_gap(g,e,r):
	# Project the lock onto the actual bisector. A tilted second shot
	# moves the gate across the lock, while the first gate frames it.
	if not has_gap(g,e,r): return
	var distance=clampf((e.lock-e.p).dot(e.dir),0,r.preview)
	var clearance=distance*sin(r.angle)-g.SHOT_HIT_RADIUS
	var gap=e.p+e.dir*distance
	var normal=e.dir.orthogonal()
	var extent=minf(31,clearance-12)
	if not g.subtle: extent-=2*sin(g.elapsed*14)
	for side in SIDES:
		var pos=gap+normal*(side*extent)
		g.night.forms.chevron(g,pos,-side*normal,7,g.MINT)
	if e.wing_order==2:
		var toward=e.lock.direction_to(gap)
		g.diamond(gap,11,g.INK)
		g.diamond(gap,8,g.MINT)
		g.diamond(gap,4,g.WHITE)
		if clearance>48:
			g.night.forms.chevron(g,gap-toward*(extent+13),toward,7,g.MINT)

func _wings(g,e,r,left):
	var paired=e.get("wing_order",0)>0
	if paired: _wing_gap(g,e,r)
	for i in 2:
		var dir=e.dir.rotated(SIDES[i]*r.angle)
		var start=e.p+dir*e.r
		var end=e.p+dir*r.preview
		g.draw_dashed_line(start,end,g.INK,7,10)
		g.draw_dashed_line(start,end,g.RED,4,10)
		g.draw_dashed_line(start,end,WINGS[i],2,10)
		var tip=(start+dir*10).lerp(end,left)
		for side in SIDES:
			g.draw_line(tip,tip-dir.rotated(side*0.6)*10,g.WHITE,3)
	if paired: return
	var gap=e.p+e.dir*(r.preview*0.5)
	for side in SIDES:
		g.draw_line(gap,gap-e.dir.rotated(side*0.65)*12,g.MINT,3)

func _slice(g,e,r,left):
	var start=e.dir.angle()-r.angle
	var end=e.dir.angle()+r.angle
	var wash=Color(g.RED,0.19 if left<0.25 else 0.11)
	g.draw_arc(e.p,(r.reach+e.r)*0.5,start,end,32,wash,r.reach-e.r)
	# Keep the red border and countdown above the rescue marks.
	if g.night.active or e.has("practice_cast"):
		var sweep=g.night.creatures.sweep
		var runners=sweep.targets(g,e)
		var trap=sweep.trap
		trap.preview(g,e,runners)
		if trap.runner!=null: _sweep_contact(g,trap)
		var lift=0 if g.subtle else roundi(3*sin(left*TAU*2))
		for runner in runners:
			var axis=sweep.side(g,e,runner)
			# Leave room for both arrowheads. If they would straddle the
			# red edge, slide them just across it along the projected push.
			var rel=runner.p-e.p
			var depth=rel.dot(e.dir)
			var edge=minf(depth*tan(r.angle),sqrt(maxf(0,r.reach*r.reach-depth*depth)))-rel.dot(axis)
			var distance=runner.r+28+lift
			if edge<distance+9: distance=maxf(distance,edge+27+lift)
			var tip=runner.p+axis*distance
			if not g.FIELD.has_point(tip) or tip.distance_squared_to(g.hero)<32*32:
				tip=runner.p+axis*(runner.r+15)-e.dir*18
			if is_same(trap.runner,runner) and Geometry2D.get_closest_point_to_segment(trap.point,tip-axis*18,tip).distance_squared_to(trap.point)<20*20:
				tip+=e.dir*22
			_sweep_mark(g,tip,axis,1.0)
	for side in SIDES:
		var dir=e.dir.rotated(side*r.angle)
		var a=e.p+dir*e.r
		var b=e.p+dir*r.reach
		g.draw_line(a,b,g.INK,6)
		g.draw_line(a,b,g.RED,3)
	_arc(g,e.p,r.reach,g.RED,start,end)
	_arc(g,e.p,lerpf(e.r+3,r.reach-5,left),g.WHITE if left<0.25 else g.GOLD,start,end)

func _sweep_mark(g,tip,axis,alpha):
	g.night.forms.chevron(g,(tip-axis*10).round(),axis,5,Color(g.WHITE,alpha))
	g.night.forms.chevron(g,tip.round(),axis,7,Color(g.MINT,alpha))

func _sweep_icon(g,hue):
	if hue==g.HUES[g.STAG]:
		if _spark==null: _spark=g.Pixels.texture(SPARK,Color.WHITE)
		return _spark
	if _sweep_leaf==null: _sweep_leaf=g.Pixels.texture(LEAF,Color.WHITE)
	return _sweep_leaf

func _sweep_contact(g,trap):
	# Keep the physical contact on the rim, even when the runner is close.
	var p=trap.point.round()
	var hue=trap.hue(g,trap.site)
	var axis=trap.runner.p.direction_to(p)
	var start=trap.runner.p+axis*trap.runner.r
	var end=p-axis*12
	if (end-start).dot(axis)>4:
		g.draw_dashed_line(start,end,g.INK,6,5)
		g.draw_dashed_line(start,end,hue,3,5)
	g.diamond(p,15,g.INK)
	g.diamond(p,12,hue)
	g.diamond(p,10,g.INK)
	g.sprite(_sweep_icon(g,hue),p,2,hue)

func sweep_grass(g,f,t):
	var alpha=minf(1.0,3*(1-t))
	var hue=Color(f.c,alpha)
	var icon=_sweep_icon(g,f.c)
	var spread=1-pow(1-t,3)
	for s in SIDES:
		var p=f.p+Vector2(s*(9+f.r*spread),10*t-24*sin(PI*t))
		g.sprite(icon,p,2,hue,s<0)
		if not g.subtle:
			var high=f.p+Vector2(s*18*spread,-12-38*sin(PI*t))
			g.sprite(icon,high,2,hue,s<0)
			g.diamond(p.lerp(high,0.5),4,Color(g.WHITE,alpha))
	var flash=1.0-minf(t*2,1.0)
	if flash>0:
		g.diamond(f.p,18*flash,hue)
		g.diamond(f.p,10*flash,Color(g.WHITE,alpha))

func sweep_aside(g,f,t):
	# f.arc carries the actual travel, shortened at the field edge.
	var axis=Vector2.from_angle(f.a)
	var alpha=minf(1,3*(1-t))
	var spread=1-pow(1-t,3)
	var tip=f.p+axis*(f.arc*spread)
	var tail=f.p+axis*(f.arc*t*t)
	if tip.distance_squared_to(tail)>4:
		g.draw_line(tail,tip,Color(g.INK,alpha),7)
		g.draw_line(tail,tip,Color(f.c,alpha),4)
		g.draw_line(tail,tip,Color(g.WHITE,alpha),2)
	_sweep_mark(g,tip,axis,alpha)
	if g.subtle: return
	for side in SIDES:
		var normal=axis.orthogonal()*side
		for i in 3:
			var shard=tip.lerp(tail,0.32+i*0.20)+normal*(9+10*spread-i*3)
			g.draw_rect(Rect2(shard.round()-Vector2(2,2),Vector2(5,5)),Color(f.c,alpha))
			g.draw_line(shard,shard+axis*6-normal*5,Color(g.WHITE,alpha),2)
