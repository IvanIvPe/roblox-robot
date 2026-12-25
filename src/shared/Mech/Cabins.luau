--!strict
-- What the driver sees around the window when the camera is inside the head: a frame for each robot, the desk with three
-- screens, a control stick and a crack in the glass. Made once on the server, like Templates; client/Cabin puts one of
-- them in front of the camera.
--
-- Drawn as the camera sees it: it stands at the origin and looks along -Z with a field of view of `VIEW` degrees on a
-- screen of `ASPECT`; for other screens everything is made wider or narrower. `frame` and `trim` are drawn in white and
-- take the two armour colours of the paint, `desk` has its own colours and the lights.

local Meshes = require(script.Parent.Meshes)
local Shape = require(script.Parent.Shape)

local P = Shape.P
local rgb, v2, v3 = Color3.fromRGB, Vector2.new, Vector3.new

local Cabins = {}

Cabins.FOLDER = "MechCabins"
Cabins.VIEW, Cabins.ASPECT = 78, 16 / 9
-- Where the sticks stand, for the right one.
Cabins.STICK = v3(4.35, -3.5, -3.55)

local WHITE, GREY = Color3.new(1, 1, 1), rgb(206, 206, 214)
local DARK, DARKER, STEEL = rgb(34, 39, 56), rgb(18, 21, 32), rgb(110, 118, 136)
local LINE = 0.035
-- The window lies at this depth. From its edge the frame comes towards the driver: a step, then a wide slope.
local GLASS, STEP, SLOPE, OUTER = -5, 1.06, 1.875, 2.3

local function sloped(p: Vector2, s: number, lift: number): Vector3
	return v3(p.X * s, p.Y * s, GLASS + 0.4 + SLOPE * (s - STEP) + lift)
end

-- A raised plate on the slope between two corners of the window: from `s0` to `s1` away from the glass (1.06 to 1.8) and
-- from `t0` to `t1` along the edge.
local function slab(
	shape: Shape.Shape,
	a: Vector2,
	b: Vector2,
	s0: number,
	s1: number,
	t0: number,
	t1: number,
	height: number,
	options: Shape.Options
)
	local function ring(inS: number, inT: number, lift: number): { Vector3 }
		local from, to = a:Lerp(b, t0 + inT), a:Lerp(b, t1 - inT)
		return {
			sloped(from, s0 + inS, lift),
			sloped(to, s0 + inS, lift),
			sloped(to, s1 - inS, lift),
			sloped(from, s1 - inS, lift),
		}
	end
	shape:rings(CFrame.identity, { ring(0, 0, -0.03), ring(0.015, 0.02, height) }, options)
end

