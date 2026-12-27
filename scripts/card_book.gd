extends RefCounted

static var balance=JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
static var techniques=JSON.parse_string(FileAccess.get_file_as_string("res://data/techniques.json"))
static var links=JSON.parse_string(FileAccess.get_file_as_string("res://data/links.json"))

static func link(card):
	return links[links.by_card[card]]

# Negative card IDs denote a standalone mask skill, never a card in the collection.
const BARE=3

static func style(card):
	return techniques.base_style if card<0 else techniques.styles[card]

static func technique(mask,card):
	return techniques[style(card)][mask]

# Stable IDs for drafts, checkpoints, results and sprites. Append new cards at the end.
const LEGACY=8
const NAMES=["聚风","远投","回响","留身","余火","寒露","蝉蜕","引信","逐影","牵丝"]
const TIPS = ["聚怪并打断，首领多受 25% 伤害","把面具招式扔到瞄准点","半秒后在原地再放一次","残影助战 3 秒，走出蓝圈夹击","面具招式和 3 秒内的普攻点火","面具招式和 3 秒内的普攻叠霜","假身诱敌吸弹，2 秒内冲刺引爆","标记敌人，3 秒后炸出三成直伤","下次冲刺终点补一招，威力减半","拉线走位，下次出牌割伤沿线敌人"]
const UP = ["持续吸引周围敌人 1.5 秒","原地和远处同时出招，各 70% 威力","连续追加两次入场技","残影随行同瞄，仍从原点夹击","燃烧的敌人死亡后传火两代","所有攻击都能碎冰，狐刃扩大溅射","出牌 2 秒后在原地再放一招","引爆后传递标记，单体额外增伤","冲刺起点与终点各补放一次，威力各 40%","收线时把沿线小怪拉到中点并打断攻击"]
const COLORS = [Color("6df6d0"),Color("ffcf79"),Color("b5a4ff"),Color("83c3ff"),Color("ff9150"),Color("7fe7ff"),Color("91edc7"),Color("ff6984"),Color("52f6d5"),Color("f6a1eb")]
const GLYPHS=[
["...aaa.","..a...a",".....a.","aaaaa..",".......","aaaaaa.","......a","..a..a.","...aa.."],
["......aa","....aa.a","..aa..a.","aa...a..",".aaa.a..","...aa...","...a...."],
["...aaa..","..a...a.",".a..a..a","a..a.a.a","a.a..a.a",".a..a.a.","...a.a..","....a..."],
["..aa.aa.",".aaa.aaa",".a.a.a.a","..aa.aa.","........",".aaa.aa.","aaaa.aaa"],
["....a...","...aa...","..aaaa..","a.aaaaa.","aaaa.aaa","aaa..aaa",".aa..aa.","..aaaa.."],
["a..a..a.",".a.a.a..","..aaa...","aaaaaaa.","..aaa...",".a.a.a..","a..a..a."],
["...aa...","..aaaa..",".aa..aa.","aa.aa.aa","aa....aa",".aa..aa.","..a..a..",".a....a."],
[".....a.a","......a.","....aa.a","..aaaa..",".aa.aaa.","aa.aaaa.","aaaaaaa.",".aaaaa.."],
["aa..aa...","aaa..aa..",".aaa..aa.","..aaa..aa",".aaa..aa.","aaa..aa..","aa..aa..."],
["......aaa","......a.a",".....aaaa","....a....","...a.....","aaaa.....","a.a......","aaa......"]]

static func valid_pool(n):
	return n is int and n in [LEGACY,NAMES.size()]

# Rebuild the prefix from its seed so no mutable draft history enters saves.
static func offers(hunt_seed,round_number,size,weighted):
	var rng=RandomNumberGenerator.new()
	if not weighted or size==LEGACY:
		rng.seed=hunt_seed*10+5+round_number
		var pool=range(size)
		var original=[]
		for i in 3:
			original.append(pool.pop_at(rng.randi_range(0,pool.size()-1)))
		return original
	var counts=[]
	counts.resize(size)
	counts.fill(0)
	var unseen=size
	var row=[]
	for round_id in range(1,round_number+1):
		rng.seed=hunt_seed*10+5+round_id
		row=[]
		for slot in 3:
			# Reserve the last available slots for missing cards. Each repeat is unique.
			var must_cover=unseen==(5-round_id)*3-slot
			var tickets=[]
			for id in size:
				if id in row or counts[id]>=2 or (must_cover and counts[id]>0): continue
				var weight=balance.draft.unseen_weight if counts[id]==0 else balance.draft.repeat_weight
				if round_id==1: weight=1
				for j in int(weight): tickets.append(id)
			var card=tickets[rng.randi_range(0,tickets.size()-1)]
			row.append(card)
			if counts[card]==0: unseen-=1
			counts[card]+=1
	return row
