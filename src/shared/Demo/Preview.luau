--!strict
-- For looking at a movement in Edit: a row of frozen copies of the mech, one for each moment.

local Mech = script.Parent.Parent.Mech
local Motion = require(Mech.Motion)
local Pilot = require(Mech.Pilot)
local Rig = require(Mech.Rig)

local Preview = {}

-- `punch`, `hurt` (the way it is thrown), `guard`, `down` and `cheer` are what a fight does to it.
type Moment = {
	at: number,
	cannon: boolean?,
	goal: CFrame?,
	target: Vector3?,
	punch: boolean?,
	hurt: Vector3?,
	guard: boolean?,
	down: boolean?,
	cheer: boolean?,
}
type Film = { from: Model, rig: Rig.Rig, offsets: { [BasePart]: { name: string, offset: CFrame } } }

-- `model` as it comes from Mech.build on `ground`, before anything has moved.
function Preview.film(model: Model, rig: Rig.Rig, ground: CFrame): Film
	local frames = rig:solve(ground * rig.byName.Hips.joint, {})
	local offsets = {}
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			local name = string.match(part.Name, "^[^_]+") :: string
			offsets[part] = { name = name, offset = frames[name]:ToObjectSpace(part.CFrame) }
		end
	end
	return { from = model, rig = rig, offsets = offsets }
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
	local pilot = Pilot.new(start)
	local motion = Motion.new(film.rig, start)
	local goal, cannon = start, false
	local punchedAt: number?
	local guard, down, cheer = false, false, false
	local target: Vector3?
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
					if command.hurt then
						motion:hurt(pilot:root(), command.hurt, 1)
					end
				end
			end
			pilot:step(dt, goal, cannon)
			pose = motion:step(dt, {
				root = pilot:root(),
				velocity = pilot:velocity(),
				turn = pilot.turn,
				open = pilot.open,
				target = target,
				charge = 0,
				punch = if punchedAt then time - punchedAt else nil,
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
			clone.CFrame = frames[place.name] * place.offset + shift * (index - 1)
			clone.Parent = copy
		end
		copy.Parent = parent
		table.insert(report, { time = time, hips = pose.hips.Position, root = pilot:root().Position })
	end
	return report
end

return Preview
