extends RefCounted

const CHARGER=[
	"....ss....s........",
	"....srs..sas....sw.",
	".ss.srrssaass..sw..",
	".srrsraayysps.swm..",
	"..sraaayayaasswm...",
	".saspaaayaprswrs...",
	"sapspprraaswwsays..",
	"ssppsssppssrsppsss.",
	".spcsspsppppssmwm..",
	".scs.spsssss..ww...",
	".ss..ss..spss......",
	"..........sss......"
]

const ARCHER=[
	".......ss.........",
	"......saas...y....",
	".....saaccs..my...",
	"...ssacbbcas.sm...",
	"..sacbbbbbas.swm..",
	".sacbsyrwybs..sy..",
	".sacbpsrrsbsmmsy..",
	"..scbccbcbbssmywyw",
	"..saccaaacss..sy..",
	".saccbssbcbs.swm..",
	".sabsacscbas.sm...",
	"ssbsaassscas.my...",
	"s.sass...sas.y....",
	"..ss......ss......"
]

const IRON=[
	".....bbbbb.....",
	".bb.bdaaadb.bb.",
	".bdbaccccccbdb.",
	"bdaacbcacbcaadb",
	"badbcbbbbbcbdab",
	"bdcbbrywyrbbcdb",
	"bccdbcccccbdccb",
	"bbcabbbcbbbacbb",
	".bdbdacbcadbdb.",
	".bcbccdadccbcb.",
	".bbbcbbdbbcbbb.",
	"..bdcb...bcdb..",
	"..bbb.....bbb.."
]

var opening_art=preload("res://scripts/solo_foe_art.gd").new()
var prepared=false

func _prepare(g):
	# The shared renderer still handles windups, frozen poses and health bars.
	# These three silhouettes belong only to this solo scene's texture array.
	g.mobs[1]=g.Pixels.texture(CHARGER,Color("ff7732"))
	g.mobs[2]=g.Pixels.texture(ARCHER,Color("46d5af"))
	g.mobs[3]=g.Pixels.texture(IRON,Color("8fb7da"))
	prepared=true

# Keep the encounter artwork and telegraphs separate from the player's
# loadout. The HUD is drawn by the caller, outside the shake transform.
func draw(g):
	if not prepared: _prepare(g)
	var n=g.night
	var web_live=n.web.active(g)
	g.draw_texture_rect(g.FOREST,g.SCREEN,false)
	if web_live: g.creature_cues.web_floor(g,n.web)
	if g.glade.active: g.glade_art.floor_art(g)
	if n.king.active: g.king_art.ground(g)
	g.ui.surge_art.edges(g,n.director.surge)
	if g.shake_on:
		var offset=g.feedback.offset()
		if g.shaken>0: offset+=Vector2(3*sin(g.elapsed*187),3*cos(g.elapsed*129))
		g.draw_set_transform(offset.round())
	g.night_art.loot(g)
	if g.manual and not g.subtle: _sight(g)
	elif g.solo_id==1 and not g.subtle and g.firearm.ammo==g.firearm.capacity:
		var w=g.firearm.profile
		var distance=g.firearm.auto_reach()
		if w.spread>0 and g.nearest(g.hero,maxf(w.reach,distance))!=null:
			var half=deg_to_rad(g.firearm.shot_spread())*0.5
			var angle=g.aim.angle()
			for side in [-1,1]:
				var edge=angle+side*half
				g.draw_arc(g.hero,distance,minf(edge,angle),maxf(edge,angle),8,Color(g.GOLD,0.36),2)
				g.diamond(g.hero+Vector2.from_angle(edge)*distance,3,g.GOLD)

	var healer=null
	var leader=null
	for e in g.enemies:
		if e.hp<=0: continue
		if e.has("fire_origin"): g.creature_cues.fire_charge(g,e)
		if e.get("leader",false):
			leader=e
		elif opening_art.handles(e):
			opening_art.monster(g,e)
		else:
			g.draw_monster(e)
			if e.k==3 and e.weak>0 and not e.has("king") and not e.has("species"):
				opening_art.broken(g,e)
		if web_live and n.web.catches(g,e): g.creature_cues.web_feet(g,e.p,e.r,false)
		if e.windup>0 and e.has("patient"): healer=e
	# Keep the single marked beast visible when the wedge closes in.
	if leader!=null: opening_art.monster(g,leader)
	if n.director.raids.act!=null: n.director.raids.act.draw(g,n.director.raids)
	for f in g.effects:
		if f.k!="chain_label": g.draw_effect(f)
	g.solo_art.draw_shots(g)
	g.feedback.draw_hits(g)
	if leader!=null: g.ui.surge_art.mark(g,leader)
	_warnings(g,healer)
	g.solo_art.draw_player(g)
	if web_live and n.web.contains(g.hero): g.creature_cues.web_feet(g,g.hero,g.PLAYER_RADIUS,true)
	_incoming(g)
	_hurt(g)
	g.draw_set_transform(Vector2.ZERO)
	if g.flash>0 and not g.subtle:
		g.draw_rect(g.SCREEN.grow(-6),Color(g.RED,g.flash),false,12)
	if g.manual and g.mode=="fight": _reticle(g)

