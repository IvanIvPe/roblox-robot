--!strict
-- How far new players get, for the charts in Creator Hub (Analytics > Funnels > Onboarding). Roblox takes the events only
-- from a published game; in Studio nothing is sent. Only for players whose first visit this is.

local AnalyticsService = game:GetService("AnalyticsService")
local Players = game:GetService("Players")

local Lessons = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Mech.Lessons)

local Funnel = {}

-- In this order for ever: a published chart counts by the number.
local STEPS = { "Joined", "First fight" }
for _, step in Lessons.list do
	table.insert(STEPS, `Learned {step.id}`)
end
for _, name in { "Training done", "First win", "First color" } do
	table.insert(STEPS, name)
end

local new: { [Player]: boolean } = {}

function Funnel.join(player: Player)
	new[player] = true
	Funnel.reach(player, "Joined")
end

-- Roblox ignores a step that comes again, and takes the ones before a later step as done.
function Funnel.reach(player: Player, name: string)
	local step = table.find(STEPS, name)
	if new[player] and step then
		-- The game goes on without its charts.
		pcall(function()
			AnalyticsService:LogOnboardingFunnelStepEvent(player, step, name)
		end)
	end
end

function Funnel.skipped(player: Player)
	if new[player] then
		pcall(function()
			AnalyticsService:LogCustomEvent(player, "Training skipped")
		end)
	end
end

Players.PlayerRemoving:Connect(function(player)
	new[player] = nil
end)

return Funnel
