--!strict
-- The signs on the round buttons of a phone, drawn with lines: no pictures to upload, and sharp in every size. The weapon and the
-- power of every robot have their own.

local Icons = {}

-- A line through points from 0 to 1, x and y in turn; `closed` goes back to its start.
type Line = { closed: boolean?, at: { number } }

local function around(x: number, y: number, radius: number, count: number): Line
	local at = {}
	for i = 0, count - 1 do
		local angle = i / count * 2 * math.pi
		table.insert(at, x + radius * math.cos(angle))
		table.insert(at, y + radius * math.sin(angle))
	end
	return { closed = true, at = at }
end

local function snowflake(): { Line }
	local lines: { Line } = {}
	for i = 0, 5 do
		local angle = i / 6 * 2 * math.pi + math.pi / 2
		local function out(far: number, turn: number, from: number): (number, number)
			local x, y = 0.5 + from * math.cos(angle), 0.5 + from * math.sin(angle)
			return x + far * math.cos(angle + turn), y + far * math.sin(angle + turn)
		end
		local x, y = out(0.48, 0, 0)
		table.insert(lines, { at = { 0.5, 0.5, x, y } })
		local ax, ay = out(0.17, 0.9, 0.26)
		local bx, by = out(0, 0, 0.26)
		local cx, cy = out(0.17, -0.9, 0.26)
		table.insert(lines, { at = { ax, ay, bx, by, cx, cy } })
	end
	return lines
end

local SIGNS: { [string]: { Line } } = {
	-- The weapons in the hand: a drill, a claw, two blades, a hammer.
	["Attack.Frost"] = {
		{ closed = true, at = { 0.95, 0.05, 0.83, 0.62, 0.38, 0.17 } },
		{ at = { 0.56, 0.13, 0.87, 0.44 } },
		{ at = { 0.5, 0.29, 0.22, 0.57, 0.43, 0.78, 0.71, 0.5 } },
		{ at = { 0.32, 0.68, 0.06, 0.94 } },
	},
	["Attack.Magma"] = {
		{ at = { 0.1, 0.3, 0.27, 0.5, 0.29, 0.72, 0.18, 0.95 } },
		{ at = { 0.38, 0.06, 0.55, 0.36, 0.56, 0.66, 0.43, 0.95 } },
		{ at = { 0.68, 0.08, 0.84, 0.38, 0.83, 0.68, 0.68, 0.95 } },
	},
	["Attack.Volt"] = {
		{ at = { 0.08, 0.06, 0.74, 0.8 } },
		{ at = { 0.56, 0.86, 0.82, 0.62 } },
		{ at = { 0.74, 0.8, 0.88, 0.95 } },
		{ at = { 0.92, 0.06, 0.26, 0.8 } },
		{ at = { 0.44, 0.86, 0.18, 0.62 } },
		{ at = { 0.26, 0.8, 0.12, 0.95 } },
	},
	["Attack.Colossus"] = {
		{ closed = true, at = { 0.36, 0.06, 0.94, 0.52, 0.76, 0.76, 0.18, 0.3 } },
		{ at = { 0.47, 0.53, 0.12, 0.95 } },
	},
	Fire = {
		around(0.5, 0.5, 0.3, 14),
		{ at = { 0.5, 0, 0.5, 0.32 } },
		{ at = { 0.5, 0.68, 0.5, 1 } },
		{ at = { 0, 0.5, 0.32, 0.5 } },
		{ at = { 0.68, 0.5, 1, 0.5 } },
	},
	Shield = {
		{
			closed = true,
			at = { 0.5, 0.03, 0.9, 0.17, 0.87, 0.55, 0.72, 0.8, 0.5, 0.97, 0.28, 0.8, 0.13, 0.55, 0.1, 0.17 },
		},
		{ at = { 0.5, 0.26, 0.5, 0.72 } },
	},
	Boost = {
		{ at = { 0.08, 0.14, 0.44, 0.5, 0.08, 0.86 } },
		{ at = { 0.5, 0.14, 0.86, 0.5, 0.5, 0.86 } },
	},
	-- The barrel, with what comes out of it.
	Cannon = {
		{ closed = true, at = { 0.02, 0.3, 0.42, 0.3, 0.42, 0.7, 0.02, 0.7 } },
		{ closed = true, at = { 0.42, 0.2, 0.58, 0.2, 0.58, 0.8, 0.42, 0.8 } },
		{ at = { 0.72, 0.5, 0.98, 0.5 } },
		{ at = { 0.72, 0.3, 0.9, 0.16 } },
		{ at = { 0.72, 0.7, 0.9, 0.84 } },
	},
	-- The powers: cold, fire, lightning, a fortress.
	["Power.Frost"] = snowflake(),
	["Power.Magma"] = {
		{
			closed = true,
			at = {
				0.52,
				0.02,
				0.76,
				0.3,
				0.88,
				0.6,
				0.78,
				0.84,
				0.5,
				0.98,
				0.22,
				0.84,
				0.12,
				0.6,
				0.24,
				0.36,
				0.36,
				0.48,
			},
		},
		{ at = { 0.38, 0.82, 0.4, 0.68, 0.52, 0.54, 0.62, 0.7, 0.62, 0.82 } },
	},
	["Power.Volt"] = {
		{ closed = true, at = { 0.62, 0.02, 0.18, 0.56, 0.46, 0.56, 0.36, 0.98, 0.84, 0.4, 0.54, 0.4 } },
	},
	["Power.Colossus"] = {
		{
			closed = true,
			at = {
				0.1,
				0.95,
				0.1,
				0.08,
				0.28,
				0.08,
				0.28,
				0.26,
				0.41,
				0.26,
				0.41,
				0.08,
				0.59,
				0.08,
				0.59,
				0.26,
				0.72,
				0.26,
				0.72,
				0.08,
				0.9,
				0.08,
				0.9,
				0.95,
			},
		},
		{ at = { 0.38, 0.95, 0.38, 0.62, 0.62, 0.62, 0.62, 0.95 } },
	},
}

-- Draws the sign `id` into `holder`, instead of what was there.
function Icons.draw(holder: Frame, id: string, color: Color3, thickness: number)
	holder:ClearAllChildren()
	for _, line in SIGNS[id] or {} do
		local points = {}
		for i = 1, #line.at, 2 do
			table.insert(points, Path2DControlPoint.new(UDim2.fromScale(line.at[i], line.at[i + 1])))
		end
		local path = Instance.new("Path2D")
		path.Closed = line.closed == true
		path.Color3, path.Thickness = color, thickness
		path.ZIndex = holder.ZIndex
		path.Parent = holder
		path:SetControlPoints(points)
	end
end

-- A game may not make a Path2D transparent, only change its colour.
function Icons.paint(holder: Frame, color: Color3)
	for _, path in holder:GetChildren() do
		(path :: Path2D).Color3 = color
	end
end

return Icons
