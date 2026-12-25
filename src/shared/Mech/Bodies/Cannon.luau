--!strict
-- The cannon that hides in the right forearm of every robot: the tube, the turbine behind it, the barrel that slides out,
-- the muzzle with its flaps. The armour around it and the weapon in front of it belong to each robot: `plates` and `weapon`
-- put what the robot draws at the joints that Motion moves.
--
-- The barrel runs down from the elbow (-Y). It lies outside the elbow, so its back end stands beside the upper arm.

local Mech = script.Parent.Parent
local Palette = require(Mech.Palette)
local Rig = require(Mech.Rig)
local Shape = require(Mech.Shape)

local P = Shape.P
local v3 = Vector3.new
local angles, rad = CFrame.Angles, math.rad

local Cannon = {}

-- The front end of the tube: the weapon starts 0.4 below it.
Cannon.FRONT = -9.4

export type Look = {
	colors: Palette.Colors,
	-- Makes the arm thinner or thicker; its length stays.
	thick: number,
	-- The elbow, seen from the upper arm.
	elbow: CFrame?,
	-- Draws more on the forearm.
	more: ((shape: Shape.Shape) -> ())?,
	-- Draws one of the four flaps around the mouth instead of the usual one: it hangs down from its hinge.
	flap: ((shape: Shape.Shape) -> ())?,
}

-- The middle line of the barrel, in the frame of the forearm.
function Cannon.axis(look: Look): CFrame
	return CFrame.new(1.5 * look.thick, 0, 0)
end