func _warnings(g,healer):
	# Enemy arrows still ignite grass and cut healing beams. Draw their
	# predictions beneath the red lanes, then draw the bolts themselves last.
	g.night_art.begin_arrows()
	for b in g.shots:
		if b.mask<0 and b.has("ember_owner"): g.night_art.ember_arrow(g,b,true)
	if healer!=null: g.draw_warning(healer)
	if g.glade.active: g.glade_art.overlay(g)
	if g.night.king.active: g.king_art.warning(g)
	var clash=g.night.clash
	if clash.active(): g.impact_art.draw_clash(g,clash)
	elif clash.phase=="break" and clash.left>0: g.impact_art.broken_armor(g,clash)
	var guard=null
	for e in g.enemies:
		if e.hp<=0: continue
		if opening_art.handles(e):
			opening_art.warning(g,e)
			continue
		if e.get("shell_until",0)>g.elapsed: g.creature_cues.open_shell(g,e)
		if e.get("snared_until",0)>g.elapsed: g.creature_cues.snared(g,e)
		if e.has("duo_order"): g.creature_cues.double_charge(g,e)
		if (e.windup<=0 and e.charge<=0) or is_same(e,healer): continue
		if e.has("slam"): guard=e
		else: g.draw_warning(e)
	if guard!=null: g.draw_warning(guard)
	g.night_art.draw_arrow_cut(g)

func _incoming(g):
	for b in g.shots:
		if b.mask>=0: continue
		if b.has("reaver"):
			g.creature_cues.reaver_blade(g,b)
			continue
		if b.has("wing_source"): g.creature_cues.wing_tail(g,b)
		if b.get("gold_tail",false):
			g.draw_line(b.p,b.p-b.v*0.13,g.GOLD,6)
			g.draw_line(b.p,b.p-b.v*0.1,g.WHITE,2)
		if not g.subtle: g.draw_circle(b.p,12,Color("ff11365e"))
		g.draw_circle(b.p,10,g.INK)
		g.draw_circle(b.p,8,g.RED)
		g.diamond(b.p,5,g.WHITE)

func _hurt(g):
	if g.hit_left>0 and g.hit_dir!=Vector2.ZERO:
		var angle=g.hit_dir.angle()
		var fade=minf(g.hit_left*5,1)
		g.draw_arc(g.hero,41,angle-0.5,angle+0.5,14,Color(g.INK,fade),9)
		g.draw_arc(g.hero,41,angle-0.5,angle+0.5,14,Color(g.RED,fade),5)
		var edge=g.hero+g.hit_dir*44
		var wing=g.hit_dir.orthogonal()*8
		g.draw_colored_polygon(PackedVector2Array([edge-wing,edge+g.hit_dir*11,edge+wing]),Color(g.WHITE,fade))
	if g.invul>0:
		var left=clampf(g.invul/g.hunter.hurt_invulnerability,0,1)
		g.draw_arc(g.hero,27,-PI/2,TAU*left-PI/2,38,g.WHITE,2)

func _sight(g):
	var w=g.firearm.profile
	var length=minf(148,minf(w.reach,g.hero.distance_to(g.cursor)-16))
	if length<=50: return
	var hue=Color(g.WHITE,0.42)
	if g.solo_id==1 and w.spread>0:
		for side in [-1,1]:
			var axis=g.aim.rotated(side*deg_to_rad(g.firearm.shot_spread())*0.5)
			g.draw_dashed_line(g.hero+axis*50,g.hero+axis*length,hue,2,6)
	else:
		g.draw_dashed_line(g.hero+g.aim*50,g.hero+g.aim*length,hue,2,6)

func _reticle(g):
	var p=g.cursor.round()
	var hue=g.GOLD if g.firearm.reload_left>0 else g.WHITE
	for side in [Vector2.UP,Vector2.LEFT,Vector2.DOWN,Vector2.RIGHT]:
		g.draw_line(p+side*6,p+side*15,g.INK,5)
		g.draw_line(p+side*7,p+side*14,hue,2)
	g.diamond(p,2,hue)
