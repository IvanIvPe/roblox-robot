--!strict
-- A fin or a wing with sharp edges all around: thick along its middle, thin at the edges, and a real point at the end.

local Mech = script.Parent.Parent.Parent
local Palette = require(Mech.Palette).Volt
local Shape = require(Mech.Shape)

local v2, v3 = Vector2.new, Vector3.new

export type Options = {
	color: Color3?,
	-- Half of the thickness at the root.
	thick: number,
	-- The dark heart and the light on it: from which station to which one, whole numbers are stations.
	heart: { number }?,
	light: { number }?,
	lightWidth: number?,
	line: number?,
}

-- Every station is { x and y on one edge, x and y on the other edge, share of the thickness }, in the XY plane of `frame`.
-- `tip` is the point at the end.
return function(shape: Shape.Shape, frame: CFrame, stations: { { number } }, tip: Vector2, options: Options)
	local first, last = {}, {}
	local thick = {}
	for i, s in stations do
		first[i], last[i] = v2(s[1], s[2]), v2(s[3], s[4])
		thick[i] = (s[5] or 1) * options.thick
	end
	table.insert(first, tip)
	table.insert(last, tip)
	table.insert(thick, 0.02)

	-- The rings must all turn the same way around the fin, or it would be inside out.
	if (tip - (first[1] + last[1]) / 2):Cross(first[2] - last[2]) < 0 then
		first, last = last, first
	end

	local function at(u: number): (Vector2, Vector2, number)
		local i = math.clamp(math.floor(u), 1, #first - 1)
		local share = u - i
		return first[i]:Lerp(first[i + 1], share),
			last[i]:Lerp(last[i + 1], share),
			math.lerp(thick[i], thick[i + 1], share)
	end
	local function point(p: Vector2, z: number): Vector3
		return v3(p.X, p.Y, z)
	end

	local rings = {}
	for i = 1, #stations do
		local a, b, t = at(i)
		local middle = (a + b) / 2
		rings[i] = { point(a, 0), point(middle, -t), point(b, 0), point(middle, t) }
	end
	table.insert(rings, { point(tip, 0) })
	shape:rings(frame, rings, { color = options.color or Palette.orange, line = options.line })

	-- Something on the middle line that sticks out on both sides and ends in a point.
	local function inlay(range: { number }, ring: (Vector2, Vector2, number) -> { Vector3 }, paint: Shape.Options)
		local list = {}
		local from, to = range[1], range[2]
		local u = from
		while u < to do
			table.insert(list, ring(at(u)))
			u = math.floor(u) + 1
		end
		local a, b = at(to)
		table.insert(list, { point((a + b) / 2, 0) })
		shape:rings(frame, list, paint)
	end
	if options.heart then
		inlay(options.heart, function(a, b, t)
			local middle, half = (a + b) / 2, (a - b) * 0.27
			return {
				point(middle + half, 0.55 * t),
				point(middle + half, -0.55 * t),
				point(middle, -t - 0.05),
				point(middle - half, -0.55 * t),
				point(middle - half, 0.55 * t),
				point(middle, t + 0.05),
			}
		end, { color = Palette.navy, line = 0.05 })
	end
	if options.light then
		local width = options.lightWidth or 0.13
		inlay(options.light, function(a, b, t)
			local middle, half = (a + b) / 2, (a - b).Unit * width
			local z = t + 0.12
			return {
				point(middle + half, z),
				point(middle + half, -z),
				point(middle - half, -z),
				point(middle - half, z),
			}
		end, { glow = true })
	end
end
