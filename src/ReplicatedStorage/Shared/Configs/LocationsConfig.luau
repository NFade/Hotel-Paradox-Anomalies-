-- Keep IDs stable for Index records and existing Vault samples.
local function hotel(id, name, tier, length, width, bedrooms, carpet, wall, wings)
	return {
		Id = id, Name = name, Tier = tier, Weight = 1,
		Length = length, Width = width, Bedrooms = bedrooms,
		Carpet = carpet, Wall = wall, Wings = wings,
	}
end

return {
	hotel("Hotel_Corridor_A", "Grand Hall", "Common", 108, 26, 2, "922840", "513244", {"Laundry"}),
	hotel("Hotel_Corridor_B", "Service Wing", "Common", 118, 26, 3, "176977", "26475A", {"Storage"}),
	hotel("Hotel_Uncommon_SideRoom", "Suite 13", "Uncommon", 130, 28, 3, "523988", "47335A", {"Dining", "Storage"}),
	hotel("Hotel_Uncommon_Linen", "Linen Court", "Uncommon", 136, 28, 2, "48796B", "3D564B", {"Laundry", "Dining"}),
	hotel("Hotel_Expanded_Gold", "Yellow Annex", "Expanded", 144, 28, 3, "8E663A", "53463F", {"Backrooms", "Storage"}),
	hotel("Hotel_Expanded_Promenade", "Mezzanine", "Expanded", 150, 30, 4, "67547F", "504958", {"UpperLevel", "Dining"}),
	hotel("Hotel_Rare_Aquatic", "Blue Gallery", "Rare", 154, 30, 3, "176D91", "21435E", {"Poolrooms", "Laundry"}),
	hotel("Hotel_Rare_Containment", "Containment Wing", "Rare", 162, 30, 4, "455D32", "354641", {"Radiation", "Backrooms", "Storage"}),
	hotel("Hotel_Epic_Drowned", "Drowned Atrium", "Epic", 170, 32, 4, "275982", "2C3B60", {"Poolrooms", "UpperLevel", "Backrooms"}),
	hotel("Hotel_Epic_Threshold", "Broken Threshold", "Epic", 174, 32, 3, "703779", "4D2B49", {"Rift", "Radiation", "Dining"}),
	hotel("Hotel_Legendary_Tower", "Inverted Tower", "Legendary", 180, 32, 4, "8E6341", "503441", {"UpperLevel", "Rift", "Backrooms", "Storage"}),
	hotel("Hotel_Legendary_Reactor", "Midnight Reactor", "Legendary", 184, 32, 4, "445748", "263848", {"Radiation", "Poolrooms", "UpperLevel", "Laundry"}),
	hotel("Hotel_Mythic_Paradox", "Paradox Hotel", "Mythic", 190, 32, 4, "863457", "40293F", {"Rift", "UpperLevel", "Radiation", "Poolrooms"}),
	hotel("Hotel_Mythic_Mirror", "Mirror District", "Mythic", 188, 32, 4, "49468B", "302B59", {"Backrooms", "Rift", "Poolrooms", "UpperLevel"}),
}
