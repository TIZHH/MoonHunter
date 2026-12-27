extends RefCounted

# A whole volley or swing shares one pollen transfer, even if Q is pressed
# before it lands. Later attacks and secondary hits cannot add extra marks.
static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/honey_sting.json"))
var swing=0
var marked=[]
var hits=0
var _next=0
var _wave=-1
var _shot=0
var _primary=null

func clear():
	swing=0
	_wave=-1
	_shot=0
	_primary=null
	marked.clear()
	hits=0

func launch(g):
	if not g.honey.marked(): return 0
	if _wave!=g.honey.index:
		clear()
		_wave=g.honey.index
	_next+=1
	return _next

func contact(g,e,shot,reserve):
	var swarm=g.honey
	if shot<=0 or _wave!=swarm.index or e.hp<=0 or e.k>=g.BOSS or e.has("hare"): return
	if _shot==0:
		if swarm.transfer(g,e,reserve):
			_shot=shot
			_primary=e
		return
	if shot!=_shot or swarm.phase!="return" or is_same(e,_primary): return
	if marked.size()>=rules.limit: return
	for other in marked:
		if is_same(e,other): return
	marked.append(e)
	g.fx("ring",e.p,g.MINT,0.24,e.r+10)

func release(g):
	if _shot==0 or _wave!=g.honey.index: return
	_shot=0
	_primary=null
	for e in marked:
		if e.hp<=0: continue
		hits+=1
		g.fx("ember",g.honey.p,g.GOLD,0.17,0,e.p)
		g.fx("cut",e.p,g.MINT,0.17,22)
		g.damage(e,rules.damage,false,g.honey.owner)
	marked.clear()

func overlay(g):
	if marked.is_empty() or g.honey.phase!="return": return
	for e in marked:
		if e.hp<=0: continue
		var at=(e.p+Vector2.UP*(e.r+10)).round()
		g.draw_dashed_line(g.honey.p,at,Color(g.MINT,0.51),2,6)
		g.diamond(at,9,g.INK)
		for d in [Vector2.UP,Vector2.LEFT,Vector2.DOWN,Vector2.RIGHT]:
			g.diamond(at+d*4,3,g.MINT)
		g.diamond(at,3,g.GOLD)
