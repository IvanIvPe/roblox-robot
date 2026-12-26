--!strict
-- The leaderboards on the wall: two of them, opposite of each other, the first one near the place where players come in.
-- The boards themselves are plain Parts, because a SurfaceGui goes on them (client/Arena/Board).

local Kit = require(script.Parent.Kit)
local Shape = require(script.Parent.Parent.Parent.Mech.Shape)
local Plan = require(script.Parent.Parent.Plan)

local P, v2, v3 = Shape.P, Vector2.new, Vector3.new
local IN = Vector3.new(0, 0, -1)

local Boards = {}

Boards.ANGLES = { 120, 300 }
Boards.SIZE = v2(27, 12)
-- In the ring frame: in front of the plates of the wall, between two posts.
local PLACE = CFrame.new(0, 8.4, Plan.WALL - 0.6)
local W, H = Boards.SIZE.X / 2, Boards.SIZE.Y / 2

local function frame(shape: Shape.Shape)
	-- The housing, back to the wall, and slanted plates in the corners.
	Kit.block(
		shape,
		PLACE * CFrame.new(0, 0, 1.1),
		v3(2 * W + 1.6, 2 * H + 1.6, 1.8),
		{ color = Kit.DARK, line = 0.14 }
	)
	for _, x in { -1, 1 } do
		for _, y in { -1, 1 } do
			shape:plate(
				PLACE * CFrame.new(x * (W - 0.6), y * (H - 0.6), 0.1),
				P(
					x * -3.4,
					y * 1.7,
					x * 1.1,
					y * 1.7,
					x * 1.7,
					y * 1.1,
					x * 1.7,
					y * -3.4,
					x * 0.9,
					y * -2.8,
					x * 0.9,
					y * 0.9,
					x * -2.8,
					y * 0.9
				),
				0.6,
				{ color = Kit.PLATE, edge = Kit.PALE, bevel = 0.16, line = 0 }
			)
		end
	end
end

local function light(shape: Shape.Shape)
	for _, y in { -H - 0.45, H + 0.45 } do
		Kit.line(shape, PLACE * v3(-W + 4, y, 0.12), PLACE * v3(W - 4, y, 0.12), 0.35, IN)
	end
end

-- One board in the ring frame at `angle` degrees.
function Boards.part(at: CFrame, angle: number): Part
	local part = Instance.new("Part")
	part.Name = "Board"
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	part.Material = Enum.Material.SmoothPlastic
	part.Color = Color3.fromRGB(8, 10, 20)
	part.Size = v3(Boards.SIZE.X, Boards.SIZE.Y, 0.4)
	part.CFrame = at * Kit.ring(angle) * PLACE * CFrame.new(0, 0, 0.18)
	return part
end

Boards.items = {
	{ folder = "Boards", name = "BoardFrame", draw = frame, angles = Boards.ANGLES, tinted = true },
	{ folder = "Boards", name = "BoardLight", draw = light, angles = Boards.ANGLES, team = true },
} :: { Kit.Item }

return Boards
