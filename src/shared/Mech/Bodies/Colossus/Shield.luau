--!strict
-- The tower shield on the left shoulder: a bent wall as high as half of the robot. Its outside looks along -X.

local Mech = script.Parent.Parent.Parent
local Palette = require(Mech.Palette).Colossus
local Rig = require(Mech.Rig)
local Shape = require(Mech.Shape)
local Parts = require(script.Parent.Parts)

local P = Shape.P
local v3 = Vector3.new
local angles, rad = CFrame.Angles, math.rad

-- It is a piece of a big pipe: the radius outside, and where its outermost line and its middle are.
local RADIUS = 9
local OUT, MIDDLE = 3, -2.2

return function(rig: Rig.Rig)
	rig:add("Plough", "ShoulderL", CFrame.new(-2.7, 0.2, 0) * angles(0, 0, rad(-4)), function(shape)
		-- 0 degrees is the outermost line; from here on +90 is the front edge.
		local pipe = CFrame.new(RADIUS - OUT, MIDDLE, 0) * angles(0, rad(90), 0)
		-- A place on the outside, looking out.
		local function at(angle: number, y: number, out: number): CFrame
			return pipe * angles(0, rad(-angle), 0) * CFrame.new(0, y, -(RADIUS + out))
		end

		-- The wall, with a brass rim that shows around the panels.
		shape:shell(pipe, -34, 34, 4, {
			{ y = 6.5, r = 8.75, point = 1.2 },
			{ y = 6.2, r = 9, point = 1.2 },
			{ y = -6.4, r = 9, point = -1.6 },
			{ y = -6.7, r = 8.75, point = -1.6 },
		}, 0.6, { color = Palette.orange, bands = { [1] = Palette.rust, [3] = Palette.rust } })
		for _, s in { -1, 1 } do
			local near, far = 5 * s, 30.5 * s
			-- Four panels; the point runs along the edge of the wall, so each half gets its own slant.
			local function panel(top: number, topSlant: number, low: number, lowSlant: number, color: Color3)
				local rings = {}
				for i, slice in
					{
						{ y = top, slant = topSlant, r = 9.1 },
						{ y = top - 0.25, slant = topSlant, r = 9.4 },
						{ y = low + 0.25, slant = lowSlant, r = 9.4 },
						{ y = low, slant = lowSlant, r = 9.1 },
					}
				do
					local ring = {}
					for k = 0, 2 do
						local angle = near + (far - near) * k / 2
						local y = slice.y - slice.slant * k / 2
						ring[k + 1] = v3(math.sin(rad(angle)) * slice.r, y, -math.cos(rad(angle)) * slice.r)
						ring[6 - k] = v3(math.sin(rad(angle)) * 8.8, y, -math.cos(rad(angle)) * 8.8)
					end
					rings[i] = ring
				end
				shape:rings(pipe, rings, {
					color = color,
					bands = { [1] = Palette.navy, [3] = Palette.navy },
				})
			end
			panel(7, 1, 1.05, 0, Parts.GREEN)
			panel(-0.85, 0, -7.3, -1.3, Palette.navy)
			-- The slit to look through, and a mark of light below.
			Parts.bar(shape, at(16 * s, 4.8, 0.42), 1.5, 0.2)
			for i = 0, 1 do
				shape:plate(
					at(17 * s, -3.1 - i * 0.9, 0.42),
					P(-1.3, 0.35 * -s, 1.3, 0.35 * s, 1.3, 0.35 * s - 0.34, -1.3, 0.35 * -s - 0.34),
					0.3,
					{ glow = true }
				)
			end
			for _, y in { 5.9, 1.8, -1.5, -5.9 } do
				Parts.bolts(shape, at(28.5 * s, y - (if y > 4 then 0.7 else 0), 0.4), 0, 0.24, { Vector2.zero })
			end
		end
		-- The brass cross that holds it together.
		shape:shell(pipe, -4.5, 4.5, 2, {
			{ y = 7.2, r = 9.2, point = 0.5 },
			{ y = 6.9, r = 9.75, point = 0.5 },
			{ y = -7.4, r = 9.75, point = -0.5 },
			{ y = -7.8, r = 9.2, point = -0.6 },
		}, 0.9, { color = Palette.orange })
		shape:shell(pipe, -32.5, 32.5, 4, {
			{ y = 0.9, r = 9.2 },
			{ y = 0.65, r = 9.6 },
			{ y = -0.45, r = 9.6 },
			{ y = -0.7, r = 9.2 },
		}, 0.7, { color = Palette.orange })
		-- The boss in the middle: it is a hammer too, if it has to be.
		local boss = at(0, 0.1, 0.5) * angles(rad(-90), 0, 0)
		shape:lathe(boss, P(1.35, -0.3, 2.1, -0.3, 2.1, 0.5, 1.7, 0.9, 1.35, 0.9), 6, {
			color = Palette.steel,
			hollow = true,
			bands = { [4] = Palette.snow, [5] = Palette.deep },
		})
		shape:lathe(boss, P(1.4, 0, 1.4, 0.45), 6, { glow = true })
		shape:lathe(boss, P(0.75, 0.3, 0.75, 0.9, 0, 1.6), 6, { color = Palette.orange })
		-- Behind it: the ribs the arms hold on to.
		for _, y in { 3.3, -3.3 } do
			shape:box(CFrame.new(-1.95, MIDDLE + y, 0), v3(0.6, 0.8, 7), { color = Palette.iron })
		end
	end)
end
