--!strict
-- Plays through the rules of Hall and Match with names instead of players. From the command bar in Edit; every line must
-- say PASS: `print(require(game.ServerScriptService.MechServer:Clone().HallCheck)())`

local Hall = require(script.Parent.Hall)
local Match = require(script.Parent.Match)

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
	hall:over(fights[1], "Ana")
	check("after it both are in the lobby", doing(hall), "lobby lobby free free")
	check("  the score", fights[1].won.Ana, 1)
	hall:ready("Ana", "Volt", true)
	check("one wants a rematch", #fights, 1)
	hall:ready("Ivo", "Colossus", true)
	check("both do", #fights, 2)
	hall:quit("Ivo")
	check("one leaves the fight", doing(hall), "duel free free free")
	check("  no note, the fight says it", notes.Ana, nil)
	hall:over(fights[2], "Ana")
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

	-- The rounds.
	local match = Match.new({ who = "Ana", robot = "Volt" }, { who = "Ivo", robot = "Magma" })
	check("two players", match:mode(), "versus")
	check("  sides", match:sideOf("Ivo"), 1)
	check("one round is not the match", match:won(1), false)
	check("one each", match:won(-1), false)
	check("two rounds are not", match:won(1), false)
	check("two each", match:won(-1), false)
	check("  the last round", match:last(), true)
	check("three rounds are", match:won(1), true)
	match = Match.new({ who = "Ana", robot = "Volt" }, { robot = "Magma" })
	check("alone", match:mode(), "solo")
	check("  no round decides", match:won(-1) or match:won(-1) or match:won(-1) or match:won(-1), false)
	check("two computers", Match.new({ robot = "Volt" }, { robot = "Magma" }):mode(), "duel")

	table.insert(lines, if failed == 0 then `PASS: all {#lines}` else `FAIL: {failed} of {#lines}`)
	return table.concat(lines, "\n")
end
