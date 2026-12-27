extends RefCounted

const Track = preload("res://logic/track.gd")

const CHUNK_LEN: float = 100.0
const NUM_CHUNKS: int = 82
const MIN_CLEAR_DIST: float = 14.0
const CLEAR_ZONE_HALF: float = 22.0

const BUILDING_SPECS: Dictionary = {
	"shop_row": {"w": 12.0, "d": 8.0, "h": 4.0},
	"house": {"w": 8.0, "d": 8.0, "h": 7.0},
	"apartment": {"w": 14.0, "d": 10.0, "h": 21.0},
	"glass_office": {"w": 16.0, "d": 12.0, "h": 30.0},
	"petrol_station": {"w": 18.0, "d": 10.0, "h": 5.0},
	"water_tower": {"w": 6.0, "d": 6.0, "h": 14.0},
	"tea_stall": {"w": 4.0, "d": 3.0, "h": 3.0},
}


static func _is_clear_zone(s: float) -> bool:
	if absf(s) < CLEAR_ZONE_HALF:
		return true
	if absf(s - Track.CROSS_ROAD_S) < CLEAR_ZONE_HALF:
		return true
	if absf(s - Track.get_length()) < CLEAR_ZONE_HALF:
		return true
	return false


static func _pick_building_for_zone(zone: String, rng: RandomNumberGenerator) -> String:
	match zone:
		"city_start":
			var opts: Array[String] = ["apartment", "shop_row", "glass_office", "apartment"]
			return opts[rng.randi_range(0, opts.size() - 1)]
		"flyover":
			var opts: Array[String] = ["apartment", "house", "shop_row"]
			return opts[rng.randi_range(0, opts.size() - 1)]
		"market":
			var opts: Array[String] = ["shop_row", "shop_row", "house", "petrol_station"]
			return opts[rng.randi_range(0, opts.size() - 1)]
		"loop":
			var opts: Array[String] = ["house", "water_tower", "shop_row"]
			return opts[rng.randi_range(0, opts.size() - 1)]
		"hills", "viaduct", "river":
			return ""
		"city_finish":
			var opts: Array[String] = ["apartment", "glass_office", "shop_row"]
			return opts[rng.randi_range(0, opts.size() - 1)]
	return ""


static func _pick_tree_for_zone(zone: String, rng: RandomNumberGenerator) -> String:
	match zone:
		"city_start":
			return "neem" if rng.randf() < 0.6 else "ashoka"
		"flyover":
			return "palm" if rng.randf() < 0.55 else "neem"
		"market":
			return "neem" if rng.randf() < 0.55 else "gulmohar"
		"loop":
			return "palm" if rng.randf() < 0.6 else "banyan"
		"hills":
			var opts: Array[String] = ["neem", "banyan", "gulmohar", "ashoka", "bush"]
			return opts[rng.randi_range(0, opts.size() - 1)]
		"viaduct":
			return "neem" if rng.randf() < 0.5 else "ashoka"
		"river":
			return "palm"
		"city_finish":
			return "gulmohar" if rng.randf() < 0.5 else "ashoka"
	return "neem"


