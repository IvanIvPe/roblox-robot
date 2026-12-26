--!strict
-- **The training of a new player**: what they learn, one thing at a time and by doing it. The server decides when a step is
-- done (server/Lesson), the client writes it on the screen (client/Lesson). The first step starts with both mechs far apart, so the
-- cannon comes first and the punch last.

export type Step = {
	id: string,
	text: string,
	-- The button of it in Commands, or nil for walking.
	command: string?,
	-- To be held, not pressed.
	hold: boolean?,
	-- What the thumbs do for it on a phone, where no key can be named.
	thumb: string?,
	-- An arrow shows where the enemy is.
	arrow: boolean?,
}

local Lessons = {}

Lessons.list = {
	{ id = "open", text = "OPEN YOUR CANNON", command = "Cannon" },
	{ id = "shoot", text = "AIM AND SHOOT", command = "Attack", arrow = true, thumb = "DRAG" },
	{ id = "close", text = "CLOSE THE CANNON", command = "Cannon" },
	{ id = "boost", text = "BOOST TO ANY SIDE", command = "Boost" },
	{ id = "walk", text = "WALK TO THE ENEMY", arrow = true, thumb = "LEFT THUMB" },
	{ id = "punch", text = "PUNCH!", command = "Attack", arrow = true },
	{ id = "shield", text = "RAISE YOUR SHIELD", command = "Shield", hold = true, thumb = "HOLD" },
	{ id = "power", text = "USE YOUR POWER", command = "Power" },
} :: { Step }

Lessons.index = {} :: { [string]: number }
for i, step in Lessons.list do
	Lessons.index[step.id] = i
end

-- Whether the button of `command` is on the screen at this step: only what was learned already. A command that is never
-- learned here is always there.
function Lessons.shows(id: string, command: string): boolean
	local taught = false
	for i, step in Lessons.list do
		if step.command == command then
			if i <= Lessons.index[id] then
				return true
			end
			taught = true
		end
	end
	return not taught
end

return Lessons
