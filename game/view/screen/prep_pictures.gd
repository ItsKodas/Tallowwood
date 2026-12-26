class_name PrepPictures
extends RefCounted

# What's drawn on the prep board, as text like IconPictures, in its colors. A dot is see-through. Icons adds the dark edge.

# What each kind of produce looks like once it's chopped. Bread and wraps aren't.
const PIECES := {"lettuces": "pieces_lettuce", "tomatoes": "pieces_tomato", "radishes": "pieces_radish", "pumpkins": "pieces_pumpkin", "strawberries": "pieces_strawberry", "pineapples": "pieces_pineapple", "potatoes": "pieces_potato",
	"beetroot": "pieces_beetroot", "sweet_corn": "pieces_corn", "sweet_potatoes": "pieces_sweet_potato", "watermelons": "pieces_watermelon"}
# One piece of each, for the pile on the board, counted out. Bread's is a slice.
const PIECE := {"lettuces": "piece_lettuce", "tomatoes": "piece_tomato", "radishes": "piece_radish", "pumpkins": "piece_pumpkin", "strawberries": "piece_strawberry", "pineapples": "piece_pineapple", "potatoes": "piece_potato", "loaves": "slice_bread",
	"beetroot": "piece_beetroot", "sweet_corn": "piece_corn", "sweet_potatoes": "piece_sweet_potato", "watermelons": "piece_watermelon"}

const PICTURES := {
	"pieces_lettuce": """
.gl.lg.
lglgllg
glllglg
.gllgl.""",
	"pieces_tomato": """
.rr.rr.
rwrrrrR
rrrrrrR
.RR.RR.""",
	"pieces_radish": """
.ww.ww.
wrwwwrw
rwwrwwr
.rr.rr.""",
	"pieces_pumpkin": """
.oo.yo.
oyoooyY
ooYoyoY
.YY.YY.""",
	"pieces_strawberry": """
.rr.rr.
ryrrryR
rrrrrrR
.rR.rR.""",
	"pieces_pineapple": """
.yy.yy.
yYyyYyY
yyYyyyY
.YY.YY.""",
	"piece_lettuce": """
.lg.
glgl
.gl.""",
	"piece_tomato": """
.rr.
rwrR
.RR.""",
	"piece_radish": """
.ww.
wrww
.rr.""",
	"piece_pumpkin": """
.oy.
oyoY
.YY.""",
	"piece_strawberry": """
.rr.
ryrR
.rR.""",
	"piece_pineapple": """
.yy.
yYyY
.YY.""",
	"pieces_potato": """
.cc.wc.
cwtcwct
wcctwct
.tt.tt.""",
	"piece_potato": """
.wc.
wcct
.tt.""",
	"pieces_beetroot": """
.CC.CC.
CLLCLLK
CLLCLLK
.KK.KK.""",
	"piece_beetroot": """
.CC.
CLLK
.KK.""",
	"pieces_corn": """
.yy.yy.
yccyccY
yccyccY
.YY.YY.""",
	"piece_corn": """
.yy.
yccY
.YY.""",
	"pieces_sweet_potato": """
.ff.ef.
feEfeEf
effEefE
.EE.EE.""",
	"piece_sweet_potato": """
.ef.
effE
.EE.""",
	"pieces_watermelon": """
.r...r.
rkr.rkr
rrrrrrr
ggg.ggg""",
	"piece_watermelon": """
.rr.
rkrr
gggg""",
	"tray": """
...........
...........
...........
...........
...........
sssssssssss
sSSSSSSSSSs
.sSSSSSSSs.
...sssss...""",
	"tray_chips": """
...........
.....c.y...
..y.cwyc...
.cwcyccwc..
.ycwcyycwy.
sssssssssss
sSSSSSSSSSs
.sSSSSSSSs.
...sssss...""",
	"tray_sweet_chips": """
...........
.....o.f...
..f.oEof...
.ofoffooE..
.foEofffoE.
sssssssssss
sSSSSSSSSSs
.sSSSSSSSs.
...sssss...""",
	"knife": """
.BB.
.BB.
.BB.
.BB.
.SS.
.ss.
.ssw
.ssw
.ssw
.ssw
.ssw
.ssw
..sw
...w""",
	"bowl": """
...........
...........
...........
...........
wwwwwwwwwww
swwwwwwwwws
.swwwwwwws.
..swwwwws..
...sssss...""",
	"bowl_lid": """
...........
....sss....
..sswwwss..
.swwwwwwws.
sssssssssss
swwwwwwwwws
.swwwwwwws.
..swwwwws..
...sssss...""",
	"plate": """
wwwwwwwwwww
swwwwwwwwws
.sssssssss.""",
	"wrap_plain": """
...........
.ccccccccc.
ccccccccccc
ccccccccccc
ccccccccccc
ccccccccccc
ccccccccccc
.ccccccccc.
...........""",
	"slice_bread": """
.ttttttttt.
tcccccccccb
tcccccccccb
.bbbbbbbbb.""",
	"layer_lettuce": """
.l.lg.gl.l.
glglgllglgl
.gllgllgllg""",
	"layer_tomato": """
.rrr...rrr.
rrwrrrrrwrR
.RRR...RRR.""",
	"layer_beetroot": """
.CCC...CCC.
CLLCCCCCLLK
.KKK...KKK.""",
	"sandwich_paper": """
...........
..wwwwwwww.
.wwwwwwwwww
.wwwwyywwww
.wwwwyywwww
.swwwyywwww
.swwwwwwwww
.sswwwwwwws
..ssssssss.""",
	"wrap_flat": """
...........
.ccccccccc.
cccocrcoccc
ccrcccgcccc
ccgcocccrcc
cccrcgcoccc
ccocccrcgcc
.ccccccccc.
...........""",
	"wrap_rolled": """
...........
...........
.cccccccco.
ccccccccocr
cccccccccgc
ccccccccorc
.ccccccccc.
...........
...........""",
	"wrap_bag": """
...........
.tbtbtbtbt.
.ttttttttt.
.tttyytttt.
.ttyrryttt.
.tttyytttt.
.ttttttttt.
.btttttttb.
..bbbbbbb..""",
	"cup": """
...........
...........
.sssssssss.
.s.......s.
.s.......s.
.s.......s.
..s.....s..
..s.....s..
...sssss...""",
	"cup_lid": """
...........
.sssssssss.
swwwwwwwwws
.syyrrryys.
.srryyyrrs.
.syyrryyrs.
..srrryys..
..syyrrrs..
...sssss...""",
	"cup_lid_melon": """
...........
.sssssssss.
swwwwwwwwws
.srkryyrrs.
.srrryyggs.
.syyrkryys.
..sgrrrys..
..sgkyyrs..
...sssss...""",
	"fridge": """
.sssssssssss.
sswwwwwwwwwSs
swwwwwwwwwwSs
swwwwwwwwwwSs
swwwwwwwwSwSs
swwwwwwwwSwSs
swwwwwwwwwwSs
sSSSSSSSSSSSs
swwwwwwwwwwSs
swwwwwwwwSwSs
swwwwwwwwSwSs
swwwwwwwwwwSs
swwwwwwwwwwSs
sSSSSSSSSSSSs
.S.........S.""",
}


static func texture(name: String) -> ImageTexture:
	return Icons._kept("prep " + name, PICTURES[name])


# The picture for this produce chopped up, or "" for what's not chopped.
static func pieces_of(item: String) -> String:
	return PIECES.get(item, "")


# The picture for one piece of this food, as it lies on its pile.
static func piece_of(item: String) -> String:
	return PIECE.get(item, "")