-- The frame around a window: a beam along each edge, joined at the corners.
local function around(shape: Shape.Shape, window: { Vector2 })
	local function section(p: Vector2): { Vector3 }
		return {
			v3(p.X, p.Y, GLASS),
			sloped(p, STEP, 0),
			sloped(p, OUTER, 0),
			v3(p.X * OUTER, p.Y * OUTER, GLASS - 0.4),
			v3(p.X, p.Y, GLASS - 0.4),
		}
	end
	for i, p in window do
		shape:rings(CFrame.identity, { section(p), section(window[i % #window + 1]) }, { color = GREY, line = LINE })
	end
end

type Drawing = { frame: Shape.Shape, trim: Shape.Shape, desk: Shape.Shape }
type Design = { window: { Vector2 }, draw: (d: Drawing, w: { Vector2 }) -> () }

local TRIM: Shape.Options = { color = WHITE, line = LINE }
local METAL: Shape.Options = { color = STEEL, line = LINE }
local GLOW: Shape.Options = { glow = true }

-- A spike in the plane of the window, from the middle of its foot to its tip.
local function spike(shape: Shape.Shape, foot: Vector2, tip: Vector2, width: number, options: Shape.Options)
	local side = (tip - foot).Unit
	side = v2(-side.Y, side.X) * width / 2
	local a, b = foot + side, foot - side
	shape:rings(CFrame.identity, {
		{ v3(a.X, a.Y, GLASS + 0.05), v3(b.X, b.Y, GLASS + 0.05), v3(tip.X, tip.Y, GLASS + 0.12) },
		{ v3(foot.X, foot.Y, GLASS + 0.55) },
	}, options)
end

local designs: { [string]: Design } = {
	-- A hard visor with splinters of armour over the eyes.
	Frost = {
		window = P(6.7, 0.3, 5.5, 3.2, 1.6, 3.55, -1.6, 3.55, -5.5, 3.2, -6.7, 0.3, -5.6, -2.7, 5.6, -2.7),
		draw = function(d, w)
			for _, edge in { { w[1], w[2] }, { w[6], w[5] } } do
				local a, b = edge[1], edge[2]
				slab(d.trim, a, b, 1.13, 1.5, 0.1, 0.92, 0.14, TRIM)
				slab(d.desk, a, b, 1.075, 1.11, 0.2, 0.85, 0.05, GLOW)
			end
			for _, edge in { { w[2], w[3] }, { w[5], w[4] } } do
				slab(d.trim, edge[1], edge[2], 1.1, 1.4, 0.06, 0.8, 0.14, TRIM)
			end
			for _, way in { -1, 1 } do
				slab(d.trim, v2(way * 5.6, -2.7), v2(way * 6.7, 0.3), 1.13, 1.5, 0.3, 0.9, 0.14, TRIM)
				spike(d.trim, v2(way * 5.6, 3.25), v2(way * 4.1, 2.45), 0.8, TRIM)
				spike(d.trim, v2(way * 6.15, 1.8), v2(way * 5.35, 1.2), 0.7, TRIM)
			end
		end,
	},
	-- It looks out of a mouth: teeth above and below, and glowing veins.
	Magma = {
		window = P(6.7, 1.9, 4.4, 3.5, 0, 3.1, -4.4, 3.5, -6.7, 1.9, -6.5, -1, -4.8, -2.7, 4.8, -2.7, 6.5, -1),
		draw = function(d, w)
			for _, way in { -1, 1 } do
				for _, tooth in { { 5.2, 3.05, 4.95, 2.05 }, { 3.6, 3.5, 3.45, 2.75 }, { 2.2, 3.4, 2.1, 2.85 } } do
					spike(d.desk, v2(way * tooth[1], tooth[2]), v2(way * tooth[3], tooth[4]), 0.7, METAL)
				end
				spike(d.desk, v2(way * 5.75, -1.8), v2(way * 5.2, -0.7), 0.75, METAL)
				slab(d.trim, v2(way * 6.5, -1), v2(way * 6.7, 1.9), 1.12, 1.45, 0.08, 0.45, 0.16, TRIM)
				slab(d.trim, v2(way * 6.5, -1), v2(way * 6.7, 1.9), 1.12, 1.45, 0.55, 0.95, 0.16, TRIM)
				slab(d.trim, v2(way * 6.7, 1.9), v2(way * 4.4, 3.5), 1.1, 1.45, 0.1, 0.9, 0.16, TRIM)
				-- The veins run in the gaps between the plates.
				slab(d.desk, v2(way * 6.5, -1), v2(way * 6.7, 1.9), 1.08, 1.5, 0.475, 0.525, 0.06, GLOW)
				slab(d.desk, v2(way * 6.7, 1.9), v2(way * 4.4, 3.5), 1.07, 1.085, 0.05, 0.9, 0.05, GLOW)
			end
			slab(d.trim, w[2], w[3], 1.1, 1.4, 0.05, 0.85, 0.16, TRIM)
			slab(d.trim, w[4], w[3], 1.1, 1.4, 0.05, 0.85, 0.16, TRIM)
		end,
	},
	-- The eyes of an insect: a pointed window, blades across its corners, long thin lights.
	Volt = {
		window = P(7.1, 1.5, 3.4, 3.6, 0, 2.9, -3.4, 3.6, -7.1, 1.5, -5.4, -2.7, 5.4, -2.7),
		draw = function(d, w)
			for _, way in { -1, 1 } do
				local top, corner, low = v2(way * 3.4, 3.6), v2(way * 7.1, 1.5), v2(way * 5.4, -2.7)
				slab(d.trim, corner, top, 1.1, 1.24, 0.02, 0.96, 0.12, TRIM)
				slab(d.trim, low, corner, 1.1, 1.24, 0.02, 0.96, 0.12, TRIM)
				slab(d.desk, corner, top, 1.27, 1.3, 0.05, 0.9, 0.05, GLOW)
				slab(d.desk, low, corner, 1.27, 1.3, 0.2, 0.95, 0.05, GLOW)
				spike(d.trim, v2(way * 6.6, 1.95), v2(way * 4, 2.55), 0.34, TRIM)
				spike(d.trim, v2(way * 6.5, 0.3), v2(way * 5.3, 1.35), 0.34, TRIM)
			end
			spike(d.trim, v2(0, 2.95), v2(0, 2.2), 0.7, TRIM)
			slab(d.trim, w[2], w[3], 1.1, 1.2, 0.05, 0.9, 0.12, TRIM)
			slab(d.trim, w[4], w[3], 1.1, 1.2, 0.05, 0.9, 0.12, TRIM)
		end,
	},
	-- A slit in thick armour with big bolts.
	Colossus = {
		window = P(6.35, 2.2, 5.6, 2.95, -5.6, 2.95, -6.35, 2.2, -6.35, -2.7, 6.35, -2.7),
		draw = function(d, w)
			for _, way in { -1, 1 } do
				local top, low = v2(way * 6.35, 2.2), v2(way * 6.35, -2.7)
				slab(d.trim, low, top, 1.1, 1.5, 0.3, 0.62, 0.2, TRIM)
				slab(d.trim, low, top, 1.1, 1.5, 0.67, 0.97, 0.2, TRIM)
				slab(d.desk, low, top, 1.07, 1.09, 0.35, 0.92, 0.05, GLOW)
				-- Stumps of the bars that once stood in the slit.
				spike(d.desk, v2(way * 2.5, 3), v2(way * 2.5, 2.35), 0.9, METAL)
			end
			slab(d.trim, w[2], w[3], 1.09, 1.4, 0.03, 0.32, 0.2, TRIM)
			slab(d.trim, w[2], w[3], 1.09, 1.4, 0.34, 0.66, 0.2, TRIM)
			slab(d.trim, w[2], w[3], 1.09, 1.4, 0.68, 0.97, 0.2, TRIM)
			for _, bolt in
				{
					{ 6.35, 1.9, 1.17 },
					{ 6.35, 0.95, 1.17 },
					{ 6.35, 0, 1.17 },
					{ 6.35, -0.9, 1.17 },
					{ 4.7, 2.95, 1.16 },
					{ 2.5, 2.95, 1.16 },
				}
			do
				for _, way in { -1, 1 } do
					local at = sloped(v2(way * bolt[1], bolt[2]), bolt[3], 0.22)
					d.desk:lathe(Shape.along(at, -at), P(0.15, -0.05, 0.15, 0.06, 0.08, 0.12, 0, 0.12), 6, METAL)
				end
			end
		end,
	},
}

-- The desk bends towards the driver: at these distances from the middle by so much.
local BENDS = { { x = 1.5, z = 0 }, { x = 4.2, z = 0.5 }, { x = 8.5, z = 2.2 } }
-- The surface with the screens: its upper and its lower edge.
local HIGH, LOW = v3(0, -2.15, -4.75), v3(0, -3.2, -4.15)

local function desk(shape: Shape.Shape)
	local function section(x: number, z: number): { Vector3 }
		return {
			v3(x, -2.3, -5.4 + z),
			v3(x, -2.12, -4.9 + z),
			v3(x, HIGH.Y, HIGH.Z + z),
			v3(x, LOW.Y, LOW.Z + z),
			v3(x, -5, -3.8 + z),
			v3(x, -5, -5.4 + z),
		}
	end
	local rings = {}
	for i = #BENDS, 1, -1 do
		table.insert(rings, section(-BENDS[i].x, BENDS[i].z))
	end
	for _, bend in BENDS do
		table.insert(rings, section(bend.x, bend.z))
	end
	shape:rings(CFrame.identity, rings, { color = DARK, line = LINE })
	-- Ribs between the screens.
	shape:both(function(side)
		for i, x in { 1.5, 4.2 } do
			local z = BENDS[i].z
			side:rings(CFrame.identity, {
				{
					HIGH + v3(x - 0.09, 0.02, z),
					HIGH + v3(x + 0.09, 0.02, z),
					LOW + v3(x + 0.09, 0, z),
					LOW + v3(x - 0.09, 0, z),
				},
				{
					HIGH + v3(x - 0.05, 0.1, z + 0.1),
					HIGH + v3(x + 0.05, 0.1, z + 0.1),
					LOW + v3(x + 0.05, 0.08, z + 0.1),
					LOW + v3(x - 0.05, 0.08, z + 0.1),
				},
			}, { color = STEEL, line = LINE })
		end
	end)
end

-- Screen `i` (-1 left, 0 middle, 1 right) in the frame of the camera, its front towards the driver, and its size.
-- `wide` is how much wider than drawn the cabin is.
function Cabins.screen(i: number, wide: number): (CFrame, Vector2)
	local from = if i == 0 then v3(-BENDS[1].x, 0, 0) else v3(BENDS[1].x * i, 0, BENDS[1].z)
	local to = if i == 0 then v3(BENDS[1].x, 0, 0) else v3(BENDS[2].x * i, 0, BENDS[2].z)
	if i == -1 then
		from, to = to, from
	end
	local across = (to - from) * v3(wide, 1, 1)
	local down = LOW - HIGH
	local right = across.Unit
	local up = -down.Unit
	local front = right:Cross(up).Unit
	up = front:Cross(right)
	local middle = (from + to) / 2 * v3(wide, 1, 1) + HIGH + down * 0.43 + front * 0.04
	return CFrame.fromMatrix(middle, -right, up), v2(across.Magnitude - 0.36, down.Magnitude * 0.68)
end

local function stick(shape: Shape.Shape)
	-- The foot is at the origin; it leans around it.
	shape:lathe(CFrame.identity, P(0.55, -0.6, 0.55, 0, 0.36, 0.16, 0, 0.16), 8, { color = DARKER, line = LINE })
	shape:lathe(CFrame.identity, P(0.13, 0.1, 0.11, 0.62), 6, { color = STEEL, line = LINE })
	shape:loft(CFrame.new(0, 0.6, 0) * CFrame.Angles(math.rad(-10), 0, 0), {
		{ y = 0, w = 0.36, d = 0.42 },
		{ y = 0.16, w = 0.46, d = 0.54 },
		{ y = 0.62, w = 0.38, d = 0.46 },
		{ y = 0.88, w = 0.5, d = 0.62 },
		{ y = 1.04, w = 0.34, d = 0.44 },
	}, { color = DARK, line = LINE })
	shape:lathe(CFrame.new(0, 1.62, 0.12) * CFrame.Angles(math.rad(12), 0, 0), P(0.12, 0, 0.12, 0.1, 0, 0.13), 8, GLOW)
end

-- Rays that run out from one hit on the glass, in the plane of the glass, about 1 long.
local function crack(shape: Shape.Shape)
	local random = Random.new(7)
	for i = 1, 9 do
		local angle = i / 9 * 2 * math.pi + random:NextNumber(-0.25, 0.25)
		local length = random:NextNumber(0.45, 1.1)
		local path, sizes = {}, {}
		for k = 0, 4 do
			local t = k / 4
			local bent = angle + random:NextNumber(-0.22, 0.22) * math.min(k, 1)
			path[k + 1] = v3(math.cos(bent), math.sin(bent), 0) * (0.04 + t * length)
			sizes[k + 1] = if k == 4 then Vector2.zero else v2(0.02 * (1 - t) + 0.006, 0.006)
		end
		shape:tube(CFrame.identity, path, sizes, Vector3.zAxis, GLOW)
	end
end

-- Puts the parts of a shape into `model`, each named `name` and its kind, with the attribute `Center`.
local function add(model: Model, name: string, shape: Shape.Shape)
	for _, entry in (Meshes.build(shape, WHITE)) do
		local part = entry.part
		part.Name = `{name}_{entry.kind}`
		part.Anchored = true
		part.CastShadow = false
		part:SetAttribute("Center", entry.center)
		part.Parent = model
	end
end

-- A folder with one Model for each robot, and `Stick` and `Crack`. Yields.
function Cabins.build(): Folder
	local folder = Instance.new("Folder")
	folder.Name = Cabins.FOLDER
	local function model(name: string): Model
		local new = Instance.new("Model")
		new.Name = name
		return new
	end
	for id, design in designs do
		local drawing = { frame = Shape.new(), trim = Shape.new(), desk = Shape.new() }
		around(drawing.frame, design.window)
		design.draw(drawing, design.window)
		desk(drawing.desk)
		local cabin = model(id)
		for name, shape in drawing :: { [string]: Shape.Shape } do
			add(cabin, name, shape)
		end
		cabin.Parent = folder
	end
	for name, draw in { Stick = stick, Crack = crack } :: { [string]: (Shape.Shape) -> () } do
		local shape = Shape.new()
		draw(shape)
		local one = model(name)
		add(one, "part", shape)
		one.Parent = folder
	end
	return folder
end

return Cabins
