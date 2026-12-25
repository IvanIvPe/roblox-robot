--!strict
-- The place of the driver in one corner: a prompt at the feet of the mech, one driver at a time. The character of the driver
-- waits invisible above the mech, so that its name floats there, and gets out in front of it. `put` moves it all, with the
-- driver, to another mech. Who may drive is decided in Demo.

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
	gone: (player: Player) -> (),
}
export type Cockpit = typeof(setmetatable({} :: Data, Cockpit))

-- `wanted`: a player stands there and wants to drive. `gone`: the driver is dead or has left the game, but still sits here.
function Cockpit.new(rest: Rest, wanted: (player: Player) -> (), gone: (player: Player) -> ()): Cockpit
	local seat = Instance.new("Part")
	seat.Name = "Seat"
	seat.Anchored = true
	seat.CanCollide, seat.CanTouch, seat.CanQuery = false, false, false
	seat.Transparency = 1
	seat.Size = Vector3.one
	local prompt = Instance.new("ProximityPrompt")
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
			gone = gone,
		} :: Data,
		Cockpit
	)
	prompt.Triggered:Connect(function(player)
		local character = player.Character
		local root = character and character.PrimaryPart
		if prompt.Enabled and root and ((root.Position - seat.Position) * FLAT).Magnitude <= FARTHEST then
			wanted(player)
		end
	end)
	return self
end

-- Whether a player could get in anywhere now.
function Cockpit.fit(player: Player): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return player:IsDescendantOf(Players)
		and humanoid ~= nil
		and humanoid.RootPart ~= nil
		and humanoid.Health > 0
		and (character :: Model):IsDescendantOf(workspace)
end

-- What the prompt says, or nil for no prompt.
function Cockpit.offer(self: Cockpit, text: string?)
	self.prompt.Enabled = text ~= nil
	self.prompt.ActionText = text or ""
end

local function mark(self: Cockpit)
	local model, driver = self.model, self.driver
	if model then
		model:SetAttribute("Who", if driver then driver.DisplayName else nil)
		model:SetAttribute("Driver", if driver then driver.UserId else nil)
	end
end

-- Into another mech, which stands on `root`.
function Cockpit.put(self: Cockpit, model: Model, root: CFrame, robot: Robots.Robot)
	self.model = model
	self.prompt.ObjectText, self.size = robot.name, robot.scale
	self.seat.CFrame = root + Vector3.yAxis * 5
	self.seat.Parent = model
	mark(self)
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

-- From wherever the player is. They must be `fit`.
function Cockpit.enter(self: Cockpit, player: Player)
	self:leave()
	local character = player.Character :: Model
	local humanoid = character:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = humanoid.RootPart :: BasePart

	self.driver = player
	mark(self)
	humanoid:UnequipTools()
	hide(character, self.restore)
	root.Anchored = true
	player.ReplicationFocus = self.seat
	local function check()
		if self.driver == player then
			self.gone(player)
		end
	end
	local died = humanoid.Died:Connect(check)
	local removed = player.CharacterRemoving:Connect(check)
	table.insert(self.restore, function()
		died:Disconnect()
		removed:Disconnect()
		player.ReplicationFocus = nil
		root.Anchored = false
	end)
end

function Cockpit.leave(self: Cockpit)
	local player = self.driver
	if not player then
		return
	end
	self.driver = nil
	mark(self)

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
