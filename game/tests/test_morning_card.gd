extends RefCounted

# The card each morning, with what sold yesterday.


func test_every_sold_thing_has_words(t):
	t.eq(MorningCard.sold_words("wood", 3), "3 firewood", "goods off the sign go by their sign")
	t.eq(MorningCard.sold_words("garden_salad", 5), "5 garden salads", "and dishes off the counter by their name")
	t.eq(["garden_salad", "lettuces", "radishes", "grass", "wood", "flowers"].map(func(item): return MorningCard.sold_words(item, 1)), ["1 garden salad", "1 lettuce", "1 radish", "1 cut grass", "1 firewood", "1 flower"], "one of them is for one")
	for item in Things.GOODS + Dishes.ALL:
		t.ok(not MorningCard.sold_words(item, 2).contains("null"), "words for %s" % item)
