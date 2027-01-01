extends RefCounted

const Build=preload("res://scripts/solo_build.gd")
const Weapon=preload("res://scripts/solo_weapon.gd")

# Cards without a live firing range still use the real weapon calculation.
# The scratch build owns its pending deal, RNG and ammunition.
static func _profile(g,card) -> Dictionary:
	var copy=Build.new()
	if not copy.restore(g.solo_id,g.build.snapshot()) or not copy.apply(card.id): return {}
	var gun=Weapon.new()
	gun.reset({"build":copy,"solo_id":g.solo_id,"attack_cd":0.0})
	return gun.profile

static func _change(label:String,before,after,fmt="%d") -> String:
	return label+"  "+(fmt%before)+" → "+(fmt%after)

static func describe(g,card,after=null) -> String:
	if after==null: after=_profile(g,card)
	if after.is_empty(): return ""
	var w=g.firearm.profile
	var m=Weapon.rules.mods
	match card.id:
		"pin":
			return "重击所需   %d 箭 → E 时 %d 箭"%[m.pin.hits,m.pin.rapid_hits]
		"relay":
			return "最多转向   %d 次 → E 时 %d 次"%[m.relay.hops,m.relay.rapid_hops]
		"crescent":
			return "E  刃更宽   击退 %d → %d"%[m.crescent.push,m.crescent.rapid_push]
		"lance":
			var hit=w.damage*w.return_damage
			return "E 早收 %.1f → 蓄满 %.1f"%[hit,hit*m.lance.recall_damage]
		"breach":
			return "E 轰击 → 下一枪破门"
		"focus":
			return "E 收束远射 → 满压 %.1f 秒"%m.focus.hold
		"crossfire":
			return "E 引爆弹壳 → 击退代替补射"
		"twin","dual":
			return _change("每次齐射",w.arrow_slots,after.arrow_slots,"%d 支")
		"repeater":
			var count=int(m.repeater.every)
			return _change("%d 轮共射"%count,count*w.arrow_slots,(count+1)*after.arrow_slots,"%d 支")
		"heavy":
			return _change("主箭伤害",w.damage,after.damage,"%.1f")
		"pierce":
			if w.moon:
				return _change("回程伤害",w.damage*w.return_damage,after.damage*after.return_damage,"%.1f")
			return _change("直线命中上限",1+w.pierce,1+after.pierce,"%d 人")
		"split":
			return "主箭分裂  0 → 2 × %.1f"%(after.damage*m.split.damage)
		"headshot":
			return _change("主箭暴击",w.damage*w.crit_bonus,after.damage*after.crit_bonus,"%.1f")
		"feather","choke":
			return _change("射程",roundi(w.reach),roundi(after.reach))
		"bounce":
			return _change("弹射上限",w.bounce,after.bounce,"%d 次")
		"rush":
			return _change("速射时间",w.rapid,after.rapid,"%d 秒")
		"clip":
			return _change("装弹上限",w.capacity,after.capacity,"%d 发")
		"quick_reload","compact":
			return _change("装弹时间",w.reload,after.reload,"%.2fs")
		"evade":
			var walk=g.run_rules.move*(1.0+g.build.stat("move"))
			return _change("装弹移速",roundi(walk),roundi(walk*(1.0+m.evade.move)))
		"sunder":
			if w.cannon: return _change("首击伤害",w.damage,w.damage*(1.0+m.sunder.slug),"%.1f")
			return _change("追加伤害",0.0,w.damage*m.sunder.damage,"%.1f")
		"pellets":
			if w.cannon: return _change("重弹伤害",w.damage,after.damage,"%.1f")
			return _change("每发弹丸",w.count,after.count,"%d 枚")
		"sawed":
			return _change("近身单枚",w.damage,after.damage*m.sawed.damage,"%.1f")
		"last":
			return _change("末发单枚",w.damage,after.damage*m.last.damage,"%.1f")
		"shock":
			return _change("E 每枚伤害",w.shock.damage,after.shock.damage,"%.1f")
		"bore":
			return _change("单枚伤害",w.damage,after.damage,"%.1f")
		"double":
			return _change("满弹齐射",w.count,after.count*2,"%d 枚")
	return ""