function Cannon.draw(rig: Rig.Rig, look: Look)
	local colors = look.colors
	local wide = v3(look.thick, 1, look.thick)
	local axis = CFrame.new(1.5, 0, 0)
	local front = Cannon.FRONT

	local elbow = look.elbow or CFrame.new(0, -5.2, 0) * angles(rad(10), 0, rad(-9))
	rig:add("ForearmR", "UpperArmR", elbow, function(shape)
		-- The clamp around the elbow.
		shape:loft(CFrame.identity, {
			{ y = 0.9, w = 1.5, d = 2.2 },
			{ y = -0.6, w = 2.4, d = 3, x = 0.2 },
			{ y = -2.4, w = 2.2, d = 2.8, x = 0.6 },
		}, { color = colors.iron })
		-- The tube that carries everything; hollow, for the barrel inside.
		shape:lathe(axis, P(1.55, 3.4, 2.05, 3.4, 2.05, front + 0.4, 1.55, front + 0.4), 12, {
			color = colors.deep,
			hollow = true,
		})
		for i = 0, 3 do
			local y = 2 - i * 3.4
			shape:lathe(
				axis * CFrame.new(0, y, 0),
				P(1.9, -0.35, 2.3, -0.2, 2.3, 0.2, 1.9, 0.35),
				12,
				{ color = colors.steel, hollow = true }
			)
		end
		for i = 0, 2 do
			shape:lathe(axis * CFrame.new(0, 0.3 - i * 3.4, 0), P(2.1, -0.75, 2.1, 0.75), 12, { glow = true })
		end
		-- The collar behind the weapon.
		shape:lathe(
			axis * CFrame.new(0, front, 0),
			P(1.6, 1.1, 2.7, 1.1, 2.95, 0.7, 2.95, -0.1, 2.6, -0.45, 1.6, -0.45),
			12,
			{
				color = colors.iron,
				hollow = true,
				bands = { [2] = colors.steel, [3] = colors.orange, [4] = colors.steel },
			}
		)
		shape:scale(wide)
		if look.more then
			look.more(shape)
		end
	end)

	-- The turbine at the back end.
	axis = Cannon.axis(look)
	rig:add("Intake", "ForearmR", axis * CFrame.new(0, 3.4, 0), function(shape)
		shape:lathe(CFrame.identity, P(2.35, -0.6, 2.7, -0.2, 3, 0.5, 3, 1.7, 2.75, 2.05, 2.45, 2.05, 2.45, 0), 12, {
			color = colors.orange,
			hollow = true,
			bands = {
				[1] = colors.iron,
				[2] = colors.steel,
				[4] = colors.snow,
				[5] = colors.iron,
				[6] = colors.deep,
				[7] = colors.deep,
			},
		})
		shape:lathe(CFrame.identity, P(2.4, -0.1, 2.4, 0.1), 12, { glow = true })
		for i = 0, 5 do
			shape:box(
				CFrame.Angles(0, rad(60 * i), 0) * CFrame.new(0, 0.9, -3.02),
				v3(0.75, 1.5, 0.4),
				{ color = colors.navy }
			)
		end
		shape:scale(wide)
	end)
	rig:add("Impeller", "Intake", CFrame.new(0, 1, 0), function(shape)
		shape:lathe(CFrame.identity, P(0.75, -0.7, 0.75, 0.4, 0.4, 0.9, 0, 0.9), 8, { color = colors.steel })
		for i = 0, 6 do
			shape:plate(
				CFrame.Angles(0, rad(360 / 7 * i), 0)
					* CFrame.new(0, 0, -1.45)
					* angles(rad(90), 0, 0)
					* angles(0, rad(35), 0),
				P(-0.35, 0.9, 0.35, 0.9, 0.6, -0.85, -0.6, -0.85),
				0.16,
				{ color = colors.iron, bevel = 0.04, line = 0.05 }
			)
		end
		shape:scale(wide)
	end)

	-- The barrel: three pieces that hide inside each other and slide out of the tube.
	rig:add("Barrel1", "ForearmR", axis, function(shape)
		shape:lathe(CFrame.identity, P(1.22, -1.2, 1.5, -1.2, 1.5, -9, 1.38, -9.2, 1.22, -9.2), 12, {
			color = colors.iron,
			hollow = true,
			bands = { [3] = colors.steel, [4] = colors.steel },
		})
		for i = 0, 3 do
			shape:lathe(CFrame.new(0, -4.4 - i * 1.25, 0), P(1.3, -0.17, 1.53, -0.17, 1.53, 0.17, 1.3, 0.17), 12, {
				glow = true,
				hollow = true,
			})
		end
		shape:scale(wide)
	end)
	rig:add("Barrel2", "Barrel1", CFrame.identity, function(shape)
		shape:lathe(
			CFrame.identity,
			P(0.85, -2, 1.17, -2, 1.17, -9.3, 0.85, -9.3),
			12,
			{ color = colors.deep, hollow = true }
		)
		for i = 0, 2 do
			shape:lathe(CFrame.new(0, -5.6 - i * 1.3, 0), P(1, -0.24, 1.2, -0.24, 1.2, 0.24, 1, 0.24), 12, {
				glow = true,
				hollow = true,
			})
		end
		shape:scale(wide)
	end)
	rig:add("Muzzle", "Barrel2", CFrame.new(0, -9.3, 0), function(shape)
		shape:lathe(CFrame.identity, P(0.8, 0.5, 1.2, 0.5, 1.48, 0.2, 1.48, -0.75, 1.3, -1, 0.8, -1), 8, {
			color = colors.steel,
			hollow = true,
			bands = { [3] = colors.iron, [4] = colors.snow, [6] = colors.deep },
		})
		-- Light deep inside the mouth.
		shape:lathe(CFrame.identity, P(0.8, -0.1, 0.8, 0.1), 8, { glow = true })
		shape:scale(wide)
	end)
	-- Four flaps that fold out into a star around the mouth.
	for flap = 1, 4 do
		local around = angles(0, rad(-90 * (flap - 1)), 0)
		rig:add("Flap" .. flap, "Muzzle", around * CFrame.new(0, 0.3, -1.2 * look.thick), function(shape)
			if look.flap then
				look.flap(shape)
				return
			end
			shape:plate(
				CFrame.new(0, -0.6, -0.12),
				P(-0.5, 0.6, 0.5, 0.6, 0.62, -0.5, 0.3, -1.1, -0.3, -1.1, -0.62, -0.5),
				0.26,
				{
					color = colors.orange,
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
end

-- The armour: rows at 45, 135, 225 and 315 degrees, each of three plates (`k` 1 is at the elbow, 3 at the weapon) that
-- overlap like roof tiles; each hinges at its back edge. `draw` gets the frame of the barrel's middle line at the back edge
-- of the plate: the plate reaches from y = 0 to about y = -3.75, 2.6 to 3.5 studs in front of the line (-Z), 40 degrees to
-- each side. It is drawn at the usual size and made as thick as the arm.
function Cannon.plates(
	rig: Rig.Rig,
	look: Look,
	draw: (shape: Shape.Shape, frame: CFrame, row: number, k: number) -> ()
)
	for row = 1, 4 do
		local around = angles(0, rad(-(45 + 90 * (row - 1))), 0)
		for k = 1, 3 do
			local top = 2.9 - (k - 1) * 3.75
			local joint = Cannon.axis(look) * around * CFrame.new(0, top, -2.4 * look.thick)
			rig:add(`Plate{row}{string.sub("ABC", k, k)}`, "ForearmR", joint, function(shape)
				draw(shape, CFrame.new(0, 0, 2.4), row, k)
				shape:scale(v3(look.thick, 1, look.thick))
			end)
		end
	end
end

-- The weapon in front of the tube, cut into quarters that fold away when the barrel comes out. `draw` gets the quarter
-- between -Z (0 degrees) and +X (90 degrees) around the middle line; y = 0 is the collar, the tip points down.
function Cannon.weapon(rig: Rig.Rig, look: Look, draw: (shape: Shape.Shape, quarter: number) -> ())
	for quarter = 1, 4 do
		local around = angles(0, rad(-90 * (quarter - 1)), 0)
		local joint = Cannon.axis(look) * CFrame.new(0, Cannon.FRONT - 0.4, 0) * around
		rig:add("Drill" .. quarter, "ForearmR", joint, function(shape)
			draw(shape, quarter)
		end)
	end
end

return Cannon
