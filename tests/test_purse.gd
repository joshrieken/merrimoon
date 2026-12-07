extends GutTest
## Buying and selling, as the prototype's Anglers.buy_upgrade and sell.


func test_buying_takes_the_cost_and_raises_the_level_until_max_or_poor() -> void:
	var save := Save.fresh()
	save["gold"] = 260
	assert_eq(Purse.buy(save, "reel"), "")
	assert_eq(int(save["gold"]), 160)
	assert_eq(int(save["upgrades"]["reel"]), 1)
	assert_eq(Purse.buy(save, "reel"), "", "the second level costs 150")
	assert_eq(int(save["gold"]), 10)
	assert_eq(Purse.buy(save, "reel"), "poor")
	assert_eq(int(save["upgrades"]["reel"]), 2, "nothing changes when it can't be paid for")
	save["gold"] = 5000
	assert_eq(Purse.buy(save, "light"), "")
	assert_eq(Purse.buy(save, "light"), "maxed")
	assert_eq(Purse.buy(save, "nope"), "unknown")


func test_selling_one_or_the_whole_bag_at_the_levels_price() -> void:
	var save := Save.fresh()
	save["inventory"] = {"Minnow": 3, "Sardine": 1}
	save["level"] = 2
	var one := Rules.sell_price("Minnow", 2)
	assert_eq(Purse.bag_worth(save), 3 * one + Rules.sell_price("Sardine", 2))
	assert_eq(Purse.sell(save, "Minnow"), one)
	assert_eq(int(save["inventory"]["Minnow"]), 2)
	var rest := Purse.bag_worth(save)
	assert_eq(Purse.sell(save), rest)
	assert_eq(save["inventory"], {})
	assert_eq(int(save["gold"]), one + rest)
	assert_eq(int(save["money_earned"]), one + rest)
	assert_eq(Purse.sell(save), 0, "nothing left to sell")


func test_the_rarest_fish_come_first() -> void:
	assert_eq(Purse.sort_fish(["Minnow", "Bass", "Sardine"])[0], "Bass")
