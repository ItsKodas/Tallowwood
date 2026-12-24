class_name PaperStories
extends RefCounted

# What the paper prints on a day with no big news, and its notices. Paper picks from here, and no story's told twice until they've
# all been told.
#
# A new one goes anywhere in STORIES, with an id nobody's used: saves keep the ids of those they've had. pic is a picture from Icons.
# The town's own people are in Town.SHOPS and Pages.BUSINESSES, and stories keep to who they are there. No real people, brands or
# papers, nothing unkind, no days of the week, as the game has none, and nothing about what Research hasn't shown yet.

const STORIES: Array[Dictionary] = [
	# Bert's goat.
	{"id": "goat_loose", "pic": "board_welcome", "head": "GOAT AT LARGE", "words": "Bert's goat got out again and was last seen heading up the main street with a doormat. The doormat said WELCOME. Nobody has tried to take it back."},
	{"id": "goat_home", "pic": "taxi", "head": "GOAT TAKES CAB", "words": "Wal looked in the mirror halfway home from town and found Bert's goat sitting up in the back. There was no fare owing. Wal says it was good company and didn't touch the radio."},
	{"id": "goat_council", "pic": "grass", "head": "GOAT EATS MINUTES", "words": "The council has no record of its last meeting. Bert's goat has. Everyone agrees something was decided, and that it was probably about the pothole."},
	{"id": "goat_hat", "pic": "find_crossing_sign", "head": "HAT MYSTERY SOLVED", "words": "Four hats have gone missing from the bowls club since the rain. They've turned up in a neat row behind Bert's. The goat was asleep on the best one."},
	{"id": "goat_portrait", "pic": "old_picture_frame", "head": "PORTRAIT UNVEILED", "words": "The art group's painting of Bert's goat now hangs in Bert's Old Wares. It isn't for sale. The goat has seen it once and seemed pleased."},
	{"id": "goat_race", "pic": "flowers", "head": "GOAT COMES SECOND", "words": "Bert's goat came second in the garden show, in the class for best hedge. It had eaten the hedge that came first. The judges say the rules will be looked at."},
	# The pothole and the council.
	{"id": "hole_birthday", "pic": "coin", "head": "HAPPY BIRTHDAY, HOLE", "words": "The pothole outside the council office is ten years old. There was a cake with ten candles. The mayor made a short speech, stepped back, and is recovering well."},
	{"id": "hole_fixed", "pic": "gravel", "head": "POTHOLE FIXED, BRIEFLY", "words": "The council filled the pothole on the main street yesterday morning. By lunch the pothole had eaten the lot, and a traffic cone. It looks well on it."},
	{"id": "hole_fish", "pic": "find_water_bag", "head": "FISHING CLUB MOVES", "words": "After a good drop of rain the fishing club held its meet at the pothole, to save on fuel. Nothing was caught, which the club says is about usual."},
	{"id": "hole_name", "pic": "sign", "head": "NAME THAT HOLE", "words": "The council asked the town to name the pothole. There were sixty-one entries. Fifty-eight of them were the mayor's name, so the council will ask again."},
	{"id": "hole_listed", "pic": "find_road_map", "head": "HOLE ON THE MAP", "words": "The new district map is out, and the pothole is on it. It's down as a lake. The caravan park has already asked if it can have lake views on its sign."},
	{"id": "council_bin", "pic": "bin", "head": "NEW BIN FOR TOWN", "words": "Tallowwood has a second bin. The council put it beside the first one so it wouldn't be lonely. A ribbon was cut, then put in the bin."},
	{"id": "council_sign", "pic": "sign", "head": "SIGN SAYS SIGN", "words": "A council sign on the south footpath reads SIGN GOES HERE. It has been up a month. Visitors are stopping for photos, so the council has decided it meant it."},
	{"id": "council_clock", "pic": "find_servo_clock", "head": "TOWN CLOCK RIGHT", "words": "The town clock was right twice yesterday, which is as good as it's ever been. Ray has offered to turn it off and on again. The council is thinking about it."},
	{"id": "council_bench", "pic": "find_bus_bench", "head": "BENCH HELD UP", "words": "The meeting about a new bench ran long because there was nowhere to sit. Everyone voted for the bench by leaning on something. It passed."},
	{"id": "council_tree", "pic": "wood", "head": "TREE STAYS PUT", "words": "The council went to measure the big gum on the main street and found six kids, two lunches and a kookaburra up it. It has been marked as in use."},
	# The bowls club.
	{"id": "bowls_win", "pic": "sun", "head": "BOWLS CLUB WINS", "words": "The Tallowwood bowls club has won its first match in eleven years. The other side's bus broke down. The cup is on the bar, and nobody's allowed to touch it."},
	{"id": "bowls_shoes", "pic": "grass", "head": "SHOES OPTIONAL", "words": "Barefoot bowls was a great success. Everyone went home happy, and most went home in the right shoes. If yours feel big today, ring the club."},
	{"id": "bowls_dark", "pic": "moon", "head": "NIGHT BOWLS, NO LIGHT", "words": "The lights failed at the bowls club during the last end. Play went on by torch. Both sides believe they won, and nobody has the heart to look into it."},
	{"id": "bowls_raffle", "pic": "coin", "head": "RAFFLE GOES WRONG", "words": "The bowls club raffled a meat tray and the same person won it six times running. The person was selling the tickets. A new raffle will be held, with snags for all."},
	{"id": "bowls_lawn", "pic": "watering_can", "head": "GREEN IS GREENER", "words": "The bowls club won't say what it's feeding the grass. Marlene knows, and has told everyone who came in, and a few who were only walking past."},
	# Bert's Old Wares.
	{"id": "bert_teapot", "pic": "old_teapot", "head": "TEAPOT RETURNS", "words": "A teapot sold by Bert forty years ago has come back in a box of odds and ends. Bert knew it straight away by the chip. The tea in it was off."},
	{"id": "bert_stories", "pic": "find_typewriter", "head": "EVERYTHING HAS A STORY", "words": "A visitor asked Bert for the story behind a hubcap and left three hours later with the hubcap, a belly full of tea and a fair idea of 1962."},
	{"id": "bert_key", "pic": "old_kero_tin", "head": "MYSTERY KEY", "words": "Bert has a tin of two hundred keys and no idea what any of them open. The town has been bringing in its locks. So far it's keys two hundred, locks nil."},
	{"id": "bert_dust", "pic": "find_kero_lamp", "head": "SPRING CLEAN CALLED OFF", "words": "Bert dusted the top shelf and found a second shelf. Work has stopped until someone can say what's on it. Everyone's been asked not to sneeze."},
	{"id": "bert_clocks", "pic": "find_servo_clock", "head": "ALL CLOCKS AGREE", "words": "For one minute yesterday every clock in Bert's Old Wares told the same time. Bert was out the back. Two customers saw it, and one of them cried a little."},
	# Lorna's neon.
	{"id": "lorna_bright", "pic": "neon_star", "head": "TOWN GLOWS PINK", "words": "Lorna tested every sign in the shop at once and the whole street went pink. Two people proposed. Lorna says to give some warning next time, love."},
	{"id": "lorna_moths", "pic": "neon_leaf", "head": "MOTHS LOVE IT", "words": "Lorna's window had its best night yet, with about four thousand visitors. All of them were moths. Not one bought a thing, but they stayed till morning."},
	{"id": "lorna_spelling", "pic": "neon_open", "head": "OPNE FOR BUSINESS", "words": "Lorna made a sign for a cafe up north that says OPNE. The cafe has kept it. More people come in to point it out than ever came in to eat."},
	{"id": "lorna_kooka", "pic": "neon_kookaburra", "head": "BIRD FOOLED BY BIRD", "words": "A kookaburra has been laughing at the neon one over Ray's for a week. The neon one hasn't laughed back. Lorna says to give it time."},
	# Ray's radios.
	{"id": "ray_fixes", "pic": "wireless", "head": "RAY FIXES THE LOT", "words": "Ray mended eleven radios before lunch yesterday by turning them off and on again. The twelfth wasn't plugged in. Ray calls it the best day of the year so far."},
	{"id": "ray_song", "pic": "note", "head": "STUCK ON ONE SONG", "words": "A radio in Ray's window has played the same song for three days. Ray can't find the fault. Half the street now knows the words, and the barber knows the dance."},
	{"id": "ray_toaster", "pic": "flame", "head": "TOASTER GETS CRICKET", "words": "Ray has been fixing a toaster that picks up the cricket. The owner has asked for it back as it is. It only burns the toast when there's a wicket."},
	{"id": "ray_quiet", "pic": "valve_radio", "head": "ONE QUIET HOUR", "words": "The power went off on the main street for an hour. People sat out the front of the shops and talked. Ray got it going again, and it was a while before anybody said thanks."},
	# Col's camping.
	{"id": "col_walk", "pic": "day_pack", "head": "COL BACK FROM WALK", "words": "Col is back from testing a new pack on a long walk to nowhere. Asked what nowhere was like, Col said it was good, but it's getting busy."},
	{"id": "col_tent", "pic": "canvas_awning", "head": "TENT GOES UP", "words": "Col put up a six person tent in the shop to show how easy it is. It took six people. They've been told they can come out any time they find the zip."},
	{"id": "col_chair", "pic": "camp_chair", "head": "CHAIR STILL TAKEN", "words": "The camp chair across from Col's has been sat in every fine day for years by the same person, who's just trying it out. Col says there's no rush."},
	{"id": "col_billy", "pic": "find_thermos", "head": "BILLY BOILS AT LAST", "words": "Col left a billy on at the school camp and told everyone not to watch it. Everyone looked away, and it boiled. The science class is very excited."},
	# Dot and Marlene.
	{"id": "dot_pumpkin", "pic": "pumpkins", "head": "PUMPKIN WON'T FIT", "words": "Dot grew a pumpkin so big it can't come out of the shed. The shed has been entered in the show instead. Dot says if it grows, it wins."},
	{"id": "dot_plant", "pic": "pot_fern", "head": "FERN DOING FINE", "words": "A customer brought a sick fern in to Dot, who had a quiet word with it. It has picked up. Dot won't say what was said, only that it needed saying."},
	{"id": "dot_label", "pic": "radish_seeds", "head": "SEEDS MIXED UP", "words": "A box of seed packets went out with no names on. Dot says to plant them anyway and ring when something comes up, because it's the nicest way to get mail."},
	{"id": "dot_snail", "pic": "lettuces", "head": "SNAIL RACE RESULT", "words": "The snail race that started at Dot's last month has finished. The winner took nineteen days and ate the finish line. All snails have been let go, slowly."},
	{"id": "marlene_advice", "pic": "flowers", "head": "ADVICE STILL FREE", "words": "Marlene has told the paper how to lay out its front page, where to put the pictures, and to stand up straight. We have done two of the three."},
	{"id": "marlene_roses", "pic": "flowers", "head": "ROSES HEAR IT ALL", "words": "Marlene's roses are the best they've ever been, and Marlene puts it down to talking to them. The roses were not asked. Next door has bought a fence."},
	# Wal's cabs.
	{"id": "wal_count", "pic": "taxi", "head": "WAL HITS A MILLION", "words": "Wal's cab has done a million, though Wal can't say if that's miles or kilometres. It was marked with a wave to a cow, who has seen most of it."},
	{"id": "wal_lost", "pic": "find_road_map", "head": "WAL TAKES LONG WAY", "words": "Wal took a wrong turn yesterday for the first time in thirty years, and found a lovely spot by a creek. The passenger has asked to be lost again next week."},
	{"id": "wal_umbrella", "pic": "bin", "head": "NINE LEFT BROLLIES", "words": "Wal has nine umbrellas from the back seat of the cab and would like to give them back. All are black. Wal suggests everyone just take one and be friends."},
	{"id": "wal_kids", "pic": "taxi", "head": "ARE WE THERE YET", "words": "A family of six rode with Wal and asked if they were there yet forty-four times. On the forty-fifth they were. Wal pulled over and everybody clapped."},
	# The barber.
	{"id": "barber_same", "pic": "neon_star", "head": "SAME AGAIN, THANKS", "words": "The Tallowwood barber has added a second haircut to the board. After a week, everyone has gone back to the first one. The board has been wiped."},
	{"id": "barber_talk", "pic": "contacts", "head": "BARBER RUNS OUT", "words": "The barber ran out of things to say halfway through a trim. The pair of them sat quietly for ten minutes. Both say it was the nicest haircut they've had."},
	{"id": "barber_dog", "pic": "flowers", "head": "DOG GETS A TRIM", "words": "A dog walked into the barber's, sat in the chair and waited its turn. It got a short back and sides. Nobody knows whose it is, but it looks very sharp."},
	# Everyone else about town.
	{"id": "bev_delivery", "pic": "glass", "head": "GLASS ARRIVES WHOLE", "words": "Bev's truck drove clean through town without a single rattle. People came out of the shops to look. It turned out Bev had left the glass at home."},
	{"id": "timber_straight", "pic": "planks", "head": "STRAIGHT BOARD FOUND", "words": "Gully Road Timber has found a perfectly straight board. It's up on the wall in a frame. The frame is a bit crooked, so it all evens out."},
	{"id": "hollis_snags", "pic": "flame", "head": "SNAGS SECRET SAFE", "words": "Hollis has been offered a lawnmower for what's in the snags, and said no. A better lawnmower has been offered. The paper will tell you if anything changes."},
	{"id": "band_tuba", "pic": "bell", "head": "BAND FINDS TUBA", "words": "The town band's missing tuba was under a tarp behind the hall, with a family of wrens in it. The band will do quiet songs until they've moved out."},
	{"id": "school_play", "pic": "moon", "head": "TREE STEALS THE SHOW", "words": "The school play got a standing clap. The best part went to the smallest kid, who was third tree from the left, and waved at everyone the whole way through."},
	{"id": "library_book", "pic": "find_suitcase", "head": "BOOK BACK AT LAST", "words": "A library book has come home fifty-one years late, with a note that said the ending was worth it. The library has let the fine go and put the book on hold."},
	{"id": "magpie_truce", "pic": "find_delivery_bike", "head": "MAGPIE CALLS TRUCE", "words": "The magpie by the hall has stopped swooping the postie. It rides on the handlebars now. The postie says they've both said things they didn't mean."},
	{"id": "bunting_up", "pic": "bunting", "head": "BUNTING STAYS UP", "words": "Nobody can remember what the bunting on the main street was put up for. The town has voted to leave it there, in case it was something good."},
	{"id": "lamington_drive", "pic": "find_lunch_tin", "head": "LAMINGTONS SOLD OUT", "words": "The hall raised enough from lamingtons to fix its roof. It rained during the last tray. People stood under the hole with a plate, for old times' sake."},
]

