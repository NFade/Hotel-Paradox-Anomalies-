-- Relative weights at 1x luck. Only tiers with a room variant participate.
return {
	Locations = {
		Common    = { Weight = 56, Pay = 1,   Luck = 1,    Chance = 0.68, Min = "Common" },
		Uncommon  = { Weight = 26, Pay = 1.5, Luck = 1.25, Chance = 0.68, Min = "Uncommon" },
		Expanded  = { Weight = 11, Pay = 2.5, Luck = 1.5,  Chance = 0.72, Min = "Uncommon" },
		Rare      = { Weight = 5,  Pay = 5,   Luck = 2,    Chance = 0.78, Min = "Uncommon" },
		Epic      = { Weight = 1.5, Pay = 12, Luck = 2.4,    Chance = 0.78, Min = "Rare" },
		Legendary = { Weight = 0.4, Pay = 30, Luck = 2.8,    Chance = 0.78, Min = "Epic" },
		Mythic    = { Weight = 0.1, Pay = 100,Luck = 3.2,   Chance = 0.80, Min = "Epic" },
	},
	Anomalies = {
		Common = { Rank = 1, Color = "98F0DA" },
		Uncommon = { Rank = 2, Color = "9DFA65" },
		Rare = { Rank = 3, Color = "69CBFF" },
		Epic = { Rank = 4, Color = "DA96FF" },
		Legendary = { Rank = 5, Color = "FFD365" },
		Mythic = { Rank = 6, Color = "FF6088" },
	},
	Modifiers = {
		{ Id = "Normal", Weight = 82, Pay = 1 },
		{ Id = "Giant", Weight = 13, Pay = 2 },
		{ Id = "Phantom", Weight = 4, Pay = 5 },
		{ Id = "Rainbow", Weight = 1, Pay = 25 },
	},
	HardLuck = 1.8,
	SecondChance = 0.27,
	ThirdChance = 0.06,
	Counts = {
		Standard = { { Count = 1, Weight = 25 }, { Count = 2, Weight = 50 }, { Count = 3, Weight = 25 } },
		Elevated = { { Count = 1, Weight = 10 }, { Count = 2, Weight = 45 }, { Count = 3, Weight = 35 }, { Count = 4, Weight = 10 } },
		High = { { Count = 2, Weight = 25 }, { Count = 3, Weight = 45 }, { Count = 4, Weight = 30 } },
	},
	RoomPay = {
		Bedroom = 1.0, Corridor = 1.0, Reception = 1.0, UpperLevel = 1.0,
		Wardrobe = 1.0, UnderDesk = 1.0, BehindDoor = 1.0, FloorCorner = 1.0, CeilingCorner = 1.0,
		Bathroom = 1.3, Laundry = 1.4, Storage = 1.4, Dining = 1.5,
		Backrooms = 2.5, Poolrooms = 3.0, Radiation = 4.0, Rift = 5.0, Void = 6.0,
	},
	RoomNames = {
		Bathroom = "BATHROOM", Laundry = "LAUNDRY", Storage = "STORAGE", Dining = "DINING",
		Backrooms = "BACKROOMS", Poolrooms = "POOLROOMS", Radiation = "RADIATION", Rift = "RIFT", Void = "VOID",
	},
}
