--!strict
-- The games one can play, against the computer or with players in a lobby. The id goes over the network and into the save.

export type Mode = {
	id: string,
	name: string,
	text: string,
	-- Players in a lobby at most, and how many it takes to begin. The computer takes the places that stay empty.
	seats: number,
	least: number,
	-- Whether the level of the computer can be chosen.
	levels: boolean,
}

local Modes = {}

Modes.list = {
	{ id = "duel", name = "DUEL", text = "One against one", seats = 2, least = 2, levels = true },
	{ id = "teams", name = "2 VS 2", text = "Two against two", seats = 4, least = 2, levels = true },
	{ id = "waves", name = "WAVES", text = "How long can you hold out?", seats = 2, least = 2, levels = false },
	{ id = "cup", name = "CUP", text = "Eight robots, one winner", seats = 8, least = 2, levels = true },
} :: { Mode }

Modes.byId = {} :: { [string]: Mode }
for _, mode in Modes.list do
	Modes.byId[mode.id] = mode
end
Modes.usual = Modes.list[1]

-- Mechs in one team of a "teams" fight.
Modes.TEAM = 2

return Modes
