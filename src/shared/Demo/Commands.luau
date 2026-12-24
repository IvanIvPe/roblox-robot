--!strict
-- The buttons of the demo, shared by the server (which checks them) and the client (which shows them).

export type Command = {
	name: string,
	text: string,
	-- The text while it is on.
	on: string?,
	key: Enum.KeyCode,
	pad: Enum.KeyCode,
	-- Only for the driver, or only without one.
	seat: "inside" | "outside" | nil,
	-- One more key for the driver.
	inside: Enum.KeyCode?,
}

local Commands: { Command } = {
	{ name = "Cannon", text = "Open cannon", on = "Close cannon", key = Enum.KeyCode.C, pad = Enum.KeyCode.ButtonL2 },
	{
		name = "Fire",
		text = "Fire!",
		key = Enum.KeyCode.F,
		pad = Enum.KeyCode.ButtonR2,
		inside = Enum.KeyCode.MouseLeftButton,
	},
	{ name = "Come", text = "Come here", key = Enum.KeyCode.V, pad = Enum.KeyCode.ButtonY, seat = "outside" },
	{
		name = "Patrol",
		text = "Start patrol",
		on = "Stop patrol",
		key = Enum.KeyCode.B,
		pad = Enum.KeyCode.DPadUp,
		seat = "outside",
	},
	{ name = "Leave", text = "Get out", key = Enum.KeyCode.E, pad = Enum.KeyCode.ButtonB, seat = "inside" },
}

return Commands
