--!strict
-- The evening sky as a dome that is seen only from inside: a violet glow behind the city that fades into deep blue, stars and
-- two planets. The sky of Roblox is either bright or black, and the robots need light and a dark sky at once.

local AssetService = game:GetService("AssetService")

local rgb, v3 = Color3.fromRGB, Vector3.new

-- A MeshPart can't be bigger than 2048 studs.
local RADIUS = 1000
local AROUND = 36
-- Elevation in degrees and the colour there; in between it changes smoothly.
local COLORS = {
	{ -4, rgb(84, 62, 112) },
	{ 5, rgb(92, 66, 122) },
	{ 11, rgb(66, 54, 108) },
	{ 20, rgb(42, 42, 88) },
	{ 34, rgb(25, 29, 64) },
	{ 55, rgb(16, 19, 44) },
	{ 90, rgb(10, 12, 30) },
}
local STARS = 170

local function on(angle: number, elevation: number, radius: number): Vector3
	local a, e = math.rad(angle), math.rad(elevation)
	return v3(math.sin(a) * math.cos(e), math.sin(e), math.cos(a) * math.cos(e)) * radius
end

-- The dome around the frame `at`. Yields.
return function(at: CFrame): (MeshPart, number)
	local mesh = AssetService:CreateEditableMesh()
	local count = 0
	-- A mesh must lie around its own middle, or the part draws it somewhere else.
	local center = (on(0, 90, RADIUS) + v3(0, on(0, COLORS[1][1] :: number, RADIUS).Y, 0)) / 2

	-- Every triangle looks at the middle, whatever the order of its corners.
	local function triangle(points: { Vector3 }, colors: { Color3 })
		local a, b, c = points[1], points[2], points[3]
		local normal = (b - a):Cross(c - a)
		if normal.Magnitude < 1e-4 then
			return
		end
		if normal:Dot(a) > 0 then
			points, colors = { a, c, b }, { colors[1], colors[3], colors[2] }
			normal = -normal
		end
		local corners, paints = {}, {}
		for i, p in points do
			corners[i], paints[i] = mesh:AddVertex(p - center), mesh:AddColor(colors[i], 1)
		end
		local face = mesh:AddTriangle(corners[1], corners[2], corners[3])
		local id = mesh:AddNormal(normal.Unit)
		mesh:SetFaceNormals(face, { id, id, id })
		mesh:SetFaceColors(face, paints)
		count += 1
	end

	for band = 1, #COLORS - 1 do
		local e1, c1 = COLORS[band][1] :: number, COLORS[band][2] :: Color3
		local e2, c2 = COLORS[band + 1][1] :: number, COLORS[band + 1][2] :: Color3
		for i = 0, AROUND - 1 do
			local a1, a2 = 360 * i / AROUND, 360 * (i + 1) / AROUND
			local p1, p2 = on(a1, e1, RADIUS), on(a2, e1, RADIUS)
			local p3, p4 = on(a2, e2, RADIUS), on(a1, e2, RADIUS)
			triangle({ p1, p2, p3 }, { c1, c1, c2 })
			triangle({ p1, p3, p4 }, { c1, c2, c2 })
		end
	end

	local random = Random.new(5)
	for _ = 1, STARS do
		local angle, elevation = random:NextNumber(0, 360), 12 + 66 * random:NextNumber() ^ 1.3
		local frame = CFrame.lookAt(on(angle, elevation, RADIUS - 30), Vector3.zero)
		local size = random:NextNumber(1, 2.4)
		local color = rgb(120, 130, 200):Lerp(rgb(235, 240, 255), random:NextNumber())
		local corners = {
			frame * v3(0, size, 0),
			frame * v3(size, 0, 0),
			frame * v3(0, -size, 0),
			frame * v3(-size, 0, 0),
		}
		triangle({ corners[1], corners[2], corners[3] }, { color, color, color })
		triangle({ corners[1], corners[3], corners[4] }, { color, color, color })
	end

	-- A planet: a disc, lit from one side.
	local function planet(angle: number, elevation: number, size: number, lit: Color3, dark: Color3)
		local frame = CFrame.lookAt(on(angle, elevation, RADIUS - 60), Vector3.zero) * CFrame.Angles(0, 0, 0.6)
		local rows, sides = 5, 28
		local function point(row: number, k: number): (Vector3, Color3)
			local a = 2 * math.pi * k / sides
			local r = row / rows
			local x, y = math.cos(a) * r, math.sin(a) * r
			local light = math.clamp((x * 0.95 + math.sqrt(math.max(1 - r * r, 0)) * 0.25) * 1.1, 0, 1)
			return frame * v3(x * size, y * size, 0), dark:Lerp(lit, light)
		end
		for row = 1, rows do
			for k = 0, sides - 1 do
				local p1, c1 = point(row - 1, k)
				local p2, c2 = point(row, k)
				local p3, c3 = point(row, k + 1)
				local p4, c4 = point(row - 1, k + 1)
				triangle({ p1, p2, p3 }, { c1, c2, c3 })
				triangle({ p1, p3, p4 }, { c1, c3, c4 })
			end
		end
	end
	planet(64, 27, 96, rgb(196, 150, 232), rgb(30, 26, 88))
	planet(-112, 31, 52, rgb(140, 176, 236), rgb(22, 24, 78))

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
