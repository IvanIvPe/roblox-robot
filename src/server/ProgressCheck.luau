--!strict
-- Plays through the rules of Points and the repair of a save, without players and without a store. From the command bar in
-- Edit; every line must say PASS: `print(require(game.ServerScriptService.MechServer:Clone().ProgressCheck)())`

local Save = require(script.Parent.Save)
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Levels = require(Shared.Mech.Levels)
local Paints = require(Shared.Mech.Paints)
local Points = require(Shared.Mech.Points)
local Robots = require(Shared.Mech.Robots)

return function(): string
	local lines = {}
	local failed = 0
	local function check(name: string, got: any, want: any)
		local good = got == want
		failed += if good then 0 else 1
		table.insert(lines, `{if good then "PASS" else "FAIL"}  {name}{if good then "" else `: {got}, not {want}`}`)
	end
	local function new(): Points.Save
		local save: any = table.clone(Save.TEMPLATE)
		save.HardWins, save.Paints, save.Wearing = {}, {}, {}
		return save
	end

	-- The lists fit together.
	for _, level in Levels.list do
		check(`{level.id} is worth something`, (Points.WIN[level.id] or 0) > 0, true)
	end
	for _, robot in Robots.list do
		local list = Paints.lists[robot.id]
		local ids, last, rising = {}, 0, true
		local count = 0
		for _, paint in list do
			count += if ids[paint.id] then 0 else 1
			ids[paint.id] = true
			if paint.price then
				rising = rising and paint.price > last
				last = paint.price
			end
		end
		check(`{robot.id}: every paint once`, count, #list)
		check(`{robot.id}: the first one is for everybody`, list[1].id, Paints.USUAL)
		check(`{robot.id}: prices rise`, rising, true)
		check(`{robot.id}: the golden one is last`, list[#list].wins, Paints.WINS)
	end

	-- Fights.
	local save = new()
	local gain = Points.give(save, "Frost", { level = "Easy", won = true, share = 1, day = 5 })
	check("the first win on Easy buys the first paint", gain.points >= (Paints.lists.Frost[2].price :: number), true)
	check("  and is a win", save.Wins, 1)
	check("  but no hard one", save.HardWins.Frost, nil)
	check(
		"the second win on that day",
		Points.give(save, "Frost", { level = "Easy", won = true, share = 1, day = 5 }).points,
		10
	)
	check("the next day", Points.give(save, "Frost", { level = "Easy", won = true, share = 1, day = 6 }).points, 60)
	local before = save.Points
	check(
		"standing around gives nothing",
		Points.give(save, "Frost", { level = "Hard", won = false, share = 0, day = 7 }).points,
		0
	)
	check(
		"a close defeat",
		Points.give(save, "Frost", { level = "Hard", won = false, share = 0.9, day = 7 }).points,
		13
	)
	check("  is no win of the day", save.Day, 6)
	check("  points", save.Points, before + 13)
	check(
		"hard counts",
		(Points.give(save, "Frost", { level = "Hard", won = true, share = 1, day = 6 }) and save.HardWins.Frost),
		1
	)

	save = new()
	check("a round against a player", Points.give(save, "Volt", { won = true, share = 1, day = 0 }).points, 25)
	check("  is not a win yet", save.Wins, 0)
	check(
		"the round that wins the match",
		Points.give(save, "Volt", { won = true, match = true, share = 1, day = 0 }).points,
		75
	)
	check("  is a win and a hard one", save.Wins + save.HardWins.Volt, 2)
	check("the other one has left", Points.give(save, "Volt", { match = true, share = 0, day = 0 }).points, 50)
	check(
		"always the same opponent",
		Points.give(save, "Volt", { won = true, match = true, share = 1, again = Points.OFTEN, day = 0 }).points,
		19
	)
	check("  counts for no golden paint", save.HardWins.Volt, 2)
	check(
		"  but the first win of the day is whole",
		Points.give(save, "Volt", { match = true, share = 0, again = 99, day = 1 }).points,
		63
	)
	check("what is earned is counted", save.Earned, save.Points)

	-- The other games.
	save = new()
	check(
		"two against two take longer",
		Points.give(save, "Frost", { game = "teams", level = "Normal", won = true, share = 1, day = 0 }).points,
		25
	)
	check("a wave", Points.give(save, "Frost", { wave = 2, boss = false, won = true, share = 1, day = 0 }).points, 10)
	check("  is no win", save.Wins, 1)
	check("a boss", Points.give(save, "Frost", { wave = 5, boss = true, won = true, share = 1, day = 0 }).points, 38)
	check("  is a win but no hard one", `{save.Wins} {save.HardWins.Frost}`, "2 nil")
	Points.give(save, "Frost", { wave = 1, share = 1, day = 0 })
	check("the best run stays", save.Waves, 5)
	check("late waves have a limit", Points.give(save, "Frost", { wave = 99, share = 1, day = 0 }).points, 40)
	check("a cup", Points.give(save, "Frost", { cup = 1, level = "Normal", share = 0, day = 3 }).points, 80)
	check("  is counted, but not as another win", `{save.Cups} {save.Wins} {save.Day}`, "1 2 0")
	check("the final lost", Points.give(save, "Frost", { cup = 2, level = "Hard", share = 0, day = 3 }).points, 49)
	check("  no cup for that", save.Cups, 1)

	-- Paints.
	save = new()
	local first = Paints.lists.Frost[2]
	local price = first.price :: number
	save.Points, save.Earned = price - 1, price - 1
	check("one point too few", Points.buy(save, "Frost", first.id), "1 point to go")
	check("  the goal says so", (Points.goal(save, "Frost") :: Points.Goal).missing, 1)
	check("  nothing was paid", save.Points, price - 1)
	save.Points = price
	check("enough", Points.buy(save, "Frost", first.id), nil)
	check("  paid", save.Points, 0)
	check("  the score stays", save.Earned, price - 1)
	check("  it has it", Points.owns(save, "Frost", first.id), true)
	check("  only for this robot", Points.owns(save, "Volt", Paints.lists.Volt[2].id), false)
	check("  not twice", Points.buy(save, "Frost", first.id), "You have this color already")
	check("  the next goal", (Points.goal(save, "Frost") :: Points.Goal).paint, Paints.lists.Frost[3])
	save.Points = 1e6
	check("gold can't be bought", Points.buy(save, "Frost", "Gold"), "Win 25 hard fights with this robot")
	check("unknown", Points.buy(save, "Frost", "Nothing"), "Unknown color")
	save.HardWins.Frost = Paints.WINS
	check("gold is won", Points.owns(save, "Frost", "Gold"), true)
	check("wears the usual one", Points.wearing(save, "Frost"), Paints.USUAL)
	save.Wearing.Frost = "Gold"
	check("wears gold", Points.wearing(save, "Frost"), "Gold")
	save.Wearing.Volt = "Gold"
	check("can't wear what it doesn't have", Points.wearing(save, "Volt"), Paints.USUAL)

	-- The repair.
	local broken: any = {
		Points = 0 / 0,
		Earned = -5,
		Wins = "many",
		HardWins = { Frost = 3.7, Volt = math.huge, [1] = 5 },
		Paints = { Frost = { Reef = true, Toxic = "yes", FromTheFuture = true }, Magma = 4, NewRobot = { Red = true } },
		Wearing = { Frost = "FromTheFuture", Volt = 12 },
		Day = {},
		Robot = 5,
		Waves = -2,
		Cups = "two",
	}
	Save.repair(broken)
	check("not a number", broken.Points, 0)
	check("negative", broken.Earned, 0)
	check("a word for a number", broken.Wins, 0)
	check("a fraction", broken.HardWins.Frost, 3)
	check("endless", broken.HardWins.Volt, 0)
	check("a list between the names", broken.HardWins[1], nil)
	check("what was bought stays", broken.Paints.Frost.Reef, true)
	check("nonsense goes", broken.Paints.Frost.Toxic, nil)
	check("unknown names stay", broken.Paints.Frost.FromTheFuture and broken.Paints.NewRobot.Red, true)
	check("  but are not worn", Points.wearing(broken, "Frost"), Paints.USUAL)
	check("a missing field", broken.Level, "")
	check("text", broken.Robot, "")
	check("a new player gets the training", broken.Taught, false)
	broken.Taught = "yes"
	Save.repair(broken)
	check("  nonsense is no yes", broken.Taught, false)
	check("the view of an old save is the one from behind", broken.Cockpit, false)
	check("  and the controls are on the screen", broken.Bare, false)
	broken.Points = 500
	Save.repair(broken)
	check("what one has was earned", broken.Earned, 500)
	check("who has earned something gets no training", broken.Taught, true)

	-- The leaderboard.
	local rows = Points.rank({
		{ id = 1, name = "Ana", score = 50 },
		{ id = 2, name = "Ivo", score = 90 },
		{ id = 3, name = "Eva", score = 10 },
	}, { [1] = 95, [2] = 20, [4] = 0, [5] = 10 }, 3)
	local text = ""
	for _, row in rows do
		text ..= `{row.id}:{row.score} `
	end
	check("the newest scores, best first, nobody with 0", text, "1:95 2:90 3:10 ")

	table.insert(lines, if failed == 0 then `PASS: all {#lines}` else `FAIL: {failed} of {#lines}`)
	return table.concat(lines, "\n")
end
