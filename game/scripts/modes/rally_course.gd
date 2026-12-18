extends RefCounted

const LENGTH := 1800.0
const TITLES := ["Royal Freight Road", "Pip's Market Run", "Night Shift Express"]
const TIPS := [
	"Draft behind a rival on the forest road. Mail flags mark shortcuts.",
	"Cut through the market. Hop the cargo on the gold side roads.",
	"Ride the tram bends after dark. Take gold ramps over the walls.",
]
const LANES := [-0.64, 0.0, 0.64]
const GLYPHS := {"P": "parcel", ">": "ramp", "X": "crate"}
# The first stretch teaches each mechanic. Every wall has a safe lane
# or a ramp just before it. The other runs revisit the districts in new orders.
const ROUTES := [
	[
		[88, "PPP"],
		[173, ".>."],
		[246, "P.X"],
		[302, ">XP"],
		[368, "XP."],
		[456, ".X>"],
		[536, "P.P"],
		[592, "X>."],
		[667, ".PP"],
		[742, "XX>"],
		[808, ".PX"],
		[881, ">.P"],
		[949, ".XX"],
		[1005, ".P."],
		[1064, "P.>"],
		[1142, "X.P"],
		[1210, ">X."],
		[1285, "PP."],
		[1354, ".X>"],
		[1410, "XP."],
		[1470, ">.X"],
		[1535, ".PP"],
		[1600, "X>P"],
		[1664, ".XX"],
		[1732, ".>>"]
	],
	[
		[72, "P>P"],
		[145, ".XP"],
		[213, "XP>"],
		[275, ".XX"],
		[335, "P>."],
		[416, "XPX"],
		[478, ".>."],
		[540, "P.X"],
		[602, ">XP"],
		[677, "XX."],
		[747, "PPP"],
		[816, ".>X"],
		[881, ".X>"],
		[941, "XPX"],
		[1011, ">.P"],
		[1083, ".XX"],
		[1154, "P.P"],
		[1220, ".>."],
		[1276, "XPX"],
		[1336, ">.P"],
		[1395, ".XX"],
		[1454, "XP."],
		[1508, "PX>"],
		[1563, "XX."],
		[1627, ".P."],
		[1684, ">X."],
		[1742, ".>X"]
	],
	[
		[70, "PPP"],
		[133, ">.>"],
		[175, "X.X"],
		[252, ".>."],
		[283, "XXX"],
		[354, "PP."],
		[419, ".X>"],
		[481, "XX."],
		[550, "P>P"],
		[583, "XXX"],
		[646, ".XP"],
		[712, ".>."],
		[784, "PX."],
		[841, ">.X"],
		[878, "XX."],
		[947, "PP."],
		[1009, "X.>"],
		[1070, ".XP"],
		[1129, ".>X"],
		[1162, "XXX"],
		[1232, ".PP"],
		[1302, ">X."],
		[1375, "PX>"],
		[1443, "XP."],
		[1513, ".>."],
		[1548, "XXX"],
		[1616, "P.P"],
		[1673, "X.>"],
		[1737, ".>>"]
	]
]
# Start, end and side of each postal service lane.
const CUTS := [
	[[323, 470, -1], [1030, 1180, 1], [1460, 1608, -1]],
	[[182, 345, 1], [621, 794, -1], [956, 1120, 1], [1370, 1542, -1]],
	[[370, 523, -1], [789, 966, 1], [1240, 1418, -1]]
]
const DISTRICTS := [[0, 1, 2], [2, 0, 1], [1, 0, 2]]

var route: int
var gates: Array[Dictionary] = []


func _init(index := 0) -> void:
	route = index
	var rows: Array = ROUTES[index]
	for j in rows.size():
		var row: Array = rows[j]
		var wall: bool = row[1] == "XXX"
		var launch: bool = j + 1 < rows.size() and rows[j + 1][1] == "XXX"
		for i in 3:
			var glyph: String = row[1][i]
			if glyph != ".":
				var gate := {"z": float(row[0]), "x": LANES[i], "kind": GLYPHS[glyph]}
				if wall:
					gate.wall = true
				if launch and glyph == ">":
					gate.launch = true
				gates.append(gate)
	for cut in CUTS[index]:
		var x: float = 1.29 * cut[2]
		gates.append({"z": cut[0] + 12.0, "x": x, "kind": "ramp"})
		gates.append({"z": cut[0] + 83.0, "x": x, "kind": "crate"})
		gates.append({"z": cut[1] - 18.0, "x": x, "kind": "ramp"})
	gates.append({"z": LENGTH, "x": 0.0, "kind": "finish"})
	gates.sort_custom(func(a, b): return a.z < b.z)


func district(metres: float) -> int:
	return DISTRICTS[route][clampi(floori(metres / 600.0), 0, 2)]


# Scenery anchors are 25 m apart. Replace the nearest prop before the cut.
func mailbox(metres: float) -> int:
	for cut in CUTS[route]:
		if metres == floorf(cut[0] / 25.0) * 25.0:
			return cut[2]
	return 0


func side_road(metres: float) -> int:
	for cut in CUTS[route]:
		if metres >= cut[0] and metres <= cut[1]:
			return cut[2]
	return 0


func bend(metres: float) -> float:
	var phase: float = metres * [0.012, 0.017, 0.021][route] + 0.62
	return sin(phase) + 0.32 * cos(phase * 2.1)
