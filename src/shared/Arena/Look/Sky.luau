--!strict
-- The sky of a map as a dome that is seen only from inside. The sky of Roblox is either bright or black, and the robots need light
-- and a sky with its own colours at once. Every map says in a Design what its own looks like.

local AssetService = game:GetService("AssetService")

local rgb, v3 = Color3.fromRGB, Vector3.new

-- A MeshPart can't be bigger than 2048 studs.
local RADIUS = 1000
-- Drawing goes in slices of so many seconds.
local WORK = 0.012

export type Planet = {
	-- Degrees: around, as in Kit.ring but mirrored, and up.
	angle: number,
	elevation: number,
	size: number,
	-- How far it is, less than the dome.
	far: number,
	rows: number,
	sides: number,
	-- The colour at x, y on its disc, -1 to 1; `height` is how much it bulges there, 1 in the middle and 0 at the edge.
	color: (x: number, y: number, height: number) -> Color3,
}
export type Design = {
	-- How many pieces around, and the elevations of the rows in degrees, from the lowest to 90.
	around: number,
	rows: { number },
	color: (angle: number, elevation: number) -> Color3,
	-- How many stars, from which elevation on, and between which two colours.
	stars: number,
	lowest: number?,
	dim: Color3?,
	bright: Color3?,
	planets: { Planet },
}

local Sky = {}

-- Between the colours of a list of elevation and colour, smoothly.
function Sky.blend(colors: { { any } }, elevation: number): Color3
	local before = colors[1]
	for _, entry in colors do
		if elevation <= entry[1] then
			local wide = entry[1] - before[1]
			return if wide <= 0 then entry[2] else before[2]:Lerp(entry[2], (elevation - before[1]) / wide)
		end
		before = entry
	end
	return before[2]
end

-- Rows for `Design.rows`: every `step` degrees from `low` to `high`, and then up to the top.
function Sky.rows(low: number, high: number, step: number, ...: number): { number }
	local rows = {}
	for elevation = low, high, step do
		table.insert(rows, elevation)
	end
	for _, elevation in { ... } do
		table.insert(rows, elevation)
	end
	table.insert(rows, 90)
	return rows
end

local function on(angle: number, elevation: number, radius: number): Vector3
	local a, e = math.rad(angle), math.rad(elevation)
	return v3(math.sin(a) * math.cos(e), math.sin(e), math.cos(a) * math.cos(e)) * radius
end

-- The dome around the frame `at`, and its triangles. Yields.
function Sky.build(design: Design, at: CFrame): (MeshPart, number)
	local mesh = AssetService:CreateEditableMesh()
	local count = 0
	local low, high = Vector3.one * math.huge, Vector3.one * -math.huge
	local since = os.clock()
	local function rest()
		if os.clock() - since > WORK then
			task.wait()
			since = os.clock()
		end
	end

	-- A mesh must lie around its own middle, or the part draws it somewhere else. The dome is the biggest thing in it, but a planet may
	-- hang lower.
	local points: { Vector3 }, colors: { Color3 } = {}, {}
	local triangles: { { number } } = {}
	local function point(position: Vector3, color: Color3): number
		table.insert(points, position)
		table.insert(colors, color)
		low, high = low:Min(position), high:Max(position)
		return #points
	end
	-- Every triangle looks at the middle, whatever the order of its corners.
	local function triangle(a: number, b: number, c: number)
		local pa, pb, pc = points[a], points[b], points[c]
		local normal = (pb - pa):Cross(pc - pa)
		if normal.Magnitude > 1e-3 then
			table.insert(triangles, if normal:Dot(pa) > 0 then { a, c, b } else { a, b, c })
		end
	end

	local before: { number }?
	for _, elevation in design.rows do
		local row = {}
		for i = 0, design.around do
			local angle = 360 * i / design.around
			row[i] = point(on(angle, elevation, RADIUS), design.color(angle % 360, elevation))
		end
		if before then
			for i = 0, design.around - 1 do
				triangle(before[i], before[i + 1], row[i + 1])
				triangle(before[i], row[i + 1], row[i])
			end
		end
		before = row
		rest()
	end

	local random = Random.new(5)
	local dim, bright = design.dim or rgb(120, 130, 200), design.bright or rgb(235, 240, 255)
	for _ = 1, design.stars do
		local angle, elevation = random:NextNumber(0, 360), (design.lowest or 12) + 66 * random:NextNumber() ^ 1.3
		local frame = CFrame.lookAt(on(angle, elevation, RADIUS - 30), Vector3.zero)
		local size = random:NextNumber(1, 2.4)
		local color = dim:Lerp(bright, random:NextNumber())
		local a, b = point(frame * v3(0, size, 0), color), point(frame * v3(size, 0, 0), color)
		local c, d = point(frame * v3(0, -size, 0), color), point(frame * v3(-size, 0, 0), color)
		triangle(a, b, c)
		triangle(a, c, d)
	end

	for _, planet in design.planets do
		local frame = CFrame.lookAt(on(planet.angle, planet.elevation, planet.far), Vector3.zero)
		local last: { number }?
		local middle = planet.color(0, 0, 1)
		for i = 0, planet.rows do
			-- Closer together at the edge, where the colours change most.
			local r = math.sin(i / planet.rows * math.pi / 2)
			local row = {}
			for k = 0, planet.sides do
				local a = 2 * math.pi * k / planet.sides
				local x, y = math.cos(a) * r, math.sin(a) * r
				local color = planet.color(x, y, math.sqrt(math.max(1 - r * r, 0)))
				-- Many corners meet in the middle: with colours of their own they would draw a star there.
				row[k] = point(
					frame * v3(-x * planet.size, y * planet.size, 0),
					middle:Lerp(color, math.clamp(r * 3.2, 0, 1))
				)
			end
			if last then
				for k = 0, planet.sides - 1 do
					triangle(last[k], row[k], row[k + 1])
					triangle(last[k], row[k + 1], last[k + 1])
				end
			end
			last = row
			rest()
		end
	end

	local center = (low + high) / 2
	local corners, paints = {}, {}
	for i, position in points do
		corners[i], paints[i] = mesh:AddVertex(position - center), mesh:AddColor(colors[i], 1)
	end
	for _, t in triangles do
		local a, b, c = points[t[1]], points[t[2]], points[t[3]]
		local face = mesh:AddTriangle(corners[t[1]], corners[t[2]], corners[t[3]])
		local id = mesh:AddNormal((b - a):Cross(c - a).Unit)
		mesh:SetFaceNormals(face, { id, id, id })
		mesh:SetFaceColors(face, { paints[t[1]], paints[t[2]], paints[t[3]] })
		count += 1
		rest()
	end

	local result, content = AssetService:CreateDataModelContentAsync(Content.fromObject(mesh))
	assert(result == Enum.CreateContentResult.Success, `mesh content failed: {result}`)
	local part = AssetService:CreateMeshPartAsync(content, {
		CollisionFidelity = Enum.CollisionFidelity.Box,
		RenderFidelity = Enum.RenderFidelity.Precise,
	})
	mesh:Destroy()
	part.Name = "Sky"
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	-- Neon is not lit by anything, so the colours stay as they are written here.
	part.Material = Enum.Material.Neon
	part.Color = Color3.new(1, 1, 1)
	part.CFrame = at * CFrame.new(center)
	return part, count
end

return Sky