static func generate_world(race_seed: int, density: float = 1.0) -> Dictionary:
	var tr: Track = Track.get_inst()
	var buildings: Array[Dictionary] = []
	var trees: Array[Dictionary] = []
	var props: Array[Dictionary] = []
	var tea_stall_placed: bool = false

	for chunk_idx in range(NUM_CHUNKS):
		var s_start: float = chunk_idx * CHUNK_LEN
		var s_end: float = minf(s_start + CHUNK_LEN, tr.length)
		if s_start >= tr.length:
			break
		var zone_mid: String = tr.get_zone(s_start + 50.0)

		for side in [-1, 1]:
			var rng := RandomNumberGenerator.new()
			rng.seed = hash([race_seed, chunk_idx, side])

			# Buildings (only on ground-level zones; never inside 14m of any road at same height)
			var cur_s: float = s_start + rng.randf_range(6.0, 14.0)
			while cur_s < s_end - 8.0:
				var b_type: String = _pick_building_for_zone(zone_mid, rng)
				if zone_mid == "hills" and not tea_stall_placed and side == 1 and cur_s >= 3800.0:
					b_type = "tea_stall"
					tea_stall_placed = true
				if b_type == "":
					break
				var spec: Dictionary = BUILDING_SPECS[b_type]
				var w: float = spec["w"]
				var d: float = spec["d"]
				var b_center_s: float = cur_s + w * 0.5
				if b_center_s + w * 0.5 > s_end - 2.0:
					break
				if not _is_clear_zone(b_center_s) and rng.randf() <= density:
					var smp: Dictionary = tr.sample(b_center_s)
					var rpos: Vector3 = smp["pos"]
					var rright: Vector3 = smp["right"]
					var rhead: float = float(smp["heading"])
					var base_dist: float = rng.randf_range(19.0, 29.0) + d * 0.5
					var bpos := Vector3(rpos.x + rright.x * float(side) * base_dist, 0.0, rpos.z + rright.z * float(side) * base_dist)
					if not tr.is_near_road_same_height(bpos, MIN_CLEAR_DIST + d * 0.4, 5.0):
						buildings.append({
							"type": b_type,
							"s": b_center_s,
							"chunk": chunk_idx,
							"side": side,
							"dist": base_dist,
							"w": w,
							"d": d,
							"h": spec["h"],
							"pos": bpos,
							"yaw": -rhead + (PI * 0.5 if side == -1 else -PI * 0.5),
							"variant": rng.randi_range(0, 7),
						})
				var gap: float = rng.randf_range(28.0, 55.0) if zone_mid == "loop" else rng.randf_range(10.0, 22.0)
				cur_s += w + gap

			# Trees (skip river water span)
			if zone_mid != "river":
				var base_trees: float = 16.0 if (zone_mid == "hills" or zone_mid == "loop" or zone_mid == "viaduct") else 9.0
				var tree_count: int = int(round(base_trees * density))
				for _ti in range(tree_count):
					var ts: float = rng.randf_range(s_start + 2.0, s_end - 2.0)
					if _is_clear_zone(ts):
						continue
					var smp: Dictionary = tr.sample(ts)
					var rpos: Vector3 = smp["pos"]
					var rright: Vector3 = smp["right"]
					var tzone: String = tr.get_zone(ts)
					var ttype: String = _pick_tree_for_zone(tzone, rng)
					var dist: float = rng.randf_range(15.0, 24.0) if rng.randf() < 0.55 else rng.randf_range(26.0, 76.0)
					var ty: float = rpos.y if tzone == "hills" else 0.0
					var tpos := Vector3(rpos.x + rright.x * float(side) * dist, ty, rpos.z + rright.z * float(side) * dist)
					if not tr.is_near_road_same_height(tpos, MIN_CLEAR_DIST, 5.0):
						trees.append({
							"type": ttype,
							"s": ts,
							"chunk": chunk_idx,
							"side": side,
							"dist": dist,
							"pos": tpos,
							"scale": rng.randf_range(0.85, 1.25),
							"yaw": rng.randf_range(0.0, TAU),
						})

			# Rolling lush green hills in background (batched into 1 MultiMesh per chunk)
			if zone_mid != "river":
				var h_count: int = 3 if (zone_mid == "hills" or zone_mid == "loop" or zone_mid == "viaduct") else 2
				for _hi in range(h_count):
					var hs: float = rng.randf_range(s_start + 5.0, s_end - 5.0)
					var hsmp: Dictionary = tr.sample(hs)
					var hdist: float = rng.randf_range(135.0, 225.0)
					var hpos: Vector3 = (hsmp["pos"] as Vector3) + (hsmp["right"] as Vector3) * (float(side) * hdist)
					hpos.y = -4.0
					if not tr.is_near_road_same_height(hpos, 110.0, 140.0):
						props.append({"type": "hill", "s": hs, "chunk": chunk_idx, "side": side, "dist": hdist, "pos": hpos, "yaw": rng.randf_range(0.0, TAU), "scale": rng.randf_range(42.0, 92.0)})

			# Zone-specific props
			if (zone_mid == "city_start" or zone_mid == "city_finish") and chunk_idx % 2 == 0 and side == 1:
				var bss: float = s_start + 55.0
				if not _is_clear_zone(bss):
					var bsmp: Dictionary = tr.sample(bss)
					var bspos: Vector3 = (bsmp["pos"] as Vector3) + (bsmp["right"] as Vector3) * (float(side) * 15.5)
					bspos.y = 0.05
					if not tr.is_near_road_same_height(bspos, MIN_CLEAR_DIST, 5.0):
						props.append({"type": "bus_stop", "s": bss, "chunk": chunk_idx, "side": side, "dist": 15.5, "pos": bspos, "yaw": -float(bsmp["heading"]) - PI * 0.5})
			if (zone_mid == "city_start" or zone_mid == "market") and rng.randf() < 0.45:
				var scs: float = rng.randf_range(s_start + 15.0, s_end - 15.0)
				if not _is_clear_zone(scs):
					var scsmp: Dictionary = tr.sample(scs)
					var scpos: Vector3 = (scsmp["pos"] as Vector3) + (scsmp["right"] as Vector3) * (float(side) * 14.8)
					scpos.y = 0.05
					if not tr.is_near_road_same_height(scpos, MIN_CLEAR_DIST, 5.0):
						props.append({"type": "scooter", "s": scs, "chunk": chunk_idx, "side": side, "dist": 14.8, "pos": scpos, "yaw": -float(scsmp["heading"]) + rng.randf_range(-0.4, 0.4)})
			if (zone_mid == "flyover" or zone_mid == "hills") and rng.randf() < 0.35:
				var cns: float = rng.randf_range(s_start + 20.0, s_end - 20.0)
				if not _is_clear_zone(cns):
					var cnsmp: Dictionary = tr.sample(cns)
					var cnpos: Vector3 = (cnsmp["pos"] as Vector3) + (cnsmp["right"] as Vector3) * (float(side) * 14.6)
					if not tr.is_near_road_same_height(cnpos, MIN_CLEAR_DIST, 5.0):
						props.append({"type": "cones", "s": cns, "chunk": chunk_idx, "side": side, "dist": 14.6, "pos": cnpos, "yaw": -float(cnsmp["heading"])})
			if zone_mid == "city_start" and rng.randf() < 0.6:
				var ps: float = rng.randf_range(s_start + 25.0, s_end - 15.0)
				if not _is_clear_zone(ps):
					var smp: Dictionary = tr.sample(ps)
					var ppos: Vector3 = (smp["pos"] as Vector3) + (smp["right"] as Vector3) * (float(side) * 15.0)
					ppos.y = 0.0
					if not tr.is_near_road_same_height(ppos, MIN_CLEAR_DIST, 5.0):
						props.append({"type": "billboard", "s": ps, "chunk": chunk_idx, "side": side, "dist": 15.0, "pos": ppos, "yaw": -float(smp["heading"])})
			elif zone_mid == "market":
				for _mi in range(2):
					var ms: float = rng.randf_range(s_start + 10.0, s_end - 10.0)
					if not _is_clear_zone(ms):
						var smp: Dictionary = tr.sample(ms)
						var ptype: String = "market_stall" if rng.randf() < 0.65 else "parked_auto"
						var mdist: float = 15.0 if ptype == "parked_auto" else 16.0
						var mpos: Vector3 = (smp["pos"] as Vector3) + (smp["right"] as Vector3) * (float(side) * mdist)
						mpos.y = 0.0
						if not tr.is_near_road_same_height(mpos, MIN_CLEAR_DIST, 5.0):
							props.append({"type": ptype, "s": ms, "chunk": chunk_idx, "side": side, "dist": mdist, "pos": mpos, "yaw": -float(smp["heading"])})
			elif zone_mid == "hills":
				for _ri in range(3):
					var rs: float = rng.randf_range(s_start + 5.0, s_end - 5.0)
					if not _is_clear_zone(rs):
						var smp: Dictionary = tr.sample(rs)
						var rdist: float = rng.randf_range(15.5, 28.0)
						var rpos: Vector3 = (smp["pos"] as Vector3) + (smp["right"] as Vector3) * (float(side) * rdist)
						if not tr.is_near_road_same_height(rpos, MIN_CLEAR_DIST, 5.0):
							props.append({"type": "rock", "s": rs, "chunk": chunk_idx, "side": side, "dist": rdist, "pos": rpos, "yaw": rng.randf_range(0.0, TAU), "scale": rng.randf_range(1.2, 3.0)})
			elif zone_mid == "river":
				var bs: float = s_start + rng.randf_range(20.0, 80.0)
				var smp: Dictionary = tr.sample(bs)
				var bdist: float = rng.randf_range(26.0, 58.0)
				var bpos: Vector3 = (smp["pos"] as Vector3) + (smp["right"] as Vector3) * (float(side) * bdist)
				bpos.y = 0.25
				props.append({"type": "boat", "s": bs, "chunk": chunk_idx, "side": side, "dist": bdist, "pos": bpos, "yaw": rng.randf_range(0.0, TAU)})
			elif zone_mid == "city_finish":
				var bns: float = s_start + 45.0
				if not _is_clear_zone(bns):
					var smp: Dictionary = tr.sample(bns)
					var bnpos: Vector3 = (smp["pos"] as Vector3) + (smp["right"] as Vector3) * (float(side) * 14.5)
					bnpos.y = 0.0
					if not tr.is_near_road_same_height(bnpos, MIN_CLEAR_DIST, 5.0):
						props.append({"type": "banner", "s": bns, "chunk": chunk_idx, "side": side, "dist": 14.5, "pos": bnpos, "yaw": -float(smp["heading"])})

	# Chevron arrow boards 150 m before every sharp corner (radius <= 100 m)
	for sc in tr.sharp_corners:
		var warn_s: float = maxf(20.0, float(sc["start_s"]) - 150.0)
		var dir: float = float(sc["dir"]) # +1 right, -1 left
		var side: int = -1 if dir > 0.0 else 1 # place on outside of approach
		var smp: Dictionary = tr.sample(warn_s)
		var wpos: Vector3 = (smp["pos"] as Vector3) + (smp["right"] as Vector3) * (float(side) * 14.5)
		props.append({
			"type": "arrow_board",
			"s": warn_s,
			"chunk": int(warn_s / CHUNK_LEN),
			"side": side,
			"dist": 14.5,
			"pos": wpos,
			"yaw": -float(smp["heading"]),
			"dir": dir,
		})

	return {"buildings": buildings, "trees": trees, "props": props}
