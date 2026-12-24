--!strict
-- The right forearm: a snow blower with a drill in front. Its armour is cut into 4 rows of 3 plates and the drill into 4
-- quarters, each with its own joint, because all of it opens when the arm turns into the snow cannon.

local Mech = script.Parent.Parent
local Palette = require(Mech.Palette)
local Rig = require(Mech.Rig)
local Shape = require(Mech.Shape)

local P = Shape.P
local v3 = Vector3.new
local angles, rad = CFrame.Angles, math.rad

-- The barrel runs down from the elbow (-Y). It lies outside the elbow, so its back end stands beside the upper arm.
local AXIS = CFrame.new(1.5, 0, 0)
local FRONT = -9.4

local function drillQuarter(shape: Shape.Shape)
	-- A quarter of a twisted cone. The radius grows towards one end of each slice: that step is the cutting edge.
	local steps, corners = 9, 5
	local length, radius = 7.2, 2.6
	local rings = {}
	for i = 0, steps - 1 do
		local t = i / steps
		local size = radius * (1 - t) ^ 0.95
		local ring = { v3(0, -t * length, 0) }
		for k = 0, corners - 1 do
			local s = k / (corners - 1)
			local angle = rad(90 * s + 150 * t)
			local r = size * (0.72 + 0.28 * s ^ 1.6)
			table.insert(ring, v3(math.sin(angle) * r, -t * length, -math.cos(angle) * r))
		end
		table.insert(rings, ring)
	end
	table.insert(rings, { v3(0, -length, 0) })
	shape:rings(CFrame.identity, rings, {
		color = Palette.steel,
		sides = { [4] = Palette.steel, [6] = Palette.orange, [5] = Palette.orange, [2] = Palette.iron },
		line = 0.06,
	})
end

