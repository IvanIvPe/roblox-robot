--!strict
-- The buttons of the demo, shared by the server (which checks them) and the client (which shows them).

export type Command = {
	name: string,
	text: string,
	-- The text while it is on.
	on: string?,
	key: Enum.KeyCode,
	pad: Enum.KeyCode,
}

local Commands: { Command } = {
	{ name = "Cannon", text = "Open cannon", on = "Close cannon", key = Enum.KeyCode.C, pad = Enum.KeyCode.ButtonX },
	{ name = "Fire", text = "Fire!", key = Enum.KeyCode.F, pad = Enum.KeyCode.ButtonR2 },
	{ name = "Come", text = "Come here", key = Enum.KeyCode.V, pad = Enum.KeyCode.ButtonY },
	{ name = "Patrol", text = "Start patrol", on = "Stop patrol", key = Enum.KeyCode.B, pad = Enum.KeyCode.DPadUp },
}

return Commands
