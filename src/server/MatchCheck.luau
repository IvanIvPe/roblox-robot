--!strict
-- Plays through the rules of Match with names instead of players. From the command bar in Edit; every line must say PASS:
-- `print(require(game.ServerScriptService.MechServer:Clone().MatchCheck)())`

local Match = require(script.Parent.Match)

return function(): string
	local lines = {}
	local failed = 0
	local function check(name: string, got: any, want: any)
		local good = got == want
		failed += if good then 0 else 1
		table.insert(lines, `{if good then "PASS" else "FAIL"}  {name}{if good then "" else `: {got}, not {want}`}`)
	end

	local away: { [string]: boolean } = {}
	local function new(): Match.Match
		table.clear(away)
		return Match.new("Frost", "Magma", function(who)
			return not away[who]
		end)
	end
	-- "Ana Volt 1 : 0 Computer Magma, line Eva Ivo"
	local function show(match: Match.Match): string
		local a, b = match.corners[-1], match.corners[1]
		local text = `{a.who or "-"} {a.robot} {a.wins}:{b.wins} {b.who or "-"} {b.robot}`
		for _, waiting in match.line do
			text ..= ` / {waiting.who} {waiting.robot}`
		end
		return text
	end

	local match = new()
	check("nobody", match:mode(), "off")
	check("alone against the computer", match:ask("Ana", "Volt", "Colossus"), "fight")
	check("  corners", show(match), "Ana Volt 0:0 - Colossus")
	check("  mode", match:mode(), "solo")
	check("a round decides nothing here", match:won(-1) or match:won(-1) or match:won(-1), false)
	check("who fights can't ask again", match:ask("Ana", "Frost", "Frost"), "no")
	check("a second player takes the place of the computer", match:ask("Ivo", "Magma", "Frost"), "fight")
	check("  and it starts at 0:0", show(match), "Ana Volt 0:0 Ivo Magma")
	check("  mode", match:mode(), "versus")
	check("a third one waits", match:ask("Eva", "Frost", "Frost"), "line")
	check("asking again changes the robot, not the place", match:ask("Eva", "Colossus", "Frost"), "line")
	check("  line", show(match), "Ana Volt 0:0 Ivo Magma / Eva Colossus")
	match:ask("Leo", "Volt", "Frost")
	check("second in the line", match:placeOf("Leo"), 2)

	check("one round is not the match", match:won(1), false)
	check("one each", match:won(-1), false)
	check("two rounds are not", match:won(1), false)
	check("two each", match:won(-1), false)
	check("three rounds are", match:won(1), true)
	check("the loser makes room", match:turn(), "Ana")
	check("  and is the last one in the line", show(match), "Eva Colossus 0:0 Ivo Magma / Leo Volt / Ana Volt")
	check("  the winner's streak", match.corners[1].streak, 1)

	check("somebody leaves the line", match:leave("Leo"), "line")
	check("somebody leaves the fight: the next one comes", match:leave("Ivo"), "fight")
	check("  corners", show(match), "Eva Colossus 0:0 Ana Volt")
	check("nobody waits: the computer goes on", match:leave("Eva"), "fight")
	check("  corners", show(match), "- Colossus 0:0 Ana Volt")
	check("a new one gets the free corner", match:ask("Leo", "Frost", "Frost"), "fight")
	check("  corners", show(match), "Leo Frost 0:0 Ana Volt")
	match:leave("Leo")
	check("the last one leaves", match:leave("Ana"), "over")
	check("  mode", match:mode(), "off")
	check("a stranger leaves", match:leave("Zoe"), nil)

	match = new()
	match:ask("Ana", "Volt", "Frost")
	match:ask("Ivo", "Magma", "Frost")
	match:won(-1)
	match:won(-1)
	check("a rematch when nobody waits", match:won(-1) and match:turn() == nil, true)
	check("  corners", show(match), "Ana Volt 0:0 Ivo Magma")
	match:ask("Eva", "Frost", "Frost")
	match:ask("Leo", "Colossus", "Frost")
	away.Eva = true
	match:won(1)
	match:won(1)
	match:won(1)
	match:turn()
	check("who is not there is passed over", show(match), "Leo Colossus 0:0 Ivo Magma / Eva Frost / Ana Volt")
	away.Eva, away.Ana = true, true
	match:won(1)
	match:won(1)
	match:won(1)
	check("nobody in the line is there", match:turn(), nil)

	match = new()
	match:ask("Ana", "Volt", "Frost")
	check("nobody to let in", match:admit(), nil)
	match.shut = true
	check("a new player is left alone", match:ask("Ivo", "Magma", "Frost"), "line")
	match:ask("Eva", "Frost", "Frost")
	check("  the others wait", show(match), "Ana Volt 0:0 - Frost / Ivo Magma / Eva Frost")
	match:won(-1)
	check("then the first one comes in", match:admit(), "Ivo")
	check("  and it starts at 0:0", show(match), "Ana Volt 0:0 Ivo Magma / Eva Frost")
	match = new()
	match:ask("Ana", "Volt", "Frost")
	match.shut = true
	match:ask("Ivo", "Magma", "Frost")
	match:ask("Eva", "Colossus", "Frost")
	check("the new player leaves: the next two fight", match:leave("Ana"), "fight")
	check("  corners", show(match), "Ivo Magma 0:0 Eva Colossus")
	match:leave("Ivo")
	check("  and it is not shut any more", match:ask("Leo", "Volt", "Frost"), "fight")

	match = new()
	match:watch("Volt", "Frost")
	check("two computers", match:mode(), "duel")
	match:won(1)
	check("a player ends their duel", match:ask("Ana", "Magma", "Volt", 1), "fight")
	check("  in the corner asked for", show(match), "- Volt 0:0 Ana Magma")
	match:leave("Ana")
	match:watch("Volt", "Frost")
	match:stop()
	check("the duel stops", match:mode(), "off")

	table.insert(lines, if failed == 0 then `PASS: all {#lines}` else `FAIL: {failed} of {#lines}`)
	return table.concat(lines, "\n")
end
