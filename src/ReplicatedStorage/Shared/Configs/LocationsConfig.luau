-- Keep IDs stable for Index records and existing Vault samples.
local function hotel(id, name, tier, length, bedrooms, upperBedrooms, carpet, wall, wings)
	return {
		Id = id, Name = name, Tier = tier, Weight = 1,
		Length = length, Width = 11, Bedrooms = bedrooms, UpperBedrooms = upperBedrooms,
		Carpet = carpet, Wall = wall, Wings = wings,
	}
end

return {
	hotel("Hotel_Corridor_A", "Grand Hall", "Common", 78, 2, 2, "922840", "513244", {"Laundry"}),
	hotel("Hotel_Corridor_B", "Service Wing", "Common", 78, 3, 2, "176977", "26475A", {"Storage"}),
	hotel("Hotel_Uncommon_SideRoom", "Suite 13", "Uncommon", 103, 3, 3, "523988", "47335A", {"Dining", "Storage", "Backrooms"}),
	hotel("Hotel_Uncommon_Linen", "Linen Court", "Uncommon", 103, 2, 3, "48796B", "3D564B", {"Laundry", "Dining", "Poolrooms"}),
	hotel("Hotel_Expanded_Gold", "Yellow Annex", "Expanded", 103, 3, 3, "8E663A", "53463F", {"Backrooms", "Storage", "Poolrooms"}),
	hotel("Hotel_Expanded_Promenade", "Mezzanine", "Expanded", 103, 4, 3, "67547F", "504958", {"Dining", "Backrooms", "Poolrooms"}),
	hotel("Hotel_Rare_Aquatic", "Blue Gallery", "Rare", 128, 3, 4, "176D91", "21435E", {"Poolrooms", "Laundry", "Radiation"}),
	hotel("Hotel_Rare_Containment", "Containment Wing", "Rare", 128, 4, 4, "455D32", "354641", {"Radiation", "Backrooms", "Storage"}),
	hotel("Hotel_Epic_Drowned", "Drowned Atrium", "Epic", 128, 4, 4, "275982", "2C3B60", {"Poolrooms", "Backrooms", "Rift"}),
	hotel("Hotel_Epic_Threshold", "Broken Threshold", "Epic", 128, 3, 4, "703779", "4D2B49", {"Rift", "Radiation", "Dining", "Backrooms"}),
	hotel("Hotel_Legendary_Tower", "Inverted Tower", "Legendary", 128, 4, 5, "8E6341", "503441", {"Rift", "Backrooms", "Storage", "Radiation"}),
	hotel("Hotel_Legendary_Reactor", "Midnight Reactor", "Legendary", 128, 4, 5, "445748", "263848", {"Radiation", "Poolrooms", "Laundry", "Backrooms"}),
	hotel("Hotel_Mythic_Paradox", "Paradox Hotel", "Mythic", 153, 5, 6, "863457", "40293F", {"Rift", "Radiation", "Poolrooms", "Backrooms", "Void"}),
	hotel("Hotel_Mythic_Mirror", "Mirror District", "Mythic", 153, 5, 6, "49468B", "302B59", {"Backrooms", "Rift", "Poolrooms", "Radiation", "Void"}),
}
