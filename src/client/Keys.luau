--!strict
-- What the keys are called on the screen, for the device the player holds now.

local UserInputService = game:GetService("UserInputService")

local Commands =
	require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Demo"):WaitForChild("Commands"))

local Keys = {}

-- "ButtonX" on a gamepad is "X" on ours, and for the space bar Roblox gives only a space.
function Keys.name(key: Enum.KeyCode): string
	if key == Enum.KeyCode.Space then
		return "Space"
	end
	return (string.gsub(UserInputService:GetStringForKeyCode(key), "^Button", ""))
end

-- The key of a command, or nil with touch. `driving`: the mouse buttons work too, and they are nearer.
function Keys.of(command: Commands.Command, driving: boolean): string?
	local input = UserInputService.PreferredInput
	if input == Enum.PreferredInput.Gamepad then
		return Keys.name(command.pad)
	elseif input ~= Enum.PreferredInput.KeyboardAndMouse then
		return nil
	elseif driving and command.inside == Enum.KeyCode.MouseLeftButton then
		return "Click"
	elseif driving and command.inside == Enum.KeyCode.MouseRightButton then
		return "Right click"
	end
	return Keys.name(command.key)
end

return Keys
