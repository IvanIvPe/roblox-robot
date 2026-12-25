--!strict
-- What a player can press, shared by the server (which checks them) and the client (which shows them).

export type Command = {
	name: string,
	text: string,
	-- The text while the attribute with the name `state` (or else the name of the command) is on.
	on: string?,
	state: string?,
	key: Enum.KeyCode,
	pad: Enum.KeyCode,
	-- Where the player has to be for it, see `placeOf`.
	places: { [Place]: boolean },
	-- One more key for the driver.
	inside: Enum.KeyCode?,
	-- Works as long as it is pressed, and goes with the helm instead of its own message.
	hold: boolean?,
	-- Only on this client: fires the event with this name in Helm.
	fires: string?,
	-- Only there while the player has the attribute with this name.
	needs: string?,
}
-- In a mech: "alone" against the computer, "inside" against a player. On foot: "line" waits for a fight, "free" nobody
-- fights, "duel" two computers do, "fight" others do.
export type Place = "alone" | "inside" | "line" | "free" | "duel" | "fight"

local Key = Enum.KeyCode
local INSIDE: { [Place]: boolean } = { alone = true, inside = true }

local Commands = {}

Commands.list = {
	{
		name = "Attack",
		text = "Punch",
		on = "Fire!",
		state = "Cannon",
		key = Key.F,
		pad = Key.ButtonR2,
		places = INSIDE,
		inside = Key.MouseLeftButton,
	},
	{
		name = "Shield",
		text = "Shield",
		key = Key.Q,
		pad = Key.ButtonL2,
		places = INSIDE,
		inside = Key.MouseRightButton,
		hold = true,
	},
	{ name = "Power", text = "Power", key = Key.R, pad = Key.ButtonR1, places = INSIDE },
	{
		name = "Cannon",
		text = "Open cannon",
		on = "Close cannon",
		key = Key.C,
		pad = Key.ButtonX,
		places = INSIDE,
	},
	{
		name = "View",
		text = "Cockpit view",
		on = "Outside view",
		key = Key.V,
		pad = Key.ButtonR3,
		places = INSIDE,
		fires = "view",
	},
	{
		name = "Choose",
		text = "Choose robot",
		key = Key.G,
		pad = Key.DPadDown,
		-- Not against a player: one wrong key would give up the match.
		places = { alone = true, free = true, duel = true, fight = true },
		fires = "choose",
	},
	{
		name = "Watch",
		text = "Watch",
		on = "Stop watching",
		key = Key.T,
		pad = Key.DPadLeft,
		places = { duel = true, fight = true, line = true },
		fires = "watch",
	},
	{
		name = "Skip",
		text = "Skip training",
		key = Key.X,
		pad = Key.DPadUp,
		places = INSIDE,
		needs = "MechLesson",
	},
	{ name = "Leave", text = "Get out", key = Key.E, pad = Key.ButtonB, places = INSIDE },
	{ name = "LeaveLine", text = "Leave the line", key = Key.E, pad = Key.ButtonB, places = { line = true } },
} :: { Command }

Commands.byName = {} :: { [string]: Command }
for _, command in Commands.list do
	Commands.byName[command.name] = command
end

-- `mode` as in Match.
function Commands.placeOf(mode: string?, inside: boolean, waiting: boolean): Place
	return if inside
		then if mode == "solo" then "alone" else "inside"
		elseif waiting then "line"
		elseif mode == "duel" then "duel"
		elseif mode == "solo" or mode == "versus" then "fight"
		else "free"
end

return Commands
