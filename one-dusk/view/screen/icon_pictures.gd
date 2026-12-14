class_name IconPictures
extends RefCounted

# Every icon, 11 by 11 chunky pixels, as text. A dot is see-through. Icons adds the dark edge, which keeps them
# readable on noon sand and dusk dirt alike. Each has its own shape, so none relies on its color.

const SIZE := 11
const COLORS := {
	"k": Color("2a2438"), "w": Color("fff3d6"), "c": Color("f2d0a2"), "r": Color("d94a3d"), "R": Color("8f2a36"),
	"g": Color("4fa75a"), "G": Color("2c6b4d"), "l": Color("a5c66b"), "o": Color("ef8a2c"), "y": Color("ffd45c"), "Y": Color("c98f2e"),
	"b": Color("a5673d"), "B": Color("5c3524"), "t": Color("d9a074"), "s": Color("c3ccd6"), "S": Color("747f92"),
	"p": Color("f0b48a"), "u": Color("5f9fe0"), "U": Color("2c4f96"),
}
const PICTURES := {
	# Doing things
	"spoon": """
.......ttt.
......tcctt
......tccct
......ttcct
.....bbttt.
....bb.....
...bb......
..bb.......
.bb........
bb.........
b..........""",
	"lid": """
....SSS....
....SkS....
.....S.....
...sssss...
..swsssss..
.swsssssss.
.sssssssss.
sssssssssss
SSSSSSSSSSS
...........
...........""",
	"lid_off": """
.......S...
....sssss..
..sswsssss.
.sssssssssS
.SSSSSSSS..
...........
.SSSSSSSSS.
SrrwrrrrrrS
SSrrrrrrrSS
sSSSSSSSSSS
.ssssssSSS.""",
	"load": """
....yyy....
....yyy....
..yyyyyyy..
...yyyyy...
....yyy....
.....y.....
.SSSSSSSSS.
SrrwrrrrrrS
SSrrrrrrrSS
sSSSSSSSSSS
.ssssssSSS.""",
	"pick_up": """
.....y.....
....yyy....
...yyyyy...
....yyy....
cc..yyy..cc
cB.......Bc
ccccccccccc
cBtBBBBBtBc
ccccccccccc
cBtBBBBBtBc
ttttttttttt""",
	"put_down": """
....yyy....
....yyy....
...yyyyy...
....yyy....
cc...y...cc
cB.......Bc
ccccccccccc
cBtBBBBBtBc
ccccccccccc
cBtBBBBBtBc
ttttttttttt""",
	"put_back": """
...y.......
..yy.......
.yyyyyyyy..
yyyyyyyyyy.
.yyyyyyyyyy
..yy....yyy
...y.....yy
.........yy
........yyy
.....yyyyy.
.....yyyy..""",
	"taste": """
...ppppp...
..ppppppp..
.ppppppppp.
.pkkpppkkp.
.ppppppppp.
.ppppppppp.
.pkkkkkkkp.
.ppkrrrkpp.
..pprrrpp..
....rrr....
....rRr....""",
	"swap": """
.......y...
.......yy..
.yyyyyyyyy.
.yyyyyyyyyy
.......yy..
...u...y...
..uu.......
uuuuuuuuuu.
.uuuuuuuuu.
..uu.......
...u.......""",
	"knife": """
.........ss
........sws
.......sws.
......sws..
.....sws...
....sws....
....ss.....
..Bk.......
.BB........
BB.........
B..........""",
	"chop_fine": """
...........
...........
.....r.....
...rrRrr...
..rRrrrwr..
.rrrrRrrrr.
rRrwrrrrRrr
rrrrRrrwrrr
ccccccccccc
bbbbbbbbbbb
...........""",
	"chop_chunky": """
...rrrr....
...rwrr....
...rrrR....
...rrRR....
...........
rrrr..rrrr.
rwrr..rwrr.
rrrR..rrrR.
rrRR..rrRR.
ccccccccccc
bbbbbbbbbbb""",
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
	"hand_over": """
...oooo....
..ococoo...
.oooooooo..
wwwwwwwwww.
.SSSSSSSS..
......y....
......yy...
yyyyyyyyy..
yyyyyyyyyy.
......yy...
......y....""",
	"ready": """
.........gg
........ggg
.......ggg.
.......gg..
gg....ggg..
ggg..ggg...
.ggg.gg....
..ggggg....
...ggg.....
....g......
...........""",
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
	"wipe": """
.......bb..
......bbb..
.....bb....
....bb.....
...yy......
..yyyy.....
.yYyYyy....
.yYyYyY....
.y.y.y.....
...........
ww.ww.ww.ww""",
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
	"warning": """
.....y.....
....yyy....
....yyy....
...yykyy...
...yykyy...
..yyykyyy..
..yyykyyy..
.yyyyyyyyy.
.yyyykyyyy.
yyyyyyyyyyy
...........""",
	# Food
	"tomato": """
.....G.....
...gGgg....
..rrggrrr..
.rrrrrrrrr.
rrwrrrrrrrr
rwwrrrrrrrr
rrrrrrrrrrR
rrrrrrrrrrR
.rrrrrrrRR.
..rrrrRRR..
...........""",
	"creek_tomato": """
...G....u..
..gGg...u..
.rrggr.uuu.
rrrrrr.uwu.
rwrrrruuwuu
rwrrrruuuuu
rrrrrrruuu.
rrrrrrrr...
rrrrrrrR...
.rrrrrR....
..rrRR.....""",
	"sauce": """
...........
...SSSSS...
.SSrrrrrSS.
SrrwwrrrrrS
SrrrrrwrrrS
.SSrrrrrSS.
sSSSSSSSSSS
sswsssssssS
.swsssssSS.
..sssssSS..
...........""",
	"beef": """
...........
..wwwww....
.wrrrrrww..
wrrrrrrrrww
wrrwwwwwrrw
wrrrrwrrrRw
wrrrrwrrrRw
.wrrrwrrRw.
..wwrrRRw..
....wwww...
...........""",
	"cooked_beef": """
..w...w....
...w...w...
..w...w....
...........
..bbbbbbb..
.bbBbbBbbb.
bbBbbBbbBbb
bBbbBbbBbbB
SSSSSSSSSSS
.sssssssss.
...........""",
	"chicken": """
...oooo....
..oyooooo..
.oyoooYooo.
.oooYooooo.
.oooooooYo.
..oYooooo..
...ooooo...
.....ww....
......ww...
......wwww.
.......ww..""",
	"cheese": """
...........
.......yy..
.....yyyyy.
...yyyyyyyy
.yyyyyyyyyy
wwwwwwwwwww
yyyYYyyyyyy
yyyYYyyyYyy
yyyyyyyyyyy
yYyyyyYYyyy
...........""",
	"bread": """
...........
..ooooooo..
.ocooocooo.
oocooocoooo
ooooooooooo
oYoooooooYo
.Ycccccccc.
.YcccccccY.
.YcccccccY.
.YYYYYYYYY.
...........""",
	"pickle": """
..yyyyyyy..
..YYYYYYY..
...sssss...
..sgsgsgs..
.ssgsgsgss.
.sggsgsgws.
.sgssgsgws.
.sgsgGsgws.
.sgsgsGggs.
.ssssssss..
...........""",
	"crock": """
....bbb....
..bbbbbbb..
..BBBBBBB..
.cccccccccc
ccgggggcc.c
cggcccggc.c
ccgggggcccc
bbbbbbbbb..
bbbbbbbbb..
.bbbbbbb...
...........""",
	# Dishes
	"parmy": """
...........
..ooooooo..
.oorrrrroo.
oorryyyrroo
orryywyyrro
oorryyyrroo
.oorrrrroo.
wwoooooooww
.wwwwwwwww.
..SSSSSSS..
...........""",
	"roll": """
........oo.
......ocooo
....ocooolo
...ooooglBo
.ocooogBBoo
oooolgBroo.
ooolBBBooY.
oogBroooY..
ooBoooYY...
.oooYY.....
...........""",
	"salad": """
....g......
..gglg.gg..
.glggrrglg.
glgglrrggl.
gglrgggllgg
wwwwwwwwwww
wuwwuwwuwww
.wwwwwwwwS.
..wwwwwSS..
...SSSSS...
...........""",
	"plate": """
...........
...........
...wwwww...
.wwsssssww.
wwswwwwwsww
wswwwwwwwsw
wwswwwwwsww
.wwsssssww.
.SSwwwwwSS.
...SSSSS...
...........""",
	# Wood and fire
	"dry_gum": """
...........
..cccbbbbb.
.ccBccbbbbb
.cBcBcbBBbb
.cBcBcbbbbb
.cBcBcbbbBB
.cBcBcBBbbb
.ccBccbbbbb
..cccBBBBB.
...........
...........""",
	"dry_pine": """
...........
.c.cccccccc
...........
..cccccccc.
..ttttttttc
...........
cccccccccc.
ttttttttttt
...........
..cccccccc.
...tttttt..""",
	"green_gum": """
.......gg..
..gg..gGgg.
.gGgg.ggG..
.ggGgb.....
...gbb..gg.
.....bbgGgg
.gg..bb.gg.
gGggbb.....
.gg.bb.....
....bb.....
....B......""",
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
	"coals": """
...........
...o...o...
....o...o..
...o...o...
...........
...BrrB....
.BrryyrrBB.
BrrBryyrrrB
rryyrrBryyr
BryyrrrryrB
.BBBBBBBBB.""",
	"smoke": """
......ssss.
.....swwsss
.....sssssS
..sss.ssSS.
.swsss.SS..
.ssssS.....
..sSS..ss..
.....sswss.
.....sssSS.
bbbbbbbbbbb
BBBBBBBBBBB""",
	"logs": """
...........
....bbb....
...bcccb...
...bcBcb...
...bcccb...
.bbbbbbbbb.
bcccbbbcccb
bcBcb.bcBcb
bcccb.bcccb
.bbb...bbb.
...........""",
	"light": """
.......o...
......oo...
.....oyo.o.
.....oyyoo.
.....oywyo.
......ywo..
.....rr....
....cc.....
...cc......
..cc.......
.cc........""",
	# Building and money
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
	"bench": """
...........
..ttttttt..
..bbbbbbb..
...B...B...
ttttttttttt
bbbbbbbbbbb
.B.......B.
.B.......B.
BB.......BB
B.........B
...........""",
	"parking": """
.uuuuuuu...
uuwwwwuuu..
uuwwuwwuu..
uuwwuwwuu..
uuwwwwuuu..
uuwwuu.yy..
uuwwuu.yy..
uuwwuyyyyyy
.uuuuyyyyyy
.......yy..
.......yy..""",
	"park": """
.uuuuuuuuu.
uuwwwwwwuuu
uuwwuuwwwuu
uuwwuuuwwuu
uuwwuuwwwuu
uuwwwwwwuuu
uuwwuuuuuuu
uuwwuuuuuuu
uuwwuuuuuuu
.uuuuuuuuu.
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
	# The yard
	"ticket": """
.wwwwwwwww.
.wwwwwwwww.
.wkkkkkkww.
.wwwwwwwww.
.wkkkkwwww.
.wwwwwwwww.
.wkkkkkkww.
.wwwwwwwww.
.wwwwwwwww.
.w.ww.ww.w.
...........""",
	"order": """
..wwwwwww..
.wwwkkkwww.
wwwkwwwkwww
wwwwwwwkwww
wwwwwwkwwww
wwwwwkwwwww
wwwwwwwwwww
.wwwwkwwww.
..wwwwwww..
..www......
..w........""",
	"bell": """
.....Y.....
....yyy....
...yyyyy...
..ywyyyyY..
..ywyyyyY..
..ywyyyyY..
..yyyyyyY..
.yyyyyyyYY.
yyyyyyyyyYY
....YYY....
.....Y.....""",
	"radio": """
.........S.
........S..
.......S...
bbbbbbbbbbb
bBBBBbccccb
bBSSBbcrccb
bBSSBbccccb
bBBBBbbbbbb
bBBBBbybybb
bbbbbbbbbbb
...........""",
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
	"board": """
bbbbbbbbbbb
bkkkkkkkkkb
bkwwwwwkkkb
bkkkkkkkkkb
bkwwwwwwwkb
bkkkkkkkkkb
bkwwwwkkkkb
bkkkkkkkkkb
bbbbbbbbbbb
.b.......b.
b.........b""",
	"semi": """
...........
rrrrrrr....
rwrrrrr.uu.
rrrrrrr.uwu
rrrrrrr.uwu
rrrrrrr.uuu
RRRRRRRSuuu
SSSSSSSSSUU
.sSs...sSs.
..s.....s..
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
	"caravan": """
...........
.wwwwwwww..
wwwwwwwwww.
wuuuwwbbww.
wuuuwwbbww.
wwwwwwbbww.
ooooooooooo
wwwwwwbbwwS
...sSs...SS
....s......
...........""",
	"driver": """
...uuuuu...
..uuuuuuu..
..uuuuuuuuu
..pkppkp...
..pppppp...
...pppp....
.rrrrrrrr..
rrrkkkkkrr.
rrk.....kr.
ppk.....kp.
..kkkkkkk..""",
	"passenger": """
...bbbb....
..bbbbbb...
.bbbbbbbb..
.bpkppkpb..
.bppppppb..
...pppp....
.gggggggg..
gggggggggg.
gg.gggg.gg.
pp.gggg.pp.
...........""",
	"hearty": """
...w..w....
..w..w..w..
...w..w....
...........
.bboobboob.
boobbbobbob
uuuuuuuuuuu
uwuuuuuuuuU
.uuuuuuuuU.
..uuuuuUU..
....UUU....""",
	"kids": """
...rrrr....
..rwrrrr...
.rrwrrrrr..
.rrrrrrrr..
.rrrrrrrR..
..rrrrrR...
...rrRR....
....R......
....w......
.....w.....
....w......""",
	# On the screen all the time
	"note": """
....wwwwwww
....wwwwwww
....w.....w
....w.....w
....w.....w
....w.....w
..www...www
.wwww..wwww
.wwww..wwww
..ww....ww.
...........""",
	"note_off": """
rr..wwwwwww
rrr.wwwwwww
.rrr......w
..rrr.....w
....rrr...w
....wrrr..w
..www.rrrww
.wwww..rrrw
.wwww...rrr
..ww.....rr
...........""",
}
# Smaller ones for the top corner, in the same chunky pixels.
const SMALL := {
	"plus": """
.www.
.wgw.
wwgww
wgggw
wwgww
.wgw.
.www.""",
	"tick": """
.....ww
....wgw
ww.wggw
wgwggw.
wggggw.
.wggw..
..ww...""",
	"sun": """
....y....
.y.....y.
...yyy...
..ywwyy..
y.ywyyy.y
..yyyyy..
...yyy...
.y.....y.
....y....""",
	"moon": """
..www..
.www...
www....
www....
www...w
.wwwww.
..www..""",
	"ticket": """
wwwwwwwwwww
wwwwwwwwwww
wwwwwwwwwww
wwwwwwwwwww
wwwwwwwwwww
wwwwwwwwwww
wwwwwwwwwww
wwwwwwwwwww
wwwwwwwwwww
wwwwwwwwwww
wwwwwwwwwww
wwwwwwwwwww
w.ww.w.ww.w""",
	"tomato": """
...G.....
..gGgrr..
.rrgrrrr.
rrwrrrrrr
rwrrrrrrR
rrrrrrrrR
.rrrrrRR.
..rrRRR..""",
	"spoon": """
.....ttt.
....tccct
....tccct
....ttct.
...bbtt..
..bb.....
.bb......
bb.......
b........""",
	"flame": """
...o.....
...oo..o.
..ooo.oo.
.ooyooooo
.oyyyyoo.
ooywwyyo.
ooywwwyo.
.ooywyoo.
..ooooo..""",
	"hammer": """
.ssss....
sssssS...
SSSSSS...
...bb....
....bb...
.....bb..
......bb.
.......b.""",
	"park": """
.uuuuuuu.
uuwwwwuuu
uuwuuwwuu
uuwuuwwuu
uuwwwwuuu
uuwuuuuuu
uuwuuuuuu
.uuuuuuu.""",
	"coin": """
..yyy..
.ywyyY.
ywyYyyY
ywyYyyY
yyyYyyY
.yyyyY.
..YYY..""",
	"parmy": """
.ooooooo.
oorrrrroo
orryyyrro
oorrrrroo
.ooooooo.
wwwwwwwww
.SSSSSSS.""",
	"roll": """
......oo.
....ocooo
..ocoogBo
.ooolgBoo
ooogBBooY
oogBBooY.
ooBooYY..
.ooYY....""",
	"salad": """
...g..g..
.glggrgg.
glgrggglg
wwwwwwwww
wwwwwwwwS
.wwwwwSS.
...SSS...""",
}
