--!strict
-- Legs with snowcat tracks on the calves and crampons for toes.

local Mech = script.Parent.Parent.Parent
local Palette = require(Mech.Palette).Frost
local Rig = require(Mech.Rig)
local Shape = require(Mech.Shape)

local P, facing, along = Shape.P, Shape.facing, Shape.along
local v2, v3 = Vector2.new, Vector3.new
local angles, rad = CFrame.Angles, math.rad

local function hub(shape: Shape.Shape, position: Vector3, radius: number, width: number)
	local frame = along(position, Vector3.xAxis)
	local w = width / 2
	shape:lathe(frame, P(radius * 0.8, -w, radius, -w + 0.2, radius, w - 0.2, radius * 0.8, w), 10, {
		color = Palette.iron,
		bands = { [1] = Palette.steel, [3] = Palette.steel },
	})
	shape:lathe(frame, P(radius * 0.62, w - 0.1, radius * 0.62, w + 0.06), 10, { glow = true })
	shape:lathe(frame, P(radius * 0.42, w, radius * 0.42, w + 0.14, 0, w + 0.24), 10, { color = Palette.steel })
end

-- A tank track around two big wheels, lying in the plane X = `x`.
local function track(shape: Shape.Shape, x: number)
	local top, bottom, radius, width = -0.9, -4.6, 1.15, 1.2
	local z = 1.1
	local loop = {}
	for i = 0, 6 do
		local a = rad(180 * i / 6)
		table.insert(loop, v2(math.cos(a) * radius, top + math.sin(a) * radius))
	end
	for i = 0, 6 do
		local a = rad(180 + 180 * i / 6)
		table.insert(loop, v2(math.cos(a) * radius, bottom + math.sin(a) * radius))
	end
	-- Seen from the right: the plate looks along +X, so its own X points to the back.
	local frame = facing(v3(x, 0, z), Vector3.xAxis)
	shape:plate(frame, loop, width, { color = Palette.deep, bevel = 0.12 })

	local straight = top - bottom
	local length = 2 * straight + 2 * math.pi * radius
	local count = 20
	for i = 0, count - 1 do
		local s = i / count * length
		local position, turn
		if s < straight then
			position, turn = v2(radius, bottom + s), 0
		elseif s < straight + math.pi * radius then
			local a = (s - straight) / radius
			position, turn = v2(math.cos(a) * radius, top + math.sin(a) * radius), a
		elseif s < 2 * straight + math.pi * radius then
			position, turn = v2(-radius, top - (s - straight - math.pi * radius)), math.pi
		else
			local a = math.pi + (s - 2 * straight - math.pi * radius) / radius
			position, turn = v2(math.cos(a) * radius, bottom + math.sin(a) * radius), a
		end
		shape:box(
			frame * CFrame.new(position.X, position.Y, 0) * angles(0, 0, turn),
			v3(0.34, 0.42, width + 0.24),
			{ color = if i % 5 == 0 then Palette.orange else Palette.iron, bevel = 0.07, line = 0.05 }
		)
	end
	for i, y in { top, (top + bottom) / 2, bottom } do
		local r = if i == 2 then 0.55 else 0.8
		local wheel = along(v3(x + width / 2 - 0.06, y, z), Vector3.xAxis)
		shape:lathe(wheel, P(r, 0, r, 0.16, r * 0.8, 0.26, 0, 0.26), 10, { color = Palette.steel, line = 0.05 })
		shape:lathe(wheel, P(r * 0.5, 0.2, r * 0.5, 0.33), 10, { glow = true })
		shape:lathe(wheel, P(r * 0.3, 0.2, r * 0.3, 0.4), 6, { color = Palette.iron, line = 0.04 })
	end
end

