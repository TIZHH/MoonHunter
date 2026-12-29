extends RefCounted

const DUEL=[
	"bbb.......bbb",
	"bwwb.....bwwb",
	"bawwb...bwwab",
	".bawwb.bwwab.",
	"..bawwbwwab..",
	"...bawwwab...",
	".bb.bawabb.bb",
	".bybbwawbbbyb",
	"..bywbbawbyb.",
	"..bryb.byrb..",
	".brbbybybbrb.",
	"byb.bbbbb.byb",
	"bb.........bb"
]
var _duel:Texture2D

# Use the glade's cached body with a standing pose independent of the live hunt.
func _panther(g,p,px):
	var body=p+Vector2(2,-2)*px
	var tail=PackedVector2Array([body+Vector2(-10,0)*px,body+Vector2(-14,-2)*px,body+Vector2(-16,-6)*px])
	g.draw_polyline(tail,g.INK,3*px)
	g.draw_polyline(tail,Color("8b70ca"),px)
	for x in [-9,-6,2,5]:
		g.draw_rect(Rect2(body+Vector2(x,4)*px,Vector2(3,5)*px),g.INK)
		g.draw_rect(Rect2(body+Vector2(x+1,4)*px,Vector2(1,4)*px),Color("413570"))
		g.draw_rect(Rect2(body+Vector2(x+1,8)*px,Vector2(2,1)*px),Color("9690e8"))
	g.sprite(g.glade_art._tex("cat"),body,px)

func _portrait(g,id,index,p,large):
	if index<4:
		g.sprite(g.mobs[index],p,7 if large else 3)
	elif id=="panther":
		_panther(g,p,5 if large else 2)
	else:
		g.creature_art.draw(g,id,p,7 if large else 3,Color.WHITE,false,int(g.clock_time*4)%2)

func _tile(g,row,index,chosen):
	var r=Rect2(64+118*(index%5),136+168*floori(index/5.0),110,156)
	var hot=g.click_area(r,"creature_pick",index)
	var edge=g.GOLD if chosen else (g.WHITE if hot else g.BLUE)
	g.box(r,Color("22385a") if chosen or hot else g.PANEL,edge)
	var x=r.get_center().x
	var y=r.position.y
	if chosen:
		g.diamond(Vector2(x,y+3),7,g.GOLD)
		g.diamond(Vector2(x,y+3),3,g.INK)
	_portrait(g,row.id,index,Vector2(x,y+48),false)
	if g.BOOK_CHALLENGES.has(row.id): g.sprite(_duel,r.position+Vector2(92,18),2)
	g.mid(row.name,x,y+103,19,g.GOLD if chosen else g.WHITE,true)
	g.mid(row.at,x,y+134,18,g.PALE)

func _details(g,row,index):
	var panel=Color("101e39")
	g.box(Rect2(670,136,546,492),panel,g.BLUE)
	var center=Vector2(804,256)
	g.draw_circle(center,88,Color("253f65"))
	g.draw_circle(center+Vector2(17,-12),78,panel)
	for i in 12:
		var p=center+Vector2.from_angle(i*2.4)*(88+i%4*5)
		g.diamond(p.round(),2+i%3,g.GOLD if i%4==0 else g.BLUE)
	_portrait(g,row.id,index,center,true)
	g.label(row.role,946,203,21,g.MINT,true)
	g.label(row.name,944,259,36,g.WHITE,true)
	g.label("预计首次出场",946,317,19,g.PALE)
	g.label(row.at,1078,318,26,g.GOLD,true)
	g.draw_rect(Rect2(704,375,478,2),g.BLUE)
	g.diamond(Vector2(714,412),7,g.RED)
	g.label("动作",734,420,22,Color("ff909e"),true)
	g.label(row.action,704,464,22,g.WHITE)
	g.diamond(Vector2(714,521),7,g.MINT)
	g.label("拦截" if row.id=="mouse" else "躲法",734,529,22,g.MINT,true)
	g.label(row.tip,704,573,22,g.WHITE)

func draw(g,rows:Array,selected:int):
	g.label("怪物图鉴",64,96,41,g.WHITE,true)
	g.diamond(Vector2(253,81),5,g.RED)
	g.label("萤火林",274,91,23,g.GOLD,true)
	g.mid("点击图标查看    ←   →   切换",530,86,19,g.PALE)
	if _duel==null: _duel=g.Pixels.texture(DUEL,g.GOLD)
	var challenge=g.BOOK_CHALLENGES.get(rows[selected].id)
	if challenge!=null:
		g.button(Rect2(754,50,228,55),challenge.title+"   Enter","creature_duet",0,true)
	else:
		g.sprite(_duel,Vector2(790,78),2)
		g.label("选双剑图标练反击",815,86,19,g.GOLD,true)
	g.button(Rect2(1006,50,210,55),"返回准备页   Esc","creature_back")
	for i in rows.size():
		_tile(g,rows[i],i,i==selected)
	_details(g,rows[selected],selected)
