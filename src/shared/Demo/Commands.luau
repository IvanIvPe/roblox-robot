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
	-- Only for the driver, or only without one.
	seat: "inside" | "outside" | nil,
	-- One more key for the driver.
	inside: Enum.KeyCode?,
	-- Works as long as it is pressed, and goes with the helm instead of its own message.
	hold: boolean?,
	-- Only on this client: opens the screen with the robots.
	chooses: boolean?,
}

local Key = Enum.KeyCode
local Commands: { Command } = {
	{
		name = "Attack",
		text = "Punch",
		on = "Fire!",
		state = "Cannon",
		key = Key.F,
		pad = Key.ButtonR2,
		seat = "inside",
		inside = Key.MouseLeftButton,
	},
	{
		name = "Shield",
		text = "Shield",
		key = Key.Q,
		pad = Key.ButtonL2,
		seat = "inside",
		inside = Key.MouseRightButton,
		hold = true,
	},
	{ name = "Power", text = "Power", key = Key.R, pad = Key.ButtonR1, seat = "inside" },
	{ name = "Cannon", text = "Open cannon", on = "Close cannon", key = Key.C, pad = Key.ButtonX },
	{
		name = "Choose",
		text = "Choose robot",
		key = Key.G,
		pad = Key.DPadDown,
		seat = "outside",
		chooses = true,
	},
	{ name = "Fire", text = "Fire!", key = Key.F, pad = Key.ButtonR2, seat = "outside" },
	{ name = "Come", text = "Come here", key = Key.V, pad = Key.ButtonY, seat = "outside" },
	{ name = "Duel", text = "Robot duel", on = "Stop the duel", key = Key.B, pad = Key.DPadUp, seat = "outside" },
	{ name = "Leave", text = "Get out", key = Key.E, pad = Key.ButtonB, seat = "inside" },
}

return Commands
