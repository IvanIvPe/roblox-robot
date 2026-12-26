--!strict
-- Plays through the rules of Hall, Match, Cup, Waves and the maps with names instead of players. From the command bar in Edit; every line must
-- say PASS: `print(require(game.ServerScriptService.MechServer:Clone().HallCheck)())`

local Cup = require(script.Parent.Cup)
local Hall = require(script.Parent.Hall)
local Match = require(script.Parent.Match)
local Ring = require(script.Parent.Ring)
local Waves = require(script.Parent.Waves)
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Maps = require(Shared.Arena.Maps)
local Plan = require(Shared.Arena.Plan)
local Fight = require(Shared.Mech.Fight)
local Robots = require(Shared.Mech.Robots)

return function(): string
	local lines = {}
	local failed = 0
	local function check(name: string, got: any, want: any)
		local good = got == want
		failed += if good then 0 else 1
		table.insert(lines, `{if good then "PASS" else "FAIL"}  {name}{if good then "" else `: {got}, not {want}`}`)
	end

	local away: { [string]: boolean }, new: { [string]: boolean } = {}, {}
	local notes: { [string]: string } = {}
	local fights: { Hall.Lobby } = {}
	local function fresh(): Hall.Hall
		table.clear(away)
		table.clear(new)
		table.clear(notes)
		table.clear(fights)
		local hall = Hall.new({
			name = function(who)
				return who
			end,
			shy = function(who)
				return if new[who] then `{who} is still learning.` else nil
			end,
			fit = function(who)
				return not away[who]
			end,
			note = function(who, text)
				notes[who] = text
			end,
			start = function(lobby)
				table.insert(fights, lobby)
			end,
		})
		for _, name in { "Ana", "Ivo", "Eva", "Leo" } do
			hall:join(name, "Frost")
		end
		return hall
	end
	local function doing(hall: Hall.Hall): string
		return `{hall:doing("Ana")} {hall:doing("Ivo")} {hall:doing("Eva")} {hall:doing("Leo")}`
	end

	-- The computer.
	local hall = fresh()
	check("everybody is free", doing(hall), "free free free free")
	check("against the computer", hall:computer("Ana", "Volt"), nil)
	check("  doing", hall:doing("Ana"), "computer")
	check("nobody can challenge that player", hall:challenge("Ivo", "Ana", "Magma", 0), "Ana is busy now.")
	check("nobody can come in", hall:enter("Ivo", "Ana", "Magma"), "This lobby is closed.")
	check("  still against the computer", doing(hall), "computer free free free")
	check("no second fight", hall:computer("Ana", "Volt"), "You are in a fight.")
	check("no challenge from inside", hall:challenge("Ana", "Ivo", "Volt", 0), "You are in a fight.")
	hall:finish("Ana")
	check("out again", hall:doing("Ana"), "free")

	-- A challenge.
	check("a challenge", hall:challenge("Ana", "Ivo", "Volt", 0), nil)
	check("  nothing begins yet", #fights, 0)
	check("somebody else can't take it", hall:accept("Eva", "Ana", "Frost", 1), "This challenge is over.")
	check("yes", hall:accept("Ivo", "Ana", "Magma", 14), nil)
	check("  they fight", doing(hall), "duel duel free free")
	check("  one fight", #fights, 1)
	check("  the robots", hall.people.Ana.robot .. hall.people.Ivo.robot, "VoltMagma")
	check("nobody can come into a duel", hall:enter("Eva", "Ana", "Frost"), "This lobby is full.")
	check("nor challenge one of them", hall:challenge("Eva", "Ivo", "Frost", 15), "Ivo is busy now.")
	hall:over(fights[1], { "Ana" })
	check("after it both are in the lobby", doing(hall), "lobby lobby free free")
	check("  the score", fights[1].won.Ana, 1)
	hall:ready("Ana", "Volt", true)
	check("one wants a rematch", #fights, 1)
	hall:ready("Ivo", "Colossus", true)
	check("both do", #fights, 2)
	hall:quit("Ivo")
	check("one leaves the fight", doing(hall), "duel free free free")
	check("  no note, the fight says it", notes.Ana, nil)
	hall:over(fights[2], { "Ana" })
	check("  the other one is back in the lobby", doing(hall), "lobby free free free")
	check("somebody else comes in there", hall:enter("Eva", "Ana", "Frost"), nil)
	check("  new score", next(fights[1].won), nil)

	hall = fresh()
	hall:challenge("Ana", "Ivo", "Volt", 0)
	hall:decline("Ivo", "Ana", 5)
	check("no", notes.Ana, "Ivo said no.")
	check("  asking again too soon", hall:challenge("Ana", "Ivo", "Volt", 6), "Ivo said no. Ask again in 19 s.")
	check("  later", hall:challenge("Ana", "Ivo", "Volt", 25), nil)
	hall:expire(39)
	check("still time", hall.people.Ana.asks, "Ivo")
	hall:expire(40)
	check("no answer", notes.Ana, "Ivo did not answer.")
	check("  too late", hall:accept("Ivo", "Ana", "Magma", 40), "This challenge is over.")
	hall:challenge("Ana", "Ivo", "Volt", 50)
	hall:cancel("Ana")
	check("taken back", hall:accept("Ivo", "Ana", "Magma", 51), "This challenge is over.")
	hall:challenge("Ana", "Ivo", "Volt", 60)
	check("both ask each other: they fight", hall:challenge("Ivo", "Ana", "Magma", 61), nil)
	check("  doing", doing(hall), "duel duel free free")

	hall = fresh()
	hall:challenge("Ana", "Ivo", "Volt", 0)
	hall:challenge("Eva", "Ivo", "Frost", 1)
	hall:accept("Ivo", "Eva", "Magma", 2)
	check("two ask the same one", doing(hall), "free duel duel free")
	check("  the other hears it", notes.Ana, "Ivo is busy now.")
	hall:challenge("Ana", "Leo", "Volt", 3)
	hall:computer("Leo", "Frost")
	check("who was asked fights the computer", notes.Ana, "Leo is busy now.")
	hall:challenge("Ana", "Ana", "Volt", 4)
	check("nobody fights alone", hall.people.Ana.asks, nil)
	check("a stranger", hall:challenge("Ana", "Zoe", "Volt", 4), "This player is not here any more.")

	hall = fresh()
	new.Ivo, away.Eva = true, true
	check("who still learns is left alone", hall:challenge("Ana", "Ivo", "Volt", 0), "Ivo is still learning.")
	hall:challenge("Eva", "Ana", "Volt", 0)
	check("who is dead asks nobody", hall.people.Eva.asks, nil)
	hall:challenge("Leo", "Ana", "Volt", 0)
	away.Leo = true
	check("died since then", hall:accept("Ana", "Leo", "Volt", 1), "Leo can't get in right now.")

	-- A lobby.
	hall = fresh()
	check("a lobby", hall:open("Ana", "Volt"), nil)
	check("  doing", hall:doing("Ana"), "lobby")
	check("not to be challenged", hall:challenge("Eva", "Ana", "Frost", 0), "Ana is busy now.")
	hall:ready("Ana", "Volt", true)
	check("alone nothing begins", #fights, 0)
	check("somebody comes in", hall:enter("Ivo", "Ana", "Magma"), nil)
	check("  the host hears it", notes.Ana, "Ivo is in your lobby.")
	check("  it is full", hall:enter("Eva", "Ivo", "Frost"), "This lobby is full.")
	hall:ready("Ivo", "Magma", true)
	check("both pressed FIGHT", #fights, 1)
	hall:over(fights[1])
	hall:ready("Ana", "Volt", true)
	hall:choose("Ana", "Colossus")
	hall:ready("Ivo", "Magma", true)
	check("another robot: press again", #fights, 1)
	hall:ready("Ana", "Colossus", true)
	check("  then it begins", #fights, 2)
	hall:over(fights[2])
	hall:ready("Ana", "Volt", true)
	hall:ready("Ana", "Volt", false)
	hall:ready("Ivo", "Magma", true)
	check("one has changed their mind", #fights, 2)
	hall:ready("Ivo", "Magma", true)
	away.Ivo = true
	check("dead in the lobby", hall:ready("Ana", "Volt", true), "Ivo can't get in right now.")
	check("  nothing begins", #fights, 2)
	away.Ivo = nil
	check("with two one leaves it first", hall:computer("Ana", "Volt"), "Leave the lobby first.")
	hall:quit("Ana")
	check("the host leaves, the other one stays", doing(hall), "free lobby free free")
	check("  and hears it", notes.Ivo, "Ana has left the lobby.")
	check("alone one can start something else", hall:computer("Ivo", "Magma"), nil)
	check("  the lobby is gone", hall:enter("Eva", "Ivo", "Frost"), "This lobby is closed.")
	hall:open("Eva", "Frost")
	hall:enter("Ana", "Eva", "Volt")
	hall:remove("Eva")
	check("the host leaves the game", hall:doing("Ana"), "lobby")
	hall:remove("Eva")
	hall:open("Leo", "Frost")
	hall:quit("Ana")
	check("from the own lobby into another one", hall:enter("Ana", "Leo", "Volt"), nil)

	-- Other games in a lobby.
	hall = fresh()
	hall:open("Ana", "Volt", "teams", "Hard", "Ice")
	check("a lobby for a game", fights[1] == nil and (hall.people.Ana.lobby :: Hall.Lobby).mode, "teams")
	hall:enter("Ivo", "Ana", "Magma")
	check("three can be in it", hall:enter("Eva", "Ana", "Frost"), nil)
	check("  the second one hears it too", notes.Ivo, "Eva is in your lobby.")
	check("only the first one chooses the game", hall:change("Ivo", "cup", "Easy", "Lava"), "Ana chooses the game.")
	check("too many for a duel", hall:change("Ana", "duel", "Easy", "Lava"), "Only 2 players can play this.")
	hall:ready("Ivo", "Magma", true)
	check("another game", hall:change("Ana", "cup", "Easy", "Lava"), nil)
	check("  then all press again", hall.people.Ivo.ready, false)
	hall:enter("Leo", "Ivo", "Frost")
	for _, name in { "Ana", "Ivo", "Eva" } do
		hall:ready(name, "Volt", true)
	end
	check("one has not pressed", #fights, 0)
	hall:ready("Leo", "Volt", true)
	check("all have", #fights, 1)
	check("  the level", fights[1].level, "Easy")
	check("  the map", fights[1].map, "Lava")
	hall:join("Mia", "Frost")
	check("nobody comes into a cup", hall:enter("Mia", "Ana", "Frost"), "They are playing now. Try again later.")
	hall:quit("Leo")
	hall:over(fights[1], { "Ivo", "Leo" })
	check("the winner", fights[1].won.Ivo, 1)
	check("  who has left does not count", fights[1].won.Leo, nil)
	hall:quit("Eva")
	check("back to a duel", hall:change("Ana", "duel", "Normal", "Lava"), nil)
	check("  not from outside", hall:change("Eva", "duel", "Normal", "Lava"), "This lobby is closed.")
	hall:ready("Ivo", "Magma", true)
	hall:over(fights[1], { "Ivo" })
	check("another map", hall:change("Ana", "duel", "Normal", "Ice"), nil)
	check("  then all press again", hall.people.Ivo.ready, false)
	check("  and what was won stays", (hall.people.Ana.lobby :: Hall.Lobby).won.Ivo, 1)

	-- The cup. `luck`: which of two computers wins.
	local function entrants(...: string): { Cup.Entrant }
		local list = {}
		for i = 1, Cup.SIZE do
			list[i] = { who = (select(i, ...)), robot = "Volt", paint = "Usual", out = false }
		end
		return list
	end
	local function first(): number
		return 1
	end
	local cup =
		Cup.new(entrants("Ana", nil :: any, nil :: any, nil :: any, nil :: any, nil :: any, nil :: any, nil :: any))
	local due = cup:due(first)
	check("alone: one fight", #due, 1)
	check("  the computers are not ahead", cup.stages[1][2].winner, nil)
	due[1].running = true
	check("  not twice", #cup:due(first), 0)
	cup:win(due[1], due[1].sides[1])
	due = cup:due(first)
	check("the semi-final", #due == 1 and due[1].stage, 2)
	check("  the others have their winners", cup.stages[2][2].sides[2] ~= nil, true)
	cup:win(due[1], due[1].sides[1])
	due = cup:due(first)
	check("the final", #due == 1 and due[1].stage, 3)
	check("  no champion yet", cup:champion(), nil)
	cup:win(due[1], due[1].sides[1])
	check("the champion", (cup:champion() :: Cup.Entrant).who, "Ana")
	check("  nothing more to fight", #cup:due(first), 0)

	cup = Cup.new(entrants("Ana", nil :: any, nil :: any, nil :: any, nil :: any, nil :: any, nil :: any, nil :: any))
	due = cup:due(first)
	cup:win(due[1], due[1].sides[2])
	check("lost", cup:has("Ana"), false)
	check("  no more fights", #cup:due(first), 0)
	check("  the computers finish it", (cup:champion() :: Cup.Entrant).who == nil and cup:second() ~= nil, true)

	cup = Cup.new(entrants("Ana", "Ivo", nil :: any, nil :: any, nil :: any, nil :: any, nil :: any, nil :: any))
	due = cup:due(first)
	check("two players: two fights", #due, 2)
	due[1].running, due[2].running = true, true
	cup:win(due[1], due[1].sides[1])
	check("the first one goes on without waiting", #cup:due(first), 1)
	cup:win(due[2], due[2].sides[1])
	for _, pair in cup:due(first) do
		cup:win(pair, pair.sides[1])
	end
	due = cup:due(first)
	check("they meet in the final", #due == 1 and due[1].sides[1].who .. due[1].sides[2].who, "AnaIvo")
	cup:leave("Ana")
	cup:due(first)
	check("  one leaves, the other one has won", (cup:champion() :: Cup.Entrant).who, "Ivo")
	cup = Cup.new(entrants("a", "b", "c", "d", "e", "f", "g", "h"))
	check("eight players: four fights", #cup:due(first), 4)
	cup:leave("a")
	cup:leave("e")
	check("  both have left: nobody fights", #cup:due(first), 3)

	-- The maps: the same after half a turn, and room for every mech where it starts, between two covers and at the edge.
	local thick = 0
	for _, robot in Robots.list do
		thick = math.max(thick, Fight.thick(robot))
	end
	for _, map in Maps.list do
		local odd, start, gap, edge = 0, math.huge, math.huge, math.huge
		for i, spot in map.covers do
			local twin = false
			for k, other in map.covers do
				twin = twin or (spot + other).Magnitude < 0.01
				if k ~= i then
					gap = math.min(gap, (spot - other).Magnitude - 2 * map.radius)
				end
			end
			odd += if twin then 0 else 1
			for _, side in { -1, 1 } do
				for _, count in { 1, 2 } do
					for index = 1, count do
						local home = Plan.home(side, index, count).Position
						start = math.min(start, (home - spot).Magnitude - map.radius - thick)
					end
				end
			end
			edge = math.min(edge, Plan.RADIUS - spot.Magnitude - map.radius - thick)
		end
		check(`{map.id}: the same for both sides`, odd, 0)
		check("  nobody starts in a cover", start > 5, true)
		check("  a mech fits between two covers", gap > 2 * thick, true)
		check("  and between a cover and the edge", edge > 0, true)
	end

	-- The waves.
	local center = Vector3.new(10, 5, -20)
	local most, golden, near, clear = 0, 0, math.huge, math.huge
	for wave = 1, 40 do
		local foes = Waves.foes(wave, 1 + wave % 2)
		most = math.max(most, #foes)
		golden += if foes[1].gold == Waves.boss(wave) then 1 else 0
		local taken = { center + Vector3.new(-60, 0, 0) }
		local field = Ring.new(CFrame.new(center), Maps.list[wave % #Maps.list + 1]).field
		for _, spot in Waves.places(field, taken, #foes) do
			for _, cover in field.covers do
				clear = math.min(clear, (spot - cover.position).Magnitude - cover.radius - thick)
			end
			for _, other in taken do
				near = math.min(near, (spot - other).Magnitude)
			end
			table.insert(taken, spot)
		end
	end
	check("never more than three", most, 3)
	check("every fifth one is a golden boss", golden, 40)
	check("nobody stands in somebody else", near > 40, true)
	check("  or in a cover", clear > 0, true)
	check("two players get one more", #Waves.foes(1, 2), 2)
	check("later they take more", Waves.foes(11, 1)[1].most > Waves.foes(1, 1)[1].most, true)

	-- The rounds.
	local match = Match.new({ "Ana" }, { "Ivo" }, Match.WINS)
	check("two players", match:mode(), "versus")
	check("  sides", match:sideOf("Ivo"), 1)
	check("one round is not the match", match:won(1), false)
	check("one each", match:won(-1), false)
	check("two rounds are not", match:won(1), false)
	check("two each", match:won(-1), false)
	check("  the last round", match:last(), true)
	check("three rounds are", match:won(1), true)
	check("  rounds", match:played(), 5)
	match = Match.new({ "Ana" }, {})
	check("alone", match:mode(), "solo")
	check("  no round decides", match:won(-1) or match:won(-1) or match:won(-1) or match:won(-1), false)
	check("two computers", Match.new({}, {}):mode(), "duel")
	match = Match.new({ "Ana", "Ivo" }, {}, Match.WINS)
	check("two friends against computers", match:mode(), "versus")
	match:leave("Ana")
	check("  one leaves", `{match:mode()} {match:sideOf("Ana")} {match:sideOf("Ivo")}`, "solo nil -1")

	table.insert(lines, if failed == 0 then `PASS: all {#lines}` else `FAIL: {failed} of {#lines}`)
	return table.concat(lines, "\n")
end
