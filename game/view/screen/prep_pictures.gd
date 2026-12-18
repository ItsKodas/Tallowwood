class_name PrepPictures
extends RefCounted

# What's drawn on the prep board, as text like IconPictures, in its colors. A dot is see-through. Icons adds the dark edge.

# What each kind of produce looks like once it's chopped. Bread and wraps aren't.
const PIECES := {"lettuces": "pieces_lettuce", "tomatoes": "pieces_tomato", "radishes": "pieces_radish", "pumpkins": "pieces_pumpkin", "strawberries": "pieces_strawberry", "pineapples": "pieces_pineapple"}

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
	"board": """
........................
.tttttttttttttttttttttt.
tccttcctttcctttttccttttB
ttttttttttttttttttttttBB
tttcctttttttcctttttcttbB
ttttttttttttttttttttttbB
tctttttccttttttttcctttbB
ttttttttttttttttttttttbB
ttccttttttttcctttttttttB
tttttttttcctttttcttttttB
ttttcttttttttttttttctttB
tttttttttttttttttttttttB
.bbbbbbbbbbbbbbbbbbbbbb.
........................""",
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
	"bowl_full": """
...........
...g.r.l...
..glrglgr..
.lgrlgwlgl.
wglgrlgrwlw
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
	"sandwich": """
...........
..tttttttt.
.tcccccccct
.tcccccccct
.gglgglgggl
.rrrrrrrrr.
.gglgglggl.
.tcccccccct
..tttttttt.""",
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
	"cup_full": """
...........
...r...y...
.syryrryrs.
.syyrrryys.
.srryyyrrs.
.syyrryyrs.
..srrryys..
..syyrrrs..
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
