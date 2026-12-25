--!strict
-- The place of the driver: a prompt at the feet of the mech, one driver at a time. The character of the driver waits
-- invisible above the mech, so that its name floats there, and gets out in front of it. `put` moves it to another mech.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Robots = require(ReplicatedStorage:WaitForChild("Shared").Mech.Robots)

local Cockpit = {}
Cockpit.__index = Cockpit

local FLAT = Vector3.new(1, 0, 1)
local REACH = 22
-- The prompt is checked by the client; here with some room for lag.
local FARTHEST = REACH + 14
local ABOVE = 44
local OUT = 15

-- Where the mech comes to stand without a driver, and what moves a place beside it out of walls and covers.
type Rest = () -> (CFrame, (place: Vector3) -> Vector3)
type Data = {
	model: Model?,
	size: number,
	seat: Part,
	prompt: ProximityPrompt,
	driver: Player?,
	restore: { () -> () },
	rest: Rest,
	entered: (player: Player) -> (),
	left: () -> (),
}
export type Cockpit = typeof(setmetatable({} :: Data, Cockpit))

-- `entered` and `left` are called after the driver has changed.
function Cockpit.new(rest: Rest, entered: (player: Player) -> (), left: () -> ()): Cockpit
	local seat = Instance.new("Part")
	seat.Name = "Seat"
	seat.Anchored = true
	seat.CanCollide, seat.CanTouch, seat.CanQuery = false, false, false
	seat.Transparency = 1
	seat.Size = Vector3.one
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Drive"
	prompt.MaxActivationDistance = REACH
	prompt.RequiresLineOfSight = false
	prompt.Parent = seat

	local self = setmetatable(
		{
			model = nil :: Model?,
			size = 1,
			seat = seat,
			prompt = prompt,
			driver = nil :: Player?,
			restore = {},
			rest = rest,
			entered = entered,
			left = left,
		} :: Data,
		Cockpit
	)
	prompt.Triggered:Connect(function(player)
		self:enter(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		if self.driver == player then
			self:leave()
		end
	end)
	return self
end

-- Into another mech, which stands on `root`. Whoever sat in the old one gets out first.
function Cockpit.put(self: Cockpit, model: Model, root: CFrame, robot: Robots.Robot)
	self:leave()
	if self.model then
		self.model:SetAttribute("Drivable", nil)
	end
	self.model = model
	self.prompt.ObjectText, self.size = robot.name, robot.scale
	self.seat.CFrame = root + Vector3.yAxis * 5
	self.seat.Parent = model
	model:SetAttribute("Drivable", true)
end

-- Makes a character invisible; what it does is undone by the functions in `restore`.
local function hide(character: Model, restore: { () -> () })
	local function hideOne(thing: any)
		if thing:IsA("BasePart") or thing:IsA("Decal") then
			local before = thing.Transparency
			thing.Transparency = 1
			table.insert(restore, function()
				thing.Transparency = before
			end)
		elseif
			thing:IsA("ParticleEmitter")
			or thing:IsA("Trail")
			or thing:IsA("Beam")
			or thing:IsA("Light")
			or thing:IsA("Fire")
			or thing:IsA("Smoke")
			or thing:IsA("Sparkles")
		then
			local before = thing.Enabled
			thing.Enabled = false
			table.insert(restore, function()
				thing.Enabled = before
			end)
		end
	end
	for _, thing in character:GetDescendants() do
		hideOne(thing)
	end
	-- Hats can arrive late.
	local added = character.DescendantAdded:Connect(hideOne)
	table.insert(restore, function()
		added:Disconnect()
	end)
end

-- `anywhere`: the player has chosen this mech on the screen and need not stand beside it.
function Cockpit.enter(self: Cockpit, player: Player, anywhere: boolean?): boolean
	local model = self.model
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = humanoid and humanoid.RootPart
	if self.driver or not model or not character or not humanoid or not root or humanoid.Health <= 0 then
		return false
	end
	if not anywhere and ((root.Position - self.seat.Position) * FLAT).Magnitude > FARTHEST then
		return false
	end

	self.driver = player
	self.prompt.Enabled = false
	model:SetAttribute("Driver", player.UserId)
	humanoid:UnequipTools()
	hide(character, self.restore)
	root.Anchored = true
	player.ReplicationFocus = self.seat
	local function goneCheck()
		if self.driver == player then
			self:leave()
		end
	end
	local died = humanoid.Died:Connect(goneCheck)
	local removed = player.CharacterRemoving:Connect(goneCheck)
	table.insert(self.restore, function()
		died:Disconnect()
		removed:Disconnect()
		player.ReplicationFocus = nil
		root.Anchored = false
	end)
	self.entered(player)
	return true
end

function Cockpit.leave(self: Cockpit)
	local player = self.driver
	if not player then
		return
	end
	self.driver = nil
	if self.model then
		self.model:SetAttribute("Driver", nil)
	end

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if character and humanoid and humanoid.RootPart then
		local rest, open = self.rest()
		local under = rest.Rotation + open(rest * Vector3.new(0, 0, -OUT))
		local params = RaycastParams.new()
		params.FilterDescendantsInstances = { character }
		local ground = workspace:Raycast(under.Position + Vector3.yAxis * 30, Vector3.yAxis * -100, params)
		local height = humanoid.HipHeight + humanoid.RootPart.Size.Y / 2 + 0.5
		local y = (if ground then ground.Position.Y else rest.Y) + height
		-- Looks back at the mech.
		character:PivotTo(CFrame.new(under.X, y, under.Z) * rest.Rotation * CFrame.Angles(0, math.pi, 0))
	end
	for _, undo in self.restore do
		undo()
	end
	table.clear(self.restore)
	self.prompt.Enabled = true
	self.left()
end

-- Follows the mech, which stands on `root`.
function Cockpit.move(self: Cockpit, root: CFrame)
	self.seat.CFrame = root + Vector3.yAxis * 5
	local character = self.driver and self.driver.Character
	if character then
		character:PivotTo(root + Vector3.yAxis * (ABOVE * self.size))
	end
end

Cockpit.ABOVE = ABOVE

return Cockpit
