--!strict
-- The sound of the arena: the audience is always there, gets louder with its mood, cheers at a good hit and roars at a
-- knockout; a horn starts each round.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Mech = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Mech")
local Helm = require(Mech:WaitForChild("Helm"))
local Sounds = require(Mech:WaitForChild("Sounds"))
local Crowd = require(script.Parent:WaitForChild("Crowd"))
local Story = require(script.Parent:WaitForChild("Story"))

local Noise = {}

-- A hit this strong gets a cheer; so many seconds between two of them.
local GOOD, EVERY = 0.8, 4
-- What is left of the audience behind the door of the hangar.
local OUTSIDE = 0.12
local START_AFTER = 0.5

function Noise.start()
	local crowd, roar = Sounds.around("Crowd"), Sounds.around("Roar")
	local cheer, ooh, groan = Sounds.around("Cheer"), Sounds.around("Ooh"), Sounds.around("Groan")
	local low, high = Sounds.around("HornLow"), Sounds.around("HornHigh")
	local quietUntil, partyUntil = 0, 0
	local shown, here = 0, 0

	local function horn(strength: number)
		Sounds.play(low, strength)
		Sounds.play(high, strength)
	end

	Story.on(function(kind, side, amount)
		local now = os.clock()
		if kind == "start" and side == 1 then
			partyUntil = 0
			-- The player may still see the screen where robots are chosen.
			task.delay(START_AFTER, function()
				if Story.fighting() and not Helm.choosing then
					horn(1)
				end
			end)
		elseif Helm.choosing then
			return
		elseif kind == "down" then
			partyUntil = now + 5.5
			quietUntil = now + 6
			Sounds.play(cheer)
			Sounds.play(groan, 0.7)
			task.delay(0.5, horn, 0.7)
		elseif now < quietUntil then
			return
		elseif kind == "hurt" and amount >= GOOD then
			quietUntil = now + EVERY
			Sounds.play(cheer, 0.5 + 0.3 * math.min(amount, 1.4))
		elseif kind == "power" or kind == "cover" and amount >= 1 and side == 1 then
			quietUntil = now + EVERY / 2
			Sounds.play(ooh)
		end
	end)

	for _, voice in { crowd, roar } do
		task.spawn(function()
			while not voice.player.IsReady do
				task.wait(0.2)
			end
			Sounds.play(voice, 0)
		end)
	end
	RunService.Heartbeat:Connect(function(dt)
		local ease = 1 - math.exp(-dt * 2.5)
		here += ((if Helm.choosing then OUTSIDE else 1) - here) * ease
		local mood = math.max(Crowd.mood[-1], Crowd.mood[1])
		if os.clock() < partyUntil then
			mood = 1.4
		end
		shown += (mood - shown) * ease
		Sounds.level(crowd, here * (0.5 + 0.35 * math.min(shown, 1)))
		Sounds.level(roar, here * math.clamp((shown - 0.25) / 1.1, 0, 1))
	end)
end

return Noise
