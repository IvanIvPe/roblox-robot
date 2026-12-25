--!strict
-- The time that the fight counts with: the clock of the server, or in Balance one that runs as fast as it can.

local Clock = {
	simulated = nil :: number?,
}

function Clock.now(): number
	return Clock.simulated or workspace:GetServerTimeNow()
end

return Clock
