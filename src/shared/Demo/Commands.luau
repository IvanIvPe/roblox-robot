--!strict
-- The buttons of the demo, shared by the server (which checks them) and the client (which shows them).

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
}
-- "inside" a mech, or on foot: "line" waits for a fight, "free" nobody fights, "duel" two computers do, "fight" others do.
export type Place = "inside" | "line" | "free" | "duel" | "fight"

local Key = Enum.KeyCode
local INSIDE: { [Place]: boolean } = { inside = true }
local FREE: { [Place]: boolean } = { free = true }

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
		places = { inside = true, free = true },
	},
	{
		name = "Choose",
		text = "Choose robot",
		key = Key.G,
		pad = Key.DPadDown,
		places = { free = true, duel = true, fight = true },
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
	{ name = "Fire", text = "Fire!", key = Key.F, pad = Key.ButtonR2, places = FREE },
	{ name = "Come", text = "Come here", key = Key.V, pad = Key.ButtonY, places = FREE },
	{
		name = "Duel",
		text = "Robot duel",
		on = "Stop the duel",
		key = Key.B,
		pad = Key.DPadUp,
		places = { free = true, duel = true },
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
		then "inside"
		elseif waiting then "line"
		elseif mode == "duel" then "duel"
		elseif mode == "solo" or mode == "versus" then "fight"
		else "free"
end

return Commands
