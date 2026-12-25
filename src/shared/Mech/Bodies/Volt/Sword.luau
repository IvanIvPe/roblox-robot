--!strict
-- Half of a sword that is cut along its middle: a dark blade with a white cutting edge and light along the cut.

local Mech = script.Parent.Parent.Parent
local Palette = require(Mech.Palette).Volt
local Shape = require(Mech.Shape)

local v3 = Vector3.new

local Sword = {}

-- In `frame` the blade points down (-Y) from y = 0 and its cutting edge looks along +X; the cut is at x = 0.
function Sword.half(shape: Shape.Shape, frame: CFrame, length: number, width: number)
	-- How far down, how wide and how thick, as shares.
	local slices = {
		{ 0, 0.55, 1 },
		{ 0.1, 1, 1 },
		{ 0.19, 0.66, 0.95 },
		{ 0.6, 0.84, 0.8 },
		{ 0.82, 0.62, 0.6 },
	}
	local thick = 0.4
	local core, blade, edge = {}, {}, {}
	for i, slice in slices do
		local y, w, t = -slice[1] * length, slice[2] * width, slice[3] * thick
		core[i] = { v3(0, y, t + 0.08), v3(0.2, y, t + 0.08), v3(0.2, y, -t - 0.08), v3(0, y, -t - 0.08) }
		blade[i] = { v3(0.05, y, t), v3(w * 0.62, y, t * 0.75), v3(w * 0.62, y, -t * 0.75), v3(0.05, y, -t) }
		edge[i] = { v3(w * 0.52, y, t * 0.9), v3(w, y, 0), v3(w * 0.52, y, -t * 0.9) }
	end
	local tip = { v3(0.02, -length, 0) }
	table.insert(core, { v3(0.02, -length * 0.93, 0) })
	table.insert(blade, tip)
	table.insert(edge, tip)
	shape:rings(frame, blade, { color = Palette.navy, line = 0.06 })
	shape:rings(frame, edge, { color = Palette.snow, line = 0.08 })
	shape:rings(frame, core, { glow = true })
end

return Sword
