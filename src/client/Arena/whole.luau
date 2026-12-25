--!strict
-- Yields until all parts of a model of the arena have arrived. The server wrote their number in the attribute `Parts`.
return function(look: Instance)
	while true do
		local parts = 0
		for _, part in look:GetDescendants() do
			parts += if part:IsA("BasePart") then 1 else 0
		end
		if parts >= ((look:GetAttribute("Parts") :: number?) or math.huge) then
			return
		end
		task.wait(0.1)
	end
end
