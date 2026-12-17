class_name IconPictures
extends RefCounted

# Every icon, 11 by 11 chunky pixels, as text. A dot is see-through. Icons adds the dark edge.

const SIZE := 11
const COLORS := {
	"k": Color("2a2438"), "w": Color("fff3d6"), "c": Color("f2d0a2"), "r": Color("d94a3d"), "R": Color("8f2a36"),
	"g": Color("4fa75a"), "G": Color("2c6b4d"), "l": Color("a5c66b"), "o": Color("ef8a2c"), "y": Color("ffd45c"), "Y": Color("c98f2e"),
	"b": Color("a5673d"), "B": Color("5c3524"), "t": Color("d9a074"), "s": Color("c3ccd6"), "S": Color("747f92"),
	"p": Color("f0b48a"), "u": Color("5f9fe0"), "U": Color("2c4f96"),
}
const PICTURES := {
	"parking": """
...........
.UUUUUUUUU.
.UuuuuuuuU.
.UuwwwwuuU.
.UuwuuwwuU.
.UuwuuwwuU.
.UuwwwwuuU.
.UuwuuuuuU.
.UuwuuuuuU.
.UUUUUUUUU.
...........""",
	"loaves": """
...........
...........
....bbbb...
..bbttttb..
.bttcttctb.
.btttttttb.
.bttttttttb
.bctttttttb
.bbbbbbbbbb
...........
...........""",
	"wraps": """
...........
.SSSSSSSS..
.SwwwwwwS..
.SwccccwS..
.SwcpcpwS..
.SwccccwS..
.SwwwwwwS..
.SyYyYyYS..
.SSSSSSSS..
...........
...........""",
	"garden_salad": """
...........
...g.r.l...
..glrglgr..
.lgrlgwlgl.
.wglgrlgrw.
.swwwwwwws.
..swwwwws..
...sssss...
...........
...........
...........""",
	"salad_sandwich": """
...........
...........
..tttttttt.
.tcccccccct
.gglgglgggl
.rrrrrrrrr.
.gglgglggl.
.tcccccccct
..tttttttt.
...........
...........""",
	"pumpkin_wrap": """
...........
.....cc....
....cccc...
...cwccoc..
..ccwcoocc.
..cwccoggc.
..cccocgcc.
...ccccrc..
....cccc...
.....cc....
...........""",
	"fruit_cup": """
...........
..r.y.r.y..
.rryyrryyr.
.uuuuuuuuu.
.uwrryyrru.
..uryyrryu.
..uyrryyru.
...uuuuuu..
....uuuu...
...........
...........""",
	"watering_can": """
...........
..SSSS.....
.S....S....
.S....S..SS
.SsssssS.sS
.SwssssS.S.
.SwssssSS.u
.SwssssSS..
.SsssssS..u
.SsssssS...
..SSSSS....""",
	"hoe": """
...sssss...
..sSSSSbbb.
.sS....bb..
.S....bb...
.....bb....
....bb.....
...bb......
..bb.......
.bb........
bb.........
b..........""",
	"radishes": """
...g...g...
..ggg.gg...
...ggGg....
....GG.....
...rrrr....
..rrwrrr...
..rwrrrr...
..rrrrrR...
...rrrR....
....wR.....
.....w.....""",
	"lettuces": """
...........
...lglgl...
..lglllgl..
.lgllgllgl.
.llgllllgl.
.glllgllll.
.lllglllgl.
.gllwwwllg.
..glwwwlg..
...ggwgg...
...........""",
	"tomatoes": """
.....G.....
...G.G.G...
..rGGGGrr..
.rrrGGrrrr.
.rwrrGrrrr.
.rwrrrrrrR.
.rrrrrrrrR.
.rrrrrrrRR.
..rrrrrRR..
...RRRRR...
...........""",
	"strawberries": """
....G.G....
...GgGg....
..gGgGgG...
..rrgrrr...
.rrrrryrr..
.ryrrrrrr..
.rrrryrrR..
..rrrrrR...
..rryrrR...
...rrrR....
....RR.....""",
	"pumpkins": """
.....G.....
....GG.....
..oooGooo..
.oooYooYoo.
ooyYooooYoo
oyooYooYooY
oyooYooYooY
oooYoooYooY
.ooYoooYoY.
..oooYooY..
...........""",
	"pineapples": """
...g.G.g...
..gGgGgGg..
...GgGgG...
....GgG....
...yYyYy...
..YyYyYyY..
..yYyYyYy..
..YyYyYyY..
..yYyYyYy..
...yYyYy...
....YYY....""",
	"radish_seeds": """
.ccccccccc.
.cwwwwwwwc.
.cwwgwgwwc.
.cwwwGwwwc.
.cwwrrrwwc.
.cwwrrrwwc.
.cwwwrwwwc.
.cwwwwwwwc.
.cbwbwbwbc.
.cwwwwwwwc.
.ttttttttt.""",
	"lettuce_seeds": """
.ccccccccc.
.cwwwwwwwc.
.cwwlllwwc.
.cwlglglwc.
.cwllgllwc.
.cwlglglwc.
.cwwlllwwc.
.cwwwwwwwc.
.cbwbwbwbc.
.cwwwwwwwc.
.ttttttttt.""",
	"tomato_seeds": """
.ccccccccc.
.cwwwwwwwc.
.cwwGGGwwc.
.cwrrGrrwc.
.cwrrrrrwc.
.cwrrrrrwc.
.cwwrrrwwc.
.cwwwwwwwc.
.cbwbwbwbc.
.cwwwwwwwc.
.ttttttttt.""",
	"pumpkin_seeds": """
.ccccccccc.
.cwwwwwwwc.
.cwwwGwwwc.
.cwoYoYowc.
.cwoYoYowc.
.cwoYoYowc.
.cwwoooowc.
.cwwwwwwwc.
.cbwbwbwbc.
.cwwwwwwwc.
.ttttttttt.""",
	"strawberry_runners": """
..gg...gg..
.gGgg.ggGg.
.ggGggGggg.
..gg.G.gg..
.....G.....
....GGr....
...G.G.....
..BBBBBBB..
..bBbBbBb..
...bb.bb...
...b...b...""",
	"pineapple_tops": """
.....G.....
.g..GgG..g.
.gG.GgG.Gg.
..gGGgGGg..
..GgGgGgG..
...GgGgG...
...gGgGg...
....yYy....
....YyY....
.....b.....
....b.b....""",
	"phone": """
...........
...kkkkk...
..kSSSSSk..
..kSuuuSk..
..kSuuuSk..
..kSuuuSk..
..kSuuuSk..
..kSSSSSk..
..kSSwSSk..
..kSSSSSk..
...kkkkk...""",
	"shop": """
...........
rwrwrwrwrwr
rwrwrwrwrwr
.RRRRRRRRR.
.ttttttttt.
.tuutttBBt.
.tuutttBBt.
.ttttttBBt.
.ttttttBBt.
.BBBBBBBBB.
...........""",
	"contacts": """
...........
.SSSSSSSSS.
.SwwwwwwwS.
.SwwBBBwwS.
.SwwpppwwS.
.SwwpppwwS.
.SwwwpwwwS.
.SwuuuuuwS.
.SuuuuuuuS.
.SSSSSSSSS.
...........""",
	"book": """
.yyyyyyyyy.
YyyyyyyyyyY
Yykkkkkkkyw
YyyyyyyyyyY
YyrrryrrryY
YyrkrrrkryY
YyyyrrryyyY
YyyrrrrryyY
YyyyyyyyyyY
YwwwwwwwwwY
.YYYYYYYYY.""",
	"ambulance": """
.....rb....
wwwwwwwww..
wwwrwwwuuu.
wwrrrwwuccu
wwwrwwwuccu
wwwwwwwwwww
rrrrrrrrrrr
wwwwwwwwwwy
SSSSSSSSSSS
.sSs...sSs.
..s.....s..""",
	"truck": """
...........
wwwwwww....
wyyyyywuuu.
wwwwwwwuccu
wyyyyywuccu
wwwwwwwuuuu
wwwwwwwuuuy
SSSSSSSSSSS
.sSs...sSs.
..s.....s..
...........""",
	"axe": """
......bb...
...ss.bb...
..swsbbss..
.wssssbbss.
.wsssbbsss.
.wssSbbss..
..wSbb.....
....bb.....
...bb......
...bb......
..bb.......""",
	"pickaxe": """
..ssssss...
.sSSSswssb.
.S...sbbss.
.....bb.sss
....bb...ss
...bb....Ss
...bb....Ss
..bb.....Ss
.bb.....SS.
bb.........
b..........""",
	"scythe": """
..sssssss..
.bswwwww.s.
.Bb.....w.s
..Bb.....ws
...Bb.....S
...BBb.....
.....Bb....
......Bb...
.......Bb..
........Bb.
.........Bb""",
	"wood": """
...........
...bbbbb...
..bttttbb..
..btcctbb..
..bttttbb..
.bbbbbbbbb.
bttttbttttb
btcctbtcctb
bttttbttttb
.bbbb.bbbb.
...........""",
	"sticks": """
.......b...
.b....bb.b.
.bb..bb.bb.
..bb.b.bb..
...bbtbb...
..cccccc...
...btbb....
..bb.bbb...
.bb..b.bb..
bb..bb..bb.
b...b....b.""",
	"stone": """
...........
...sssss...
..swwssss..
.swwssssSs.
.swsssssSS.
.sssssssSS.
.ssssssSSS.
.SssssSSSS.
..SSSSSSS..
...........
...........""",
	"gravel": """
...........
.....ss....
....swsS...
....ssSS...
..ss.SS.ss.
.swsS..swsS
.ssSS..ssSS
..SS.ss.SS.
.ss.swsSss.
swsSssSSwsS
.SS..SS.SS.""",
	"grass": """
.l.......l.
.gl..l..lg.
..g..g..g..
..gl.g.lg..
...glglg...
...ggggg...
...yyyyy...
...gGgGg...
..glGgGlg..
..g.G.G.g..
...........""",
	"flowers": """
..w.....y..
.wyw...yoy.
..w..r..y..
..g.ryr.g..
..g..r..g..
...g.g.g...
...ggggg...
....ggg....
...ccccc...
....ggg....
...g.g.g...""",
	"crate": """
...........
.bbbbbbbbb.
.btttttttb.
.bbbbbbbbb.
.btttttttb.
.bbbbbbbbb.
.btttttttb.
.bbbbbbbbb.
.btttttttb.
.BBBBBBBBB.
...........""",
	"bed": """
...........
B..........
Bwww.......
Bwwwrrrrrr.
Bwwrrrrrrrr
Bccrrrrrrrr
Bbbbbbbbbbb
BBBBBBBBBBB
B.........B
B.........B
...........""",
	"path": """
...........
....ssss...
...swsssS..
....SSSS...
.sss.......
swssS.sss..
sssSSsswsS.
.SSS.ssssS.
...sssSSS..
..swssS....
...SSS.....""",
	"fence": """
...........
.b...b...b.
.b...b...b.
ttttttttttt
.b...b...b.
.b...b...b.
ttttttttttt
.b...b...b.
.b...b...b.
.B...B...B.
...........""",
	"hammer": """
...........
.sssss.....
sssssssS...
SSSSSSSS...
...bb......
....bb.....
.....bb....
......bb...
.......bb..
........bb.
.........b.""",
	"bin": """
....SSS....
.sssssssss.
.SSSSSSSSS.
...........
..sssssss..
..sSsSsSs..
..sSsSsSs..
..sSsSsSs..
..sSsSsSs..
..sSsSsSs..
...sssss...""",
	"pencil": """
........RR.
.......wRRR
......yywRR
.....yyyyw.
....yyyyy..
...yyyyy...
..yyyyy....
.tyyyy.....
.ttyy......
.ttt.......
...........""",
	"up": """
...........
.....w.....
....www....
...wwwww...
..wwwwwww..
.wwwwwwwww.
....www....
....www....
....www....
....www....
...........""",
	"cross": """
...........
.rr.....rr.
.rrr...rrr.
..rrr.rrr..
...rrrrr...
....rrr....
...rrrrr...
..rrr.rrr..
.rrr...rrr.
.rr.....rr.
...........""",
	"plus": """
..w..
..w..
wwwww
..w..
..w..""",
	"minus": """
.....
.....
wwwww
.....
.....""",
	"flame": """
....o......
....oo.....
...ooo..o..
..oooo.oo..
..ooyooooo.
.oooyyoooo.
.ooyyyyyoo.
.ooywwyyoo.
.ooywwwyoo.
..ooywyoo..
...ooooo...""",
	"house": """
.....r.....
....rrr....
...rrrrr...
..rrrrrrr..
.rrrrrrrrr.
RRRRRRRRRRR
.ctttttttc.
.ctyyttBtc.
.ctyyttBBc.
.cttttBBBc.
.cccccBBBc.""",
	"planks": """
...........
...........
..cccccccc.
.ctttttttb.
cccccccctb.
tttttttbbb.
cccccccccc.
ctttttttttb
tttttttttbb
bbbbbbbbbb.
...........""",
	"bricks": """
...........
...........
..rrrrrr...
..rrrrrR...
..RRRRRR...
rrrrr.rrrrr
rrrrR.rrrrR
RRRRR.RRRRR
rrrrr.rrrrr
rrrrR.rrrrR
RRRRR.RRRRR""",
	"glass": """
...........
.bbbbbbbbb.
.bsswbsssb.
.bswsbsswb.
.bwssbswsb.
.bbbbbbbbb.
.bsssbsswb.
.bsswbswsb.
.bswsbwssb.
.bbbbbbbbb.
...........""",
	"plank": """
........ttt
......tttcc
....tttccb.
..tttccb...
.tccbb..ttt
.bb...tttcc
....tttccb.
..tttccb...
.tccbb.....
.bb........
...........""",
	"coin": """
...yyyyy...
..yyyyyyY..
.yywwyyyyY.
yywyyyyyyyY
yywyyYYyyyY
yyyyyYYyyyY
yyyyyYYyyyY
yyyyyyyyyyY
.yyyyyyyYY.
..yyyyyYY..
...YYYYY...""",
	"sign": """
ywywywywywy
wcccccccccw
ycrrrrrrrcy
wcccccccccw
ycrrrrrcccy
wcccccccccw
ywywywywywy
..S.....S..
..S.....S..
..S.....S..
...........""",
	"ute": """
...........
......uuu..
.....uwwwu.
.....uwwwu.
.....uwwwuu
UuuuuuuuuuU
UuuuuuuuuuY
UUUUUUUUUUU
.sSs...sSs.
..s.....s..
...........""",
	"note": """
...wwwwwwww
...wwwwwwww
...w......w
...w......w
...w......w
...w......w
...w......w
.www....www
wwww...wwww
wwww...wwww
.ww.....ww.""",
	"note_off": """
rr.wwwwwwww
rrr.wwwwwww
.rrr......w
..rrr.....w
...rrr....w
....rrr...w
...w.rrr..w
.www..rrr.w
wwww...rrr.
wwww....rrr
.ww......rr""",
	"wireless": """
.S.........
..S........
...S.......
.ttttttttt.
.bbbbbbbbb.
.BcwcBwwwB.
.BoooBbbbB.
.BcwcBwwwB.
.BcBcBbbbB.
.BBBBBBBBB.
..k.....k..""",
	"bell": """
...........
.....y.....
.....S.....
....yyy....
...yywyy...
..yywyyyY..
..yyyyyyY..
.YyyyyyyyY.
.YYYYYYYYY.
BBBBBBBBBBB
.B.......B.""",
	"small_pack": """
...........
....BBB....
...B...B...
..bbbbbbb..
..btttttb..
..bBBBBBb..
..btbbbtb..
..btbbbtb..
..btttttb..
..bbbbbbb..
...........""",
	"day_pack": """
....UUU....
...U...U...
..UUUUUUU..
.UuuuuuuuU.
.UuuuuuuuU.
.UUUUUUUUU.
.UuuUyUuuU.
.UuuuuuuuU.
.UuuuuuuuU.
.UUUUUUUUU.
...........""",
	"hiking_pack": """
..ooooooo..
..oyyyyyo..
..ooooooo..
.GGGGGGGGG.
.GgggggggG.
.GGGGGGGGG.
.GgSgggSgG.
.GgggggggG.
.GgGGGGGgG.
.GgggggggG.
.GGGGGGGGG.""",
	"sun": """
....y....
.y..y..y.
..ywwwy..
..wyyyw..
yywyyywyy
..wyyyw..
..ywwwy..
.y..y..y.
....y....""",
	"moon": """
...www...
..www....
.www.....
.www.....
.www.....
.wwww...w
..wwwwww.
...wwww..
.........""",
}
