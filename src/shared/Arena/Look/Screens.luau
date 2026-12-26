--!strict
-- The frames of the four big screens above the last rows. The screens themselves are plain Parts, because a SurfaceGui
-- goes on them.

local Kit = require(script.Parent.Kit)
local Shape = require(script.Parent.Parent.Parent.Mech.Shape)

local P, v2, v3 = Shape.P, Vector2.new, Vector3.new
local IN = Vector3.new(0, 0, -1)

local Screens = {}

Screens.ANGLES = { 45, 135, 225, 315 }
Screens.SIZE = v2(70, 30)
-- In the ring frame, leaning over the rows so that it looks down at the fight.
local PLACE = CFrame.new(0, 78, 217) * CFrame.Angles(math.rad(-15), 0, 0)

local W, H = Screens.SIZE.X / 2, Screens.SIZE.Y / 2

local function frame(shape: Shape.Shape)
	-- The housing behind it.
	shape:rings(PLACE, {
		{
			v3(-W - 3, -H + 1, -0.2),
			v3(-W + 1, -H - 3, -0.2),
			v3(W - 1, -H - 3, -0.2),
			v3(W + 3, -H + 1, -0.2),
			v3(W + 3, H - 1, -0.2),
			v3(W - 1, H + 3, -0.2),
			v3(-W + 1, H + 3, -0.2),
			v3(-W - 3, H - 1, -0.2),
		},
		{
			v3(-W + 6, -H + 7, 7),
			v3(-W + 8, -H + 5, 7),
			v3(W - 8, -H + 5, 7),
			v3(W - 6, -H + 7, 7),
			v3(W - 6, H - 7, 7),
			v3(W - 8, H - 5, 7),
			v3(-W + 8, H - 5, 7),
			v3(-W + 6, H - 7, 7),
		},
	}, { color = Kit.DARK, line = 0, bands = { [0] = Kit.STEEL } })
	-- Clamps in the corners and a brow above.
	for _, x in { -1, 1 } do
		for _, y in { -1, 1 } do
			shape:plate(
				PLACE * CFrame.new(x * (W - 2), y * (H - 2), -0.9),
				P(
					x * -7,
					y * 5.2,
					x * 3,
					y * 5.2,
					x * 5.2,
					y * 3,
					x * 5.2,
					y * -7,
					x * 2.4,
					y * -5.5,
					x * 2.4,
					y * 2.4,
					x * -5.5,
					y * 2.4
				),
				1.6,
				{ color = Kit.PLATE, edge = Kit.PALE, bevel = 0.4, line = 0 }
			)
		end
		-- Two arms down to the stands, behind the lower edge.
		Kit.block(
			shape,
			CFrame.new(x * 21, 42, 225.5) * CFrame.Angles(math.rad(-3), 0, math.rad(x * 9)),
			v3(5, 42, 6),
			{ color = Kit.STEEL, line = 0 }
		)
	end
	shape:plate(PLACE * CFrame.new(0, H + 2, -0.9), P(-13, 1.6, 13, 1.6, 10, -1.7, -10, -1.7), 1.6, {
		color = Kit.PLATE,
		edge = Kit.PALE,
		bevel = 0.4,
		line = 0,
	})
end

local function frameLight(shape: Shape.Shape)
	local toward = PLACE:VectorToWorldSpace(IN)
	local function line(x1: number, y1: number, x2: number, y2: number, width: number)
		Kit.line(shape, PLACE * v3(x1, y1, -0.45), PLACE * v3(x2, y2, -0.45), width, toward)
	end
	line(-W + 9, -H - 1.4, W - 9, -H - 1.4, 1)
	line(-W + 9, H + 1.4, -14.5, H + 1.4, 1)
	line(14.5, H + 1.4, W - 9, H + 1.4, 1)
	line(-W - 1.4, -H + 9, -W - 1.4, H - 9, 1)
	line(W + 1.4, -H + 9, W + 1.4, H - 9, 1)
end

-- One screen in the ring frame at `angle` degrees.
function Screens.part(at: CFrame, angle: number): Part
	local part = Instance.new("Part")
	part.Name = "Screen"
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	part.Material = Enum.Material.SmoothPlastic
	part.Color = Color3.fromRGB(8, 10, 20)
	part.Size = v3(Screens.SIZE.X, Screens.SIZE.Y, 1)
	part.CFrame = at * Kit.ring(angle) * PLACE
	part:SetAttribute("Angle", math.atan2(math.sin(math.rad(angle)), math.cos(math.rad(angle))))
	return part
end

Screens.items = {
	{ folder = "Screens", name = "Frame", draw = frame, angles = Screens.ANGLES, tinted = true },
	{ folder = "Screens", name = "FrameLight", draw = frameLight, angles = Screens.ANGLES, team = true },
} :: { Kit.Item }

return Screens