# One's in the paper each day, in turn. What a shop sells and when it's open is as true as it is in town.
const NOTICES: Array[String] = [
	"WAL'S CABS. To town and home again. Ring from your phone and stand by the mailbox.",
	"LOST: one glove, left hand. FOUND: one glove, left hand. The owners may like to talk.",
	"DOT'S SEEDS & SPROUTS. If it grows, Dot's got it. On the main street, 9 to 5.",
	"FREE to a good home: a rooster. Early riser. Very early.",
	"BERT'S OLD WARES. Have a squiz, no rush. New old things every few days.",
	"BOWLS CLUB. All welcome, shoes optional. Bring a plate. Please take the plate home.",
	"RAY'S RADIO & REPAIRS. Have you tried turning it off and on? So has Ray. 9 to 5.",
	"WANTED: a ladder, to get a ladder down off a roof.",
	"LORNA'S SIGNS & NEON. If they can't see you from the road, see Lorna.",
	"TO WHOEVER left a casserole on the step: thank you. It was lovely. Who are you?",
	"COL'S CAMPING & DISPOSALS. Every pack tested on a long walk to nowhere. 9 to 5.",
	"SWAP: a boat for a better boat, or a trailer for no boat.",
	"TOWN BAND needs a triangle player. No experience needed. Must be patient.",
	"FOUND: a very good stick. Owner can have it back if they can say what's good about it.",
]


static func story(id: String) -> Dictionary:
	for one in STORIES:
		if one.id == id:
			return one
	return {}