return function(rig: Rig.Rig)
	rig:add("ForearmR", "UpperArmR", CFrame.new(0, -5.2, 0) * angles(rad(10), 0, rad(-9)), function(shape)
		-- The clamp around the elbow.
		shape:loft(CFrame.identity, {
			{ y = 0.9, w = 1.5, d = 2.2 },
			{ y = -0.6, w = 2.4, d = 3, x = 0.2 },
			{ y = -2.4, w = 2.2, d = 2.8, x = 0.6 },
		}, { color = Palette.iron })
		-- The tube that carries everything; hollow, for the barrel inside.
		shape:lathe(AXIS, P(1.55, 3.4, 2.05, 3.4, 2.05, FRONT + 0.4, 1.55, FRONT + 0.4), 12, {
			color = Palette.deep,
			hollow = true,
		})
		for i = 0, 3 do
			local y = 2 - i * 3.4
			shape:lathe(
				AXIS * CFrame.new(0, y, 0),
				P(1.9, -0.35, 2.3, -0.2, 2.3, 0.2, 1.9, 0.35),
				12,
				{ color = Palette.steel, hollow = true }
			)
		end
		for i = 0, 2 do
			shape:lathe(AXIS * CFrame.new(0, 0.3 - i * 3.4, 0), P(2.1, -0.75, 2.1, 0.75), 12, { glow = true })
		end
		-- The collar behind the drill.
		shape:lathe(
			AXIS * CFrame.new(0, FRONT, 0),
			P(1.6, 1.1, 2.7, 1.1, 2.95, 0.7, 2.95, -0.1, 2.6, -0.45, 1.6, -0.45),
			12,
			{
				color = Palette.iron,
				hollow = true,
				bands = { [2] = Palette.steel, [3] = Palette.orange, [4] = Palette.steel },
			}
		)
	end)

	-- The impeller that sucks the snow in, at the back end.
	rig:add("Intake", "ForearmR", AXIS * CFrame.new(0, 3.4, 0), function(shape)
		shape:lathe(CFrame.identity, P(2.35, -0.6, 2.7, -0.2, 3, 0.5, 3, 1.7, 2.75, 2.05, 2.45, 2.05, 2.45, 0), 12, {
			color = Palette.orange,
			hollow = true,
			bands = {
				[1] = Palette.iron,
				[2] = Palette.steel,
				[4] = Palette.snow,
				[5] = Palette.iron,
				[6] = Palette.deep,
				[7] = Palette.deep,
			},
		})
		shape:lathe(CFrame.identity, P(2.4, -0.1, 2.4, 0.1), 12, { glow = true })
		for i = 0, 5 do
			shape:box(
				CFrame.Angles(0, rad(60 * i), 0) * CFrame.new(0, 0.9, -3.02),
				v3(0.75, 1.5, 0.4),
				{ color = Palette.navy }
			)
		end
	end)
	rig:add("Impeller", "Intake", CFrame.new(0, 1, 0), function(shape)
		shape:lathe(CFrame.identity, P(0.75, -0.7, 0.75, 0.4, 0.4, 0.9, 0, 0.9), 8, { color = Palette.steel })
		for i = 0, 6 do
			shape:plate(
				CFrame.Angles(0, rad(360 / 7 * i), 0)
					* CFrame.new(0, 0, -1.45)
					* angles(rad(90), 0, 0)
					* angles(0, rad(35), 0),
				P(-0.35, 0.9, 0.35, 0.9, 0.6, -0.85, -0.6, -0.85),
				0.16,
				{ color = Palette.iron, bevel = 0.04, line = 0.05 }
			)
		end
	end)

	-- Armour: rows at 45, 135, 225 and 315 degrees, each of three plates that overlap like roof tiles.
	for row = 1, 4 do
		local around = angles(0, rad(-(45 + 90 * (row - 1))), 0)
		for k = 1, 3 do
			local top = 2.9 - (k - 1) * 3.75
			local name = `Plate{row}{string.sub("ABC", k, k)}`
			rig:add(name, "ForearmR", AXIS * around * CFrame.new(0, top, -2.4), function(shape)
				-- Drawn around the barrel; the joint is at the back edge of the plate, where it hinges.
				local frame = CFrame.new(0, 0, 2.4)
				local grow = (k - 1) * 0.1
				shape:shell(
					frame,
					-40,
					40,
					4,
					{
						{ y = 0, r = 2.62 + grow, point = -0.5 },
						{ y = -0.5, r = 2.98 + grow, point = -0.5 },
						{ y = -3.3, r = 3.12 + grow, point = -1 },
						{ y = -3.75, r = 2.85 + grow, point = -1 },
					},
					0.35,
					{
						color = Palette.navy,
						bands = { [1] = Palette.steel },
					}
				)
				-- The spine: orange, ending in a pick that points back.
				shape:shell(frame, -15, 15, 2, {
					{ y = -0.3, r = 3.12 + grow, point = 0.5 },
					{ y = -0.8, r = 3.4 + grow, point = 0.3 },
					{ y = -3.5, r = 3.5 + grow, point = -0.9 },
					{ y = -3.9, r = 3.2 + grow, point = -1 },
				}, 0.5, { color = Palette.orange })
				if row == 1 or row == 4 or k == 1 then
					shape:plate(
						frame * CFrame.new(0, -1.5, -3.3 - grow) * angles(0, rad(90), 0),
						P(-0.2, -1.3, 0.35, -1.1, 1.5, 1.3, 0.35, 0.5, -0.2, 0.7),
						0.36,
						{ color = Palette.rust, bevel = 0.08 }
					)
				end
				-- Two slanted bars of light on each side of the spine.
				for _, s in { -1, 1 } do
					for bar = 0, 1 do
						local y = -1.35 - bar * 0.62
						shape:rings(frame, {
							{
								v3(math.sin(rad(s * 20)), 0, -math.cos(rad(s * 20))) * (3.22 + grow) + v3(0, y, 0),
								v3(math.sin(rad(s * 34)), 0, -math.cos(rad(s * 34))) * (3.18 + grow)
									+ v3(0, y + 0.5, 0),
								v3(math.sin(rad(s * 34)), 0, -math.cos(rad(s * 34))) * (3.18 + grow)
									+ v3(0, y + 0.24, 0),
								v3(math.sin(rad(s * 20)), 0, -math.cos(rad(s * 20))) * (3.22 + grow)
									+ v3(0, y - 0.26, 0),
							},
							{
								v3(math.sin(rad(s * 20)), 0, -math.cos(rad(s * 20))) * 2.8 + v3(0, y, 0),
								v3(math.sin(rad(s * 34)), 0, -math.cos(rad(s * 34))) * 2.8 + v3(0, y + 0.5, 0),
								v3(math.sin(rad(s * 34)), 0, -math.cos(rad(s * 34))) * 2.8 + v3(0, y + 0.24, 0),
								v3(math.sin(rad(s * 20)), 0, -math.cos(rad(s * 20))) * 2.8 + v3(0, y - 0.26, 0),
							},
						}, { glow = true })
					end
				end
			end)
		end
	end

	-- The barrel: three pieces that hide inside each other and slide out of the tube.
	rig:add("Barrel1", "ForearmR", AXIS, function(shape)
		shape:lathe(CFrame.identity, P(1.22, -1.2, 1.5, -1.2, 1.5, -9, 1.38, -9.2, 1.22, -9.2), 12, {
			color = Palette.iron,
			hollow = true,
			bands = { [3] = Palette.steel, [4] = Palette.steel },
		})
		for i = 0, 3 do
			shape:lathe(CFrame.new(0, -4.4 - i * 1.25, 0), P(1.3, -0.17, 1.53, -0.17, 1.53, 0.17, 1.3, 0.17), 12, {
				glow = true,
				hollow = true,
			})
		end
	end)
	rig:add("Barrel2", "Barrel1", CFrame.identity, function(shape)
		shape:lathe(
			CFrame.identity,
			P(0.85, -2, 1.17, -2, 1.17, -9.3, 0.85, -9.3),
			12,
			{ color = Palette.deep, hollow = true }
		)
		for i = 0, 2 do
			shape:lathe(CFrame.new(0, -5.6 - i * 1.3, 0), P(1, -0.24, 1.2, -0.24, 1.2, 0.24, 1, 0.24), 12, {
				glow = true,
				hollow = true,
			})
		end
	end)
	rig:add("Muzzle", "Barrel2", CFrame.new(0, -9.3, 0), function(shape)
		shape:lathe(CFrame.identity, P(0.8, 0.5, 1.2, 0.5, 1.48, 0.2, 1.48, -0.75, 1.3, -1, 0.8, -1), 8, {
			color = Palette.steel,
			hollow = true,
			bands = { [3] = Palette.iron, [4] = Palette.snow, [6] = Palette.deep },
		})
		-- Light deep inside the mouth.
		shape:lathe(CFrame.identity, P(0.8, -0.1, 0.8, 0.1), 8, { glow = true })
	end)
	-- Four flaps that fold out into a star around the mouth.
	for flap = 1, 4 do
		local around = angles(0, rad(-90 * (flap - 1)), 0)
		rig:add("Flap" .. flap, "Muzzle", around * CFrame.new(0, 0.3, -1.2), function(shape)
			shape:plate(
				CFrame.new(0, -0.6, -0.12),
				P(-0.5, 0.6, 0.5, 0.6, 0.62, -0.5, 0.3, -1.1, -0.3, -1.1, -0.62, -0.5),
				0.26,
				{
					color = Palette.orange,
					bevel = 0.08,
					line = 0.07,
				}
			)
			shape:plate(
				CFrame.new(0, -0.7, -0.28),
				P(-0.12, 0.35, 0.12, 0.35, 0.12, -0.5, -0.12, -0.5),
				0.1,
				{ glow = true }
			)
		end)
	end

	for quarter = 1, 4 do
		local around = angles(0, rad(-90 * (quarter - 1)), 0)
		rig:add("Drill" .. quarter, "ForearmR", AXIS * CFrame.new(0, FRONT - 0.4, 0) * around, drillQuarter)
	end
end