return function(rig: Rig.Rig)
	rig:pair("Thigh", "Hips", CFrame.new(3.8, -0.8, 0) * angles(rad(5), rad(-12), rad(12)), function(shape)
		shape:loft(CFrame.identity, {
			{ y = 1.2, w = 1.8, d = 2.2 },
			{ y = 0, w = 3.2, d = 3.6 },
			{ y = -2.2, w = 4.1, d = 4.4 },
			{ y = -4.9, w = 3.5, d = 3.7 },
			{ y = -6.1, w = 2.3, d = 2.6 },
		}, { color = Palette.navy, sides = { [5] = Palette.deep, [7] = Palette.deep } })
		-- Dark plates, so that the orange skirt and knee stand out.
		shape:plate(
			facing(v3(0.1, -3.5, -2.1), v3(0.08, -0.06, -1)),
			P(-1.5, 1.6, 1.5, 1.6, 1.8, 0, 1.2, -1.9, 0.45, -1.3, -0.45, -1.3, -1.2, -1.9, -1.8, 0),
			0.6,
			{
				color = Palette.iron,
				ridge = { v3(0, 1.1, 0.2), v3(0, -0.6, 0.45) },
				bevel = 0.2,
			}
		)
		shape:plate(
			facing(v3(2.05, -3.2, 0), v3(1, 0.05, -0.05)),
			P(-1.4, 1.5, 1.4, 1.3, 1.1, -1.9, 0, -2.5, -1, -1.5),
			0.5,
			{
				color = Palette.orange,
			}
		)
		shape:plate(
			facing(v3(2.32, -3, 0), v3(1, 0.05, -0.05)),
			P(-0.13, 1, 0.16, 0.9, 0.12, -1.2, -0.12, -1.1),
			0.24,
			{ glow = true }
		)
	end)
	rig:pair("Shin", "Thigh*", CFrame.new(0, -6.5, 0) * angles(rad(-7), rad(2), rad(-7)), function(shape)
		hub(shape, Vector3.zero, 1.25, 3)
		shape:loft(CFrame.identity, {
			{ y = 0.4, w = 1.7, d = 2 },
			{ y = -0.9, w = 3, d = 3.4, z = 0.2 },
			{ y = -3, w = 3.5, d = 4, z = 0.45 },
			{ y = -5.2, w = 3, d = 3.2, z = 0.2 },
			{ y = -6.4, w = 1.9, d = 2.2 },
		}, { color = Palette.navy, sides = { [5] = Palette.deep, [7] = Palette.deep } })
		-- The knee: an ice pick pointing up.
		shape:plate(
			facing(v3(0, 0.35, -1.75), v3(0, 0.12, -1)),
			P(-1.3, 0.5, -0.5, 1.2, 0, 3.7, 0.5, 1.2, 1.3, 0.4, 0.85, -1.1, 0, -1.8, -0.85, -1.1),
			0.75,
			{ color = Palette.orange, ridge = { v3(0, 2.9, 0.2), v3(0, -0.9, 0.7) }, bevel = 0.18 }
		)
		-- The shin guard: a dark layer and an orange prow on it.
		shape:plate(
			facing(v3(0, -3.6, -1.95), v3(0, 0.07, -1)),
			P(-1.9, 2.2, -0.7, 1.1, 0.7, 1.1, 1.9, 2.2, 1.85, -1, 1.3, -2.8, -1.3, -2.8, -1.85, -1),
			0.5,
			{ color = Palette.iron }
		)
		shape:plate(
			facing(v3(0, -3.6, -2.3), v3(0, 0.07, -1)),
			P(-1.6, 2.5, -0.5, 1.2, 0, 0.7, 0.5, 1.2, 1.6, 2.5, 1.55, -0.7, 0.9, -2, 0, -3.1, -0.9, -2, -1.55, -0.7),
			0.6,
			{ color = Palette.orange, ridge = { v3(0, 0.4, 0.7), v3(0, -2.7, 0.35) }, bevel = 0.18 }
		)
		shape:both(function(side)
			side:plate(
				facing(v3(1.45, -3.3, -2.1), v3(0.8, 0, -1)),
				P(-0.05, 1.2, 0.16, 1.3, 0.16, -1, -0.05, -1.2),
				0.3,
				{ glow = true }
			)
		end)
		track(shape, 2.35)
		-- A mudguard over the track, ending in a spike at the back.
		shape:plate(
			facing(v3(2.35, 0.6, 1.1), v3(0, 1, 0.12), Vector3.zAxis),
			P(-0.85, -1.5, 0.85, -1.5, 0.85, 1.1, 0, 3, -0.85, 1.1),
			0.4,
			{
				color = Palette.orange,
				ridge = { v3(0, -0.9, 0.2), v3(0, 1.6, 0.25) },
			}
		)
		-- Blade on the inside of the calf.
		shape:plate(
			facing(v3(-0.6, -2.6, 2.6), -Vector3.xAxis),
			P(0.6, 1.9, -1.2, 2.9, -1.7, 1, -0.9, -2.4, 0.6, -2),
			0.4,
			{ color = Palette.rust }
		)
		shape:scale(v3(1.2, 1, 1.18))
	end)

	rig:pair("Foot", "Shin*", CFrame.new(0, -6.5, 0) * angles(rad(3), 0, rad(-2)), function(shape)
		hub(shape, Vector3.zero, 0.95, 2.3)
		-- Along the foot: +Y of this frame is forward, +Z is up.
		local forward = angles(rad(-90), 0, 0)
		shape:loft(forward, {
			{ y = -2.3, w = 1.7, d = 1.2, z = -1.35 },
			{ y = -0.8, w = 2.8, d = 2.2, z = -0.85 },
			{ y = 1.1, w = 3.5, d = 1.9, z = -1 },
			{ y = 2.7, w = 3.3, d = 1, z = -1.45 },
		}, { color = Palette.navy })
		shape:plate(
			facing(v3(0, -0.55, -1.75), v3(0, 1, -0.75)),
			P(-1.4, -1.5, 1.4, -1.5, 1.75, 0.2, 1, 1.6, 0, 0.9, -1, 1.6, -1.75, 0.2),
			0.55,
			{
				color = Palette.orange,
				ridge = { v3(0, -1, 0.3), v3(0, 0.5, 0.45) },
			}
		)
		-- The heel.
		shape:tube(
			CFrame.identity,
			{ v3(0, -1.1, 1.8), v3(0, -1.2, 2.8), v3(0, -1.75, 3.9) },
			{ v2(0.6, 0.7), v2(0.42, 0.55), v2(0, 0) },
			Vector3.yAxis,
			{
				color = Palette.steel,
			}
		)
		shape:both(function(side)
			side:plate(
				facing(v3(1.55, -0.95, 0.3), v3(1, 0.35, 0)),
				P(-1.3, -0.75, 1.5, -0.75, 1.1, 0.6, -0.5, 0.9),
				0.4,
				{ color = Palette.orange }
			)
		end)
		for i = -1, 1 do
			local x = i * 1.15
			shape:plate(
				facing(v3(x, -1.05, -2.85), v3(i * 0.2, 1, -0.6), -Vector3.zAxis),
				P(-0.55, -0.8, 0.55, -0.8, 0.62, 0.1, 0, 1.15, -0.62, 0.1),
				0.7,
				{ color = Palette.orange, ridge = { v3(0, -0.4, 0.15), v3(0, 0.6, 0.25) } }
			)
			shape:tube(
				CFrame.identity,
				{ v3(x, -1.45, -2.5), v3(x * 1.12, -1.4, -3.5), v3(x * 1.25, -1.7, -4.5), v3(x * 1.35, -2.18, -5.3) },
				{ v2(0.42, 0.5), v2(0.4, 0.5), v2(0.27, 0.36), v2(0, 0) },
				Vector3.yAxis,
				{ color = Palette.steel }
			)
		end
		shape:scale(v3(1.35, 1.18, 1.3))
	end)
end
