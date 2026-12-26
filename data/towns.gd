class_name Towns
## The cities a match can be played in, as numbers: where the lanes, the water, the walls and every meeting place are. One unit is a metre.
## Only the west half is written down; the east half mirrors it, so that both sides have the same way to everything.
##
## camp_room, pit_room  the radius of the open ground round an animal and round a boss
## lanes    the west half of the top, middle and bottom lane, from the Great Oven to the middle of the map
## trails   alleys: from, to, half their width (flip: also upside down)
## rivers   [points, half the width of the open ground, half the width of the water]
## bridges  [middle, which way the water runs]; nobody wades on them or on their steps
## yards    open squares: middle and radius
## taxis    the ways of the two boats, and where one gets in at both ends
## gates    where the two last ovens stand, right in front of the Great Oven

const ORDER := ["naples", "iquitos", "kinshasa"]
const DB := {
	"naples": {
		"name": "Naples", "lane_names": ["the Hundred Steps", "Spaccanapoli", "the Seafront"],
		"core": Vector2(16, 50), "fountain": Vector2(6, 50), "base": [Vector2(14, 50), 17.0], "gates": [Vector2(21, 45), Vector2(21, 55)],
		"siren_pit": Vector2(80, 70), "mountain_pit": Vector2(80, 30),
		"lanes": [
			[Vector2(16, 50), Vector2(20, 33), Vector2(27, 21), Vector2(40, 14), Vector2(60, 12)],
			[Vector2(16, 50), Vector2(45, 50)],
			[Vector2(16, 50), Vector2(20, 67), Vector2(27, 79), Vector2(40, 86), Vector2(60, 88)]],
		"towers": [[0.40, 0.27, 0.135], [0.385, 0.25, 0.135], [0.40, 0.27, 0.135]], "tower_side": [1, 1, -1],
		"trails": [
			[Vector2(24, 38), Vector2(35, 38), 2.6], [Vector2(35, 38), Vector2(44, 27), 2.4],
			[Vector2(44, 27), Vector2(45, 14), 2.2], [Vector2(35, 38), Vector2(51, 38), 2.2],
			[Vector2(51, 38), Vector2(50, 50), 2.4], [Vector2(51, 38), Vector2(59, 35), 2.4],
			[Vector2(44, 27), Vector2(59, 35), 2.0], [Vector2(59, 35), Vector2(76, 31), 2.6],
			[Vector2(59, 35), Vector2(63, 13), 2.2], [Vector2(59, 35), Vector2(68, 50), 2.2]],
		"flip": true,
		"rivers": [[[Vector2(80, 12), Vector2(80, 88)], 4.2, 3.6]],
		"bridges": [[Vector2(80, 12), Vector2(0, 1)], [Vector2(80, 50), Vector2(0, 1)], [Vector2(80, 88), Vector2(0, 1)]],
		"yards": [], "pools": [[Vector2(80, 70), 6.0], [Vector2(80, 30), 6.0]], "isle": [Vector2(80, 30), 5.4, 7.6],
		"camp_room": 4.2, "pit_room": [8.0, 8.0],
		"camps": [Vector2(44, 27), Vector2(59, 35), Vector2(35, 38), Vector2(44, 73), Vector2(59, 65), Vector2(35, 62)],
		"cafes": [Vector2(80, 41), Vector2(80, 59), Vector2(51, 38), Vector2(51, 62), Vector2(109, 38), Vector2(109, 62)],
		# the way scooters take through the west half, north to south and off the end of the quay
		"shortcut": [Vector2(63, 7), Vector2(63, 13), Vector2(60.5, 30), Vector2(58, 35.5), Vector2(53.8, 38.2), Vector2(51, 43), Vector2(50, 50), Vector2(51, 57), Vector2(53.8, 61.8), Vector2(58, 64.5), Vector2(60.5, 70), Vector2(63, 87), Vector2(63, 100)],
		"reeds": [Vector2(56, 9.5), Vector2(70, 8.5), Vector2(56, 91.5), Vector2(70, 92.5), Vector2(48, 43), Vector2(48, 57), Vector2(66, 46), Vector2(66, 54), Vector2(71, 27), Vector2(71, 73)],
		"reeds_mid": [Vector2(80, 20), Vector2(80, 80)],
		# from the steps of the middle bridge round the coffee bar and past the boss pit, always on open water; one passes to the left and one to the right
		"taxis": [
			[Vector2(80, 44.1), Vector2(78.6, 42.8), Vector2(77.8, 41.0), Vector2(77.8, 38.6), Vector2(76.4, 35.7), Vector2(73.9, 32.4), Vector2(73.5, 30.0), Vector2(73.9, 27.6), Vector2(75.8, 24.6), Vector2(78.6, 21.4), Vector2(80, 17.8)],
			[Vector2(80, 55.9), Vector2(81.4, 57.2), Vector2(82.2, 59.0), Vector2(82.2, 61.6), Vector2(82.1, 65.0), Vector2(83.2, 70.0), Vector2(82.6, 75.0), Vector2(81.0, 79.0), Vector2(80, 82.2)]],
		"stops": [[Vector2(0, 1), Vector2(0, -1)], [Vector2(0, -1), Vector2(0, 1)]], "stop_names": [["middle", "top lane"], ["middle", "bottom lane"]],
		"lotto": [Vector2(80, 12), Vector2(80, 50), Vector2(80, 88)],
		# balconies a basket comes down from: the middle of the foot of a house front in the west, and one like it in the east
		"baskets": [[Vector2(72.5, 81.89), Vector2(88, 81.9)], [Vector2(55.5, 29.9), Vector2(104.5, 29.88)], [Vector2(49, 80.82), Vector2(110.5, 80.91)], [Vector2(68, 27.93), Vector2(90.5, 28.93)]],
		"coats": [Vector2(72, 33.5), Vector2(72, 67.5), Vector2(45, 36), Vector2(45, 61.5)],
		"orders": [Vector2(80, 23.5), Vector2(80, 76.5)]},      # a rowing boat on the channel, as far from one kitchen as from the other
	# The river splits round an island in the middle of the map and meets again in a lagoon south of it: whoever fights in the middle has
	# water behind them. Four boats, one on each side of the island to either end.
	"iquitos": {
		"name": "Iquitos", "lane_names": ["the Malecon", "the Island", "the Long Pier"],
		"core": Vector2(16, 45), "fountain": Vector2(6, 45), "base": [Vector2(14, 45), 17.0], "gates": [Vector2(21, 40), Vector2(21, 50)],
		"siren_pit": Vector2(80, 70), "mountain_pit": Vector2(80, 36),
		"lanes": [
			[Vector2(16, 45), Vector2(20, 30), Vector2(28, 20), Vector2(42, 15), Vector2(60, 14)],
			[Vector2(16, 45), Vector2(34, 45), Vector2(48, 50), Vector2(60, 50)],
			[Vector2(16, 45), Vector2(19, 60), Vector2(25, 72), Vector2(36, 82), Vector2(50, 82), Vector2(64, 85)]],
		"towers": [[0.40, 0.27, 0.135], [0.385, 0.25, 0.135], [0.40, 0.27, 0.14]], "tower_side": [1, 1, -1],
		"trails": [
			[Vector2(24, 34), Vector2(35, 32), 2.6], [Vector2(35, 32), Vector2(47, 26), 2.4], [Vector2(47, 26), Vector2(50, 15), 2.2],
			[Vector2(35, 32), Vector2(44, 36.5), 2.2], [Vector2(44, 36.5), Vector2(52, 37), 2.2], [Vector2(47, 26), Vector2(52, 37), 2.0],
			[Vector2(52, 37), Vector2(51, 49), 2.4], [Vector2(52, 37), Vector2(63, 35), 2.6], [Vector2(47, 26), Vector2(70, 25), 2.2],
			[Vector2(24, 56), Vector2(33, 61), 2.6], [Vector2(33, 61), Vector2(46, 71), 2.4], [Vector2(33, 61), Vector2(42, 60.5), 2.2], [Vector2(42, 60.5), Vector2(52, 61), 2.2],
			[Vector2(46, 71), Vector2(52, 61), 2.2], [Vector2(46, 71), Vector2(44, 81), 2.2], [Vector2(52, 61), Vector2(51, 51), 2.4], [Vector2(52, 61), Vector2(63, 61), 2.6],
			[Vector2(46, 71), Vector2(60, 73), 2.2], [Vector2(60, 73), Vector2(72, 70), 2.4], [Vector2(60, 73), Vector2(64, 84), 2.0],
			[Vector2(80, 36), Vector2(80, 50), 2.6]],
		"flip": false,
		"rivers": [
			[[Vector2(80, 14), Vector2(80, 23)], 4.2, 3.6], [[Vector2(80, 70), Vector2(80, 85)], 4.2, 3.6],
			[[Vector2(80, 23), Vector2(70, 26.5), Vector2(63, 34), Vector2(60, 44), Vector2(60, 55), Vector2(64, 63), Vector2(72, 68), Vector2(80, 70)], 4.0, 3.4],
			[[Vector2(80, 23), Vector2(90, 26.5), Vector2(97, 34), Vector2(100, 44), Vector2(100, 55), Vector2(96, 63), Vector2(88, 68), Vector2(80, 70)], 4.0, 3.4]],
		"bridges": [[Vector2(80, 14), Vector2(0, 1)], [Vector2(60, 50), Vector2(0, 1)], [Vector2(100, 50), Vector2(0, 1)], [Vector2(80, 85), Vector2(0, 1)]],
		"yards": [[Vector2(44, 36.5), 3.4], [Vector2(42, 60.5), 3.4], [Vector2(80, 58.5), 3.6]], "pools": [[Vector2(80, 70), 6.0]], "isle": [],
		"camp_room": 4.2, "pit_room": [8.0, 7.0],
		"camps": [Vector2(35, 32), Vector2(47, 26), Vector2(52, 37), Vector2(33, 61), Vector2(46, 71), Vector2(52, 61)],
		"cafes": [Vector2(80, 25), Vector2(80, 58.5), Vector2(44, 36.5), Vector2(42, 60.5), Vector2(116, 36.5), Vector2(118, 60.5)],
		"shortcut": [Vector2(50, 6), Vector2(50, 15), Vector2(48.5, 26), Vector2(50, 33), Vector2(51, 42), Vector2(51, 50), Vector2(51, 58), Vector2(48.5, 66), Vector2(45.5, 74), Vector2(44, 82), Vector2(44, 100)],
		"reeds": [Vector2(58, 11.5), Vector2(70, 11), Vector2(58, 86.5), Vector2(71, 88), Vector2(51.5, 44), Vector2(51.5, 55.5), Vector2(70, 47), Vector2(70, 53.5), Vector2(58, 25.5), Vector2(60, 72.5)],
		"reeds_mid": [Vector2(80, 43), Vector2(80, 79)],
		"taxis": [
			[Vector2(60, 44.4), Vector2(60.6, 41), Vector2(62.4, 36), Vector2(65.2, 31), Vector2(69.5, 26.8), Vector2(74.5, 24.2), Vector2(77.4, 21.6), Vector2(78.2, 20.1)],
			[Vector2(100, 44.4), Vector2(99.4, 41), Vector2(97.6, 36), Vector2(94.8, 31), Vector2(90.5, 26.8), Vector2(85.5, 24.2), Vector2(82.6, 21.6), Vector2(81.8, 20.1)],
			[Vector2(60, 55.6), Vector2(61, 58.5), Vector2(64, 63), Vector2(69, 66.6), Vector2(73.6, 68.6), Vector2(75.6, 72), Vector2(77.2, 76), Vector2(78.2, 78.6)],
			[Vector2(100, 55.6), Vector2(99, 58.5), Vector2(96, 63), Vector2(91, 66.6), Vector2(86.4, 68.6), Vector2(84.4, 72), Vector2(82.8, 76), Vector2(81.8, 78.6)]],
		"stops": [[Vector2(0, 1), Vector2(0, -1.7)], [Vector2(0, 1), Vector2(0, -1.7)], [Vector2(0, -1), Vector2(0, 2)], [Vector2(0, -1), Vector2(0, 2)]],
		"stop_names": [["island", "top lane"], ["island", "top lane"], ["island", "bottom lane"], ["island", "bottom lane"]],
		"lotto": [Vector2(80, 14), Vector2(80, 50), Vector2(80, 85)],
		"baskets": [[Vector2(33, 55.7), Vector2(127, 55.7)], [Vector2(68, 78.8), Vector2(92, 78.7)], [Vector2(56.5, 68.7), Vector2(102.5, 68.7)], [Vector2(56, 6.7), Vector2(104, 7.7)], [Vector2(33, 11.66), Vector2(127, 11.7)]],
		"coats": [Vector2(57, 35.5), Vector2(58, 61), Vector2(40, 29.5), Vector2(39, 65.5)],
		"orders": [Vector2(80, 23), Vector2(80, 76.8)]},
	# The river runs along the lanes, not across them: the top lane crosses it near home and goes on along the far bank. Boats carry people
	# downstream from the first bridge to the rapids.
	"kinshasa": {
		"name": "Kinshasa", "lane_names": ["the Far Bank", "the Boulevard", "the Old Railway"],
		"core": Vector2(16, 57), "fountain": Vector2(6, 57), "base": [Vector2(14, 57), 17.0], "gates": [Vector2(21, 52), Vector2(21, 62)],
		"siren_pit": Vector2(80, 32), "mountain_pit": Vector2(80, 72),
		"lanes": [
			[Vector2(16, 57), Vector2(20, 41), Vector2(23, 28), Vector2(29, 17), Vector2(42, 11), Vector2(60, 10.5)],
			[Vector2(16, 57), Vector2(44, 55)],
			[Vector2(16, 57), Vector2(21, 73), Vector2(31, 83), Vector2(47, 88), Vector2(64, 87)]],
		"towers": [[0.40, 0.27, 0.12], [0.385, 0.25, 0.135], [0.40, 0.27, 0.135]], "tower_side": [1, 1, -1],
		"trails": [
			[Vector2(25, 48), Vector2(35, 43.5), 2.6], [Vector2(35, 43.5), Vector2(46, 43.5), 2.2], [Vector2(46, 43.5), Vector2(57, 43), 2.2],
			[Vector2(35, 43.5), Vector2(38, 33), 2.2], [Vector2(35, 43.5), Vector2(42, 54), 2.2], [Vector2(57, 43), Vector2(58, 33), 2.4], [Vector2(57, 43), Vector2(56, 54), 2.4],
			[Vector2(53, 21.5), Vector2(52, 11), 2.2], [Vector2(53, 21.5), Vector2(54, 32), 2.4], [Vector2(69, 11), Vector2(69, 31), 2.4], [Vector2(36, 15), Vector2(38, 31), 2.0],
			[Vector2(25, 66), Vector2(37, 69.5), 2.6], [Vector2(37, 69.5), Vector2(48, 77), 2.4], [Vector2(37, 69.5), Vector2(40, 56), 2.2], [Vector2(37, 69.5), Vector2(47.5, 67.5), 2.2],
			[Vector2(47.5, 67.5), Vector2(59, 67), 2.2], [Vector2(48, 77), Vector2(50, 87), 2.2], [Vector2(48, 77), Vector2(59, 67), 2.0], [Vector2(59, 67), Vector2(57, 55), 2.4],
			[Vector2(59, 67), Vector2(76, 72), 2.6], [Vector2(37, 69.5), Vector2(33.5, 84), 2.0], [Vector2(66, 86), Vector2(74, 73), 2.2]],
		"flip": false,
		"rivers": [[[Vector2(23, 28), Vector2(42, 32), Vector2(62, 33), Vector2(80, 32), Vector2(98, 33), Vector2(118, 32), Vector2(137, 28)], 4.6, 4.0]],
		"bridges": [[Vector2(23, 28), Vector2(1, 0)], [Vector2(137, 28), Vector2(1, 0)]],
		"yards": [[Vector2(46, 43.5), 3.4], [Vector2(47.5, 67.5), 3.4], [Vector2(80, 45), 3.6], [Vector2(80, 62.5), 3.4]], "pools": [[Vector2(80, 32), 8.0]], "isle": [],
		"camp_room": 4.2, "pit_room": [9.0, 7.5],
		"camps": [Vector2(35, 43.5), Vector2(57, 43), Vector2(53, 21.5), Vector2(37, 69.5), Vector2(48, 77), Vector2(59, 67)],
		"cafes": [Vector2(80, 45), Vector2(80, 62.5), Vector2(46, 43.5), Vector2(47.5, 67.5), Vector2(114, 43.5), Vector2(112.5, 67.5)],
		# in at the south end, up through one alley, along the Boulevard's back yards and down another
		"shortcut": [Vector2(33, 100), Vector2(33, 84), Vector2(37, 71), Vector2(40, 57), Vector2(38, 46), Vector2(46, 42), Vector2(55, 44), Vector2(57, 55), Vector2(58, 66), Vector2(50, 75), Vector2(50, 87), Vector2(50, 100)],
		"reeds": [Vector2(58, 8), Vector2(70, 12.5), Vector2(58, 90), Vector2(71, 84.5), Vector2(47, 50.5), Vector2(46, 60), Vector2(68, 51), Vector2(68, 59), Vector2(69, 22), Vector2(70, 78)],
		"reeds_mid": [Vector2(80, 15), Vector2(80, 51)],
		"taxis": [
			[Vector2(28.8, 29.4), Vector2(34, 30.6), Vector2(42, 32), Vector2(52, 32.6), Vector2(60, 32.8), Vector2(66.5, 31.4), Vector2(69, 29.4)],
			[Vector2(131.2, 29.4), Vector2(126, 30.6), Vector2(118, 32), Vector2(108, 32.6), Vector2(100, 32.8), Vector2(93.5, 31.4), Vector2(91, 29.4)]],
		"stops": [[Vector2(-1, 0), Vector2(0, -1.4)], [Vector2(1, 0), Vector2(0, -1.4)]], "stop_names": [["bridge", "far bank"], ["bridge", "far bank"]],
		"lotto": [Vector2(80, 10.5), Vector2(80, 55), Vector2(80, 87)],
		"baskets": [[Vector2(73.5, 48.7), Vector2(87, 48.7)], [Vector2(64, 3.75), Vector2(97, 3.73)], [Vector2(51, 63.7), Vector2(107, 63.7)], [Vector2(54.5, 80.7), Vector2(105.5, 80.8)], [Vector2(58.5, 26.7), Vector2(98.5, 26.7)]],
		"coats": [Vector2(41, 43.5), Vector2(53, 67.5), Vector2(37, 23), Vector2(56, 70)],
		"orders": [Vector2(80, 28), Vector2(80, 38.5)]},
}
