--!strict
-- What a player can press, shared by the server (which checks them) and the client (which shows them).

export type Command = {
	name: string,
	text: string,
	-- The text while the attribute with the name `state` (or else the name of the command) is on.
	on: string?,
	state: string?,
	-- The same two in one word, for the small buttons of a phone.
	short: string,
	shortOn: string?,
	key: Enum.KeyCode,
	pad: Enum.KeyCode,
	-- Where the player has to be for it, see `placeOf`.
	places: { [Place]: boolean },
	-- One more key for the driver.
	inside: Enum.KeyCode?,
	-- Works as long as it is pressed, and goes with the helm instead of its own message.
	hold: boolean?,
	-- Fires the event with this name in Helm on this client, instead of telling the server.
	fires: string?,
	-- Only there while the player has the attribute with this name.
	needs: string?,
}
-- In a mech: "alone" when nothing gets lost by getting out, or else "inside". Or on foot.
export type Place = "alone" | "inside" | "foot"

local Key = Enum.KeyCode
local INSIDE: { [Place]: boolean } = { alone = true, inside = true }

local Commands = {}

Commands.list = {
	{
		name = "Attack",
		text = "Punch",
		on = "Fire!",
		state = "Cannon",
		short = "PUNCH",
		shortOn = "FIRE",
		key = Key.F,
		pad = Key.ButtonR2,
		places = INSIDE,
		inside = Key.MouseLeftButton,
	},
	{
		name = "Shield",
		text = "Shield",
		short = "SHIELD",
		key = Key.Q,
		pad = Key.ButtonL2,
		places = INSIDE,
		inside = Key.MouseRightButton,
		hold = true,
	},
	{ name = "Power", text = "Power", short = "POWER", key = Key.R, pad = Key.ButtonR1, places = INSIDE },
	{
		name = "Boost",
		text = "Boost",
		short = "BOOST",
		key = Key.Space,
		pad = Key.ButtonA,
		places = INSIDE,
		fires = "boost",
	},
	{
		name = "Cannon",
		text = "Open cannon",
		on = "Close cannon",
		short = "CANNON",
		shortOn = "CLOSE",
		key = Key.C,
		pad = Key.ButtonX,
		places = INSIDE,
	},
	{
		name = "View",
		text = "Cockpit view",
		on = "Outside view",
		short = "Inside",
		shortOn = "Outside",
		key = Key.V,
		pad = Key.ButtonR3,
		places = INSIDE,
		fires = "view",
	},
	{
		name = "Choose",
		text = "Choose robot",
		short = "Robots",
		key = Key.G,
		pad = Key.DPadDown,
		-- Not against a player, in the waves or in a cup: one wrong key would give up all of it.
		places = { alone = true, foot = true },
		fires = "choose",
	},
	{
		name = "Watch",
		text = "Watch",
		on = "Stop watching",
		short = "Watch",
		shortOn = "Stop",
		key = Key.T,
		pad = Key.DPadLeft,
		places = { foot = true },
		fires = "watch",
	},
	{
		name = "Skip",
		text = "Skip training",
		short = "Skip",
		key = Key.X,
		pad = Key.DPadUp,
		places = INSIDE,
		needs = "MechLesson",
	},
	{ name = "Leave", text = "Get out", short = "Get out", key = Key.E, pad = Key.ButtonB, places = INSIDE },
	-- Only on this client, see client/Buttons: the whole list goes away for whoever knows the keys.
	{
		name = "Hide",
		text = "Hide controls",
		on = "Show controls",
		short = "Hide",
		key = Key.H,
		pad = Key.DPadRight,
		places = INSIDE,
	},
} :: { Command }

Commands.byName = {} :: { [string]: Command }
for _, command in Commands.list do
	Commands.byName[command.name] = command
end

-- `place` is the attribute `MechPlace` of the fight that one sees, see server/Room.
function Commands.placeOf(place: string?, inside: boolean): Place
	return if not inside then "foot" elseif place == "alone" then "alone" else "inside"
end

return Commands
