--!strict
-- Turns a Shape into MeshParts: the painted armour, its glowing strips and the dark line around it.
-- Nothing is uploaded: the meshes are made in memory each time.

local AssetService = game:GetService("AssetService")

local Palette = require(script.Parent.Palette)
local Shape = require(script.Parent.Shape)
local Themes = require(script.Parent.Themes)

local Meshes = {}

-- Snow in the shade is blue, not grey.
local SNOW_TOP, SNOW_SIDE, SNOW_UNDER =
	Color3.fromRGB(250, 253, 255), Color3.fromRGB(214, 230, 247), Color3.fromRGB(163, 198, 234)

-- Light painted into the armour in three steps, like a cartoon, on top of the real light.
local function shade(color: Color3, normal: Vector3, theme: Themes.Theme): Color3
	if color == Palette.snow then
		return if normal.Y > 0.45 then SNOW_TOP elseif normal.Y > -0.35 then SNOW_SIDE else SNOW_UNDER
	end
	color = if theme.paint then theme.paint(color) else color
	local k = if normal.Y > 0.3 then 1.14 elseif normal.Y > -0.18 then 0.98 else 0.66
	return Color3.new(math.min(color.R * k, 1), math.min(color.G * k, 1), math.min(color.B * k, 1))
end

-- Pushes every corner out along the faces that meet there, so that the line is about equally wide everywhere.
local function grown(solid: Shape.Solid): { Vector3 }
	local normals: { { Vector3 } } = {}
	for i in solid.points do
		normals[i] = {}
	end
	for _, t in solid.triangles do
		local a, b, c = solid.points[t.a], solid.points[t.b], solid.points[t.c]
		local normal = (b - a):Cross(c - a).Unit
		for _, corner in { t.a, t.b, t.c } do
			local known = false
			for _, other in normals[corner] do
				if other:Dot(normal) > 0.995 then
					known = true
					break
				end
			end
			if not known then
				table.insert(normals[corner], normal)
			end
		end
	end

	local result = {}
	for i, p in solid.points do
		local sum = Vector3.zero
		for _, normal in normals[i] do
			sum += normal
		end
		if sum.Magnitude < 1e-4 then
			result[i] = p
			continue
		end
		local direction = sum.Unit
		local least = 1
		for _, normal in normals[i] do
			least = math.min(least, direction:Dot(normal))
		end
		result[i] = p + direction * (solid.line / math.max(least, 0.45))
	end
	return result
end

local function middle(list: { { Vector3 } }): Vector3
	local low, high = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, points in list do
		for _, p in points do
			low, high = low:Min(p), high:Max(p)
		end
	end
	return (low + high) / 2
end

type Kind = "paint" | "glow" | "line"

local function make(solids: { Shape.Solid }, kind: Kind, theme: Themes.Theme): (MeshPart, Vector3, number)
	local corners = {}
	for i, solid in solids do
		corners[i] = if kind == "line" then grown(solid) else solid.points
	end
	local center = middle(corners)

	local mesh = AssetService:CreateEditableMesh()
	local colors: { [Color3]: number } = {}
	local count = 0
	for i, solid in solids do
		local ids = {}
		for k, p in corners[i] do
			ids[k] = mesh:AddVertex(p - center)
		end
		for _, t in solid.triangles do
			local b, c = t.b, t.c
			if kind == "line" then
				b, c = c, b
			end
			local pa, pb, pc = corners[i][t.a], corners[i][b], corners[i][c]
			local cross = (pb - pa):Cross(pc - pa)
			if cross.Magnitude < 1e-7 then
				continue
			end
			local normal = cross.Unit
			local face = mesh:AddTriangle(ids[t.a], ids[b], ids[c])
			local normalId = mesh:AddNormal(normal)
			mesh:SetFaceNormals(face, { normalId, normalId, normalId })
			local color = if kind == "paint" then shade(t.color, normal, theme) else Color3.new(1, 1, 1)
			local colorId = colors[color]
			if not colorId then
				colorId = mesh:AddColor(color, 1)
				colors[color] = colorId
			end
			mesh:SetFaceColors(face, { colorId, colorId, colorId })
			count += 1
		end
	end

	-- A finished mesh doesn't change any more: as fixed content it takes far less memory, and the server can send it.
	local result, content = AssetService:CreateDataModelContentAsync(Content.fromObject(mesh))
	assert(result == Enum.CreateContentResult.Success, `mesh content failed: {result}`)
	local part = AssetService:CreateMeshPartAsync(content, {
		CollisionFidelity = Enum.CollisionFidelity.Box,
		RenderFidelity = Enum.RenderFidelity.Precise,
	})
	mesh:Destroy()

	part.Material = Enum.Material.SmoothPlastic
	part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
	part.Massless = true
	if kind == "glow" then
		part.Material = Enum.Material.Neon
		part.Color = theme.glow
		part.CastShadow = false
	elseif kind == "line" then
		part.Color = Palette.line
		part.CastShadow = false
	else
		part.Color = Color3.new(1, 1, 1)
	end
	return part, center, count
end

export type Part = { part: MeshPart, center: Vector3, kind: string, count: number }

-- The parts of one piece. `center` is where the middle of the part lies in the frame of the piece. `twin` are the parts of
-- the same piece in another theme: their lights and dark lines have the same shape, so those meshes are used again.
function Meshes.build(shape: Shape.Shape, theme: Themes.Theme?, twin: { Part }?): ({ Part }, number)
	local colors = theme or Themes.Frost
	local parts: { Part } = {}
	local triangles = 0
	local function add(solids: { Shape.Solid }, kind: Kind)
		if #solids == 0 then
			return
		end
		if kind ~= "paint" and twin then
			for _, entry in twin do
				if entry.kind == kind then
					local part = entry.part:Clone()
					part:ClearAllChildren()
					part.Color = if kind == "glow" then colors.glow else part.Color
					table.insert(parts, { part = part, center = entry.center, kind = kind, count = entry.count })
					triangles += entry.count
					return
				end
			end
		end
		local part, center, count = make(solids, kind, colors)
		table.insert(parts, { part = part, center = center, kind = kind, count = count })
		triangles += count
	end

	add(shape.paint, "paint")
	add(shape.glow, "glow")
	local lined = {}
	for _, solid in shape.paint do
		if solid.line > 0 then
			table.insert(lined, solid)
		end
	end
	add(lined, "line")
	return parts, triangles
end

return Meshes
