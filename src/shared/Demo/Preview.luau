--!strict
-- For looking at a movement in Edit: a row of frozen copies of the mech, one for each moment.

local Mech = script.Parent.Parent.Mech
local Field = require(Mech.Field)
local Motion = require(Mech.Motion)
local Pilot = require(Mech.Pilot)
local Pose = require(Mech.Pose)
local Rig = require(Mech.Rig)
local Robots = require(Mech.Robots)

local Preview = {}

-- Nothing in its way.
local FIELD: Field.Field = { center = Vector3.zero, radius = 10000, wall = 10000, covers = {} }

-- `punch`, `hurt` (the way it is thrown), `guard`, `down` and `cheer` are what a fight does to it.
type Moment = {
	at: number,
	cannon: boolean?,
	goal: CFrame?,
	target: Vector3?,
	punch: boolean?,
	power: boolean?,
	-- The way it goes, flat and 1 long.
	boost: Vector3?,
	hurt: Vector3?,
	guard: boolean?,
	down: boolean?,
	cheer: boolean?,
}
type Film = {
	robot: Robots.Robot,
	rig: Rig.Rig,
	offsets: { [BasePart]: { name: string, offset: CFrame } },
}

-- `model` as it comes from Mech.build on `ground`, before anything has moved.
function Preview.film(model: Model, ground: CFrame): Film
	local robot = Robots.of(model)
	local rig = (require(Mech) :: any).rig(robot.id) :: Rig.Rig
	ground = Pose.scaled(ground, 1 / robot.scale)
	local frames = rig:solve(ground * rig.byName.Hips.joint, {})
	local offsets = {}
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			local name = string.match(part.Name, "^[^_]+") :: string
			offsets[part] = { name = name, offset = Pose.scaled(frames[name], robot.scale):ToObjectSpace(part.CFrame) }
		end
	end
	return { robot = robot, rig = rig, offsets = offsets }
end

-- Runs the movement and leaves a copy in `parent` at each moment, `shift` further along each time.
-- Each of `commands` counts from its own time on.
function Preview.strip(
	film: Film,
	start: CFrame,
	commands: { Moment },
	moments: { number },
	shift: Vector3,
	parent: Instance
): { any }
	local robot = film.robot
	local size = robot.scale
	local pilot = Pilot.new(start, robot)
	local motion = Motion.new(film.rig, Pose.scaled(start, 1 / size), robot)
	local goal, cannon = start, false
	local punchedAt: number?, poweredAt: number?
	local guard, down, cheer = false, false, false
	local target: Vector3?
	local boostedAt: number?, way: Vector3?
	local time, dt = 0, 1 / 60
	local report = {}

	for index, moment in moments do
		local pose: Motion.Pose
		repeat
			for _, command in commands do
				if command.at <= time and command.at > time - dt then
					goal = command.goal or goal
					if command.cannon ~= nil then
						cannon = command.cannon
					end
					if command.guard ~= nil then
						guard = command.guard
					end
					if command.down ~= nil then
						down = command.down
					end
					if command.cheer ~= nil then
						cheer = command.cheer
					end
					target = command.target or target
					if command.punch then
						punchedAt = time
					end
					if command.power then
						poweredAt = time
					end
					if command.boost then
						boostedAt, way = time, command.boost
					end
					if command.hurt then
						motion:hurt(pilot:root(), command.hurt, 1)
					end
				end
			end
			local boost = if boostedAt and time - boostedAt < robot.boost.time then time - boostedAt else nil
			if boost then
				local order = { move = Vector3.zero, cannon = cannon, guard = guard, boost = boost, way = way }
				pilot:drive(dt, order, FIELD)
				-- It stays where that has brought it.
				goal = pilot:root()
			else
				pilot:step(dt, goal, cannon, nil, FIELD)
			end
			pose = motion:step(dt, {
				root = Pose.scaled(pilot:root(), 1 / size),
				velocity = pilot:velocity() / size,
				turn = pilot.turn,
				open = pilot.open,
				target = if target then target / size else nil,
				charge = 0,
				punch = if punchedAt and time - punchedAt < robot.punch.length then time - punchedAt else nil,
				power = if poweredAt and time - poweredAt < robot.power.length then time - poweredAt else nil,
				boost = if boost then way else nil,
				guard = guard,
				down = down,
				cheer = cheer,
			})
			time += dt
		until time >= moment

		local frames = film.rig:solve(pose.hips, pose.joints)
		local copy = Instance.new("Model")
		copy.Name = `Frame{index}`
		for part, place in film.offsets do
			local clone = part:Clone()
			clone:ClearAllChildren()
			clone.Anchored = true
			clone.CFrame = Pose.scaled(frames[place.name], size) * place.offset + shift * (index - 1)
			clone.Parent = copy
		end
		copy.Parent = parent
		table.insert(report, { time = time, hips = pose.hips.Position, root = pilot:root().Position })
	end
	return report
end

return Preview
