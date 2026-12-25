--!strict
-- The screen where the player chooses a robot, and an enemy and its level for a fight against the computer. It opens once by itself when the player has arrived, and when
-- `Helm.choose` fires. While it is open `Helm.choosing` is true, the camera is in the hangar of Stage and the character
-- stands still. It closes with the X, or when this player drives a mech.

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Panel = require(script:WaitForChild("Panel"))
local Stage = require(script:WaitForChild("Stage"))

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Light = require(Shared:WaitForChild("Arena"):WaitForChild("Light"))
local Mech = Shared:WaitForChild("Mech")
local Helm = require(Mech:WaitForChild("Helm"))
local Levels = require(Mech:WaitForChild("Levels"))
local Pose = require(Mech:WaitForChild("Pose"))
local Robots = require(Mech:WaitForChild("Robots"))
local Sounds = require(Mech:WaitForChild("Sounds"))
local mech = require(Mech) :: any
local TAG, FOLDER = mech.TAG, mech.FOLDER

local player = Players.LocalPlayer

-- Far above everything else in the place.
local PLACE = CFrame.new(0, 3000, 0)
-- After the choice moves on, this long until the robot on the table changes: running over the cards builds nothing.
local SETTLES = 0.12
-- Before the default scripts look at the same keys, and before our own buttons.
local PRIORITY = 3000
-- After the server said yes, the player sits in the robot within this time.
local PATIENCE = 5
-- Radians for one screen width, and for a second with the thumbstick.
local DRAG, STICK = 5, 2.6

-- The finished models that have arrived, by id.
local templates: { [string]: Model } = {}
local watching = false

local stage: Stage.Stage?
local connections: { RBXScriptConnection } = {}
-- Counts the openings: what comes late for an old one does nothing.
local opening = 0
local busy = false
local chosen = Robots.list[1]
local changed = 0
-- What stands on the table: the robot, and whether its model was there.
local shownId: string?
local shownReady = false
-- 0 is a random enemy.
local enemy = 0
local level = table.find(Levels.list, Levels.usual) or 1
-- What was before, for the way back.
local before: { frame: CFrame, fov: number, prompts: boolean, touch: boolean, players: boolean }?

local panel: Panel.Panel

local tick, picked, go = Sounds.around("Tick"), Sounds.around("Pick"), Sounds.around("Go")

-- A dark curtain over the cut from one place to the other.
local curtain = Instance.new("ScreenGui")
curtain.Name = "MechCurtain"
curtain.ResetOnSpawn = false
curtain.IgnoreGuiInset = true
curtain.DisplayOrder = 30
curtain.Enabled = false
local cloth = Instance.new("Frame")
cloth.Size = UDim2.fromScale(1, 1)
cloth.BackgroundColor3 = Color3.fromRGB(13, 17, 34)
cloth.BorderSizePixel = 0
cloth.Parent = curtain

local function cut()
	curtain.Enabled = true
	cloth.BackgroundTransparency = 0
	local lift = TweenService:Create(cloth, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		BackgroundTransparency = 1,
	})
	lift.Completed:Connect(function(state)
		-- A newer cut stops this one before its end.
		if state == Enum.PlaybackState.Completed then
			curtain.Enabled = false
		end
	end)
	lift:Play()
end

local function refresh()
	local ready = templates[chosen.id] ~= nil
	panel:turn(if busy then "starting" elseif ready then "ready" else "building")
end

-- The robots are built one after another while the server starts.
local function watch()
	if watching then
		return
	end
	watching = true
	for _, robot in Robots.list do
		task.spawn(function()
			local folder = ReplicatedStorage:WaitForChild(FOLDER)
			local model = folder:FindFirstChild(robot.id)
			while not model do
				folder.ChildAdded:Wait()
				model = folder:FindFirstChild(robot.id)
			end
			-- The pieces may come after the model. A copy must have them all.
			Pose.bind(model :: Model)
			local count
			repeat
				count = #model:GetDescendants()
				task.wait(0.3)
			until #model:GetDescendants() == count
			templates[robot.id] = model :: Model
			if stage then
				stage:warm(robot, model :: Model)
			end
			panel:ready(robot.id)
			refresh()
		end)
	end
end

local function pick(id: string)
	if busy or id == chosen.id then
		return
	end
	chosen = Robots.byId[id]
	changed = os.clock()
	Sounds.play(picked)
	panel:choose(chosen)
	refresh()
end

local function move(way: number)
	local index = table.find(Robots.list, chosen) or 1
	local nextOne = Robots.list[(index - 1 + way) % #Robots.list + 1]
	pick(nextOne.id)
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = panel.cards[nextOne.id].button
	end
end

local function changeEnemy(way: number)
	if busy then
		return
	end
	enemy = (enemy + way) % (#Robots.list + 1)
	Sounds.play(tick)
	panel:against(Robots.list[enemy], Levels.list[level])
end

local function changeLevel(way: number)
	if busy then
		return
	end
	level = (level - 1 + way) % #Levels.list + 1
	Sounds.play(tick)
	panel:against(Robots.list[enemy], Levels.list[level])
end

-- Whether the big button starts a fight against the computer, against a player, or puts this one in the line.
local function look()
	local mode = ReplicatedStorage:GetAttribute("MechMode")
	local names = {}
	for _, model in CollectionService:GetTagged(TAG) do
		local who = model:GetAttribute("Who")
		if who then
			table.insert(names, who)
		end
	end
	if mode == "versus" then
		local waiting = (ReplicatedStorage:GetAttribute("MechLine") :: number?) or 0
		panel:situation(
			"JOIN THE LINE",
			if waiting > 0 then `FIGHTING NOW, {waiting} IN THE LINE` else "FIGHTING NOW",
			table.concat(names, " vs ")
		)
	elseif mode == "solo" then
		panel:situation("CHALLENGE!", "FIGHTS THE COMPUTER", names[1] or "A player")
	else
		panel:situation("FIGHT!")
	end
end

local function humanoidOf(): Humanoid?
	local character = player.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

-- The controls ran just before this: whatever they wished, the character stays where it is.
local function hold()
	local humanoid = humanoidOf()
	if humanoid then
		player:Move(Vector3.zero)
		humanoid.Jump = false
	end
end

local context = Instance.new("InputContext")
-- Not "MechChoose": that is the RemoteFunction in the same place.
context.Name = "MechChooseInput"
context.Priority = PRIORITY
context.Sink = true
context.Enabled = false

local function action(name: string, keys: { Enum.KeyCode }, pressed: (() -> ())?)
	local new = Instance.new("InputAction")
	new.Name = name
	new.Type = Enum.InputActionType.Bool
	for _, key in keys do
		local binding = Instance.new("InputBinding")
		binding.KeyCode = key
		binding.Parent = new
	end
	if pressed then
		new.Pressed:Connect(function()
			-- Not while the player writes in the chat.
			if not UserInputService:GetFocusedTextBox() then
				pressed()
			end
		end)
	end
	new.Parent = context
end
-- The right thumbstick turns the robot.
local stick = Instance.new("InputAction")
stick.Name = "TurnRobot"
stick.Type = Enum.InputActionType.Direction2D
local thumb = Instance.new("InputBinding")
thumb.KeyCode = Enum.KeyCode.Thumbstick2
thumb.Parent = stick
stick.Parent = context

local function close()
	if not Helm.choosing then
		return
	end
	Helm.choosing = false
	opening += 1
	busy = false
	cut()

	RunService:UnbindFromRenderStep("MechChooseHold")
	RunService:UnbindFromRenderStep("MechChooseView")
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	context.Enabled = false
	panel.gui.Enabled = false
	panel:hush()
	local selected = GuiService.SelectedObject
	if selected and selected:IsDescendantOf(panel.gui) then
		GuiService.SelectedObject = nil
	end
	if stage then
		stage:destroy()
		stage = nil
	end
	Light.hangar(false)
	shownId, shownReady = nil, false

	local old = before
	before = nil
	if old then
		ProximityPromptService.Enabled = old.prompts
		GuiService.TouchControlsEnabled = old.touch
		pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, old.players)
		end)
		local camera = workspace.CurrentCamera
		camera.FieldOfView = old.fov
		-- In a mech Drive has already turned the camera to where it looks.
		if not Helm.model then
			camera.CFrame = old.frame
		end
		camera.CameraType = Enum.CameraType.Custom
	end
end

local function fight()
	if busy or not Helm.choosing or not templates[chosen.id] then
		return
	end
	busy = true
	Sounds.play(go)
	refresh()
	local mine = opening
	local against = Robots.list[enemy]
	local reached, ok, message = pcall(function()
		local remote = ReplicatedStorage:WaitForChild("MechChoose", 5) :: RemoteFunction?
		if not remote then
			return false, "The server is not ready yet."
		end
		return remote:InvokeServer(chosen.id, if against then against.id else nil, Levels.list[level].id)
	end)
	if mine ~= opening then
		return
	end
	if reached and ok and message == "line" then
		-- Watch shows the fight until it is this player's turn.
		close()
		return
	elseif reached and ok then
		-- `draw` closes the screen as soon as the player sits in the robot.
		task.wait(PATIENCE)
		if mine == opening then
			close()
		end
		return
	end
	busy = false
	refresh()
	panel:say(if reached and type(message) == "string" then message else "That did not work. Try again.")
end

-- "ButtonX" on a gamepad is "X" on ours.
local function padKey(key: Enum.KeyCode): string
	return (string.gsub(UserInputService:GetStringForKeyCode(key), "^Button", ""))
end

local function hints()
	local input = UserInputService.PreferredInput
	if input == Enum.PreferredInput.Gamepad then
		local left, right = padKey(Enum.KeyCode.ButtonL1), padKey(Enum.KeyCode.ButtonR1)
		panel:hints(
			`[{padKey(Enum.KeyCode.ButtonX)}]`,
			`{left} / {right}  robot     Right stick  turn     {padKey(Enum.KeyCode.ButtonB)}  close`
		)
	elseif input == Enum.PreferredInput.KeyboardAndMouse then
		-- Against a player there is no enemy and no level to choose.
		local mode = ReplicatedStorage:GetAttribute("MechMode")
		local computer = if mode == "versus" or mode == "solo" then "" else "    W / S  enemy    Q / E  level"
		panel:hints("[Enter]", `A / D  robot{computer}    Drag  turn    X  close`)
	else
		panel:hints("", "Drag to turn the robot")
	end
	if input == Enum.PreferredInput.Gamepad and not GuiService.SelectedObject then
		GuiService.SelectedObject = panel.cards[chosen.id].button
	end
end

-- Turning by hand: a mouse button or a finger that went down on the free part of the screen.
local dragged: InputObject?
local last, lastAt = 0, 0

local function startDrag(input: InputObject)
	local kind = input.UserInputType
	if not dragged and (kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch) then
		dragged, last, lastAt = input, input.Position.X, os.clock()
	end
end

local function drag(input: InputObject)
	local mouse = dragged and dragged.UserInputType == Enum.UserInputType.MouseButton1
	if not stage or not dragged then
		return
	end
	if input == dragged or (mouse and input.UserInputType == Enum.UserInputType.MouseMovement) then
		local now = os.clock()
		stage:drag((input.Position.X - last) / workspace.CurrentCamera.ViewportSize.X * DRAG, now - lastAt)
		last, lastAt = input.Position.X, now
	end
end

local function endDrag(input: InputObject)
	local mouse = Enum.UserInputType.MouseButton1
	if dragged and (input == dragged or (dragged.UserInputType == mouse and input.UserInputType == mouse)) then
		dragged = nil
		if stage then
			stage:release()
		end
	end
end

-- Before the physics step: the robot moves.
local function animate(dt: number)
	if not stage then
		return
	end
	local ready = templates[chosen.id] ~= nil
	if (shownId ~= chosen.id or shownReady ~= ready) and os.clock() - changed > SETTLES then
		shownId, shownReady = chosen.id, ready
		stage:show(chosen, templates[chosen.id])
	end
	local push = stick:GetState()
	if typeof(push) == "Vector2" and math.abs(push.X) > 0.15 then
		stage:drag(push.X * STICK * dt, dt)
		stage:release()
	end
	stage:step(dt)
end

-- Where the default camera would move.
local function draw()
	if Helm.model then
		close()
		return
	end
	if not stage then
		return
	end
	local camera = workspace.CurrentCamera
	-- A new character gives the camera back to the default scripts.
	if camera.CameraType ~= Enum.CameraType.Scriptable then
		camera.CameraType = Enum.CameraType.Scriptable
	end
	local screen = camera.ViewportSize
	camera.CFrame, camera.FieldOfView = stage:view(screen, panel:free(screen).X)
	camera.Focus = PLACE
end

local function open()
	if Helm.choosing or Helm.model then
		return
	end
	Helm.choosing = true
	opening += 1
	cut()

	local camera = workspace.CurrentCamera
	before = {
		frame = camera.CFrame,
		fov = camera.FieldOfView,
		prompts = ProximityPromptService.Enabled,
		touch = GuiService.TouchControlsEnabled,
		players = StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.PlayerList),
	}
	ProximityPromptService.Enabled = false
	GuiService.TouchControlsEnabled = false
	-- The list of players lies where our plate is.
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
	end)

	Light.hangar(true)
	local new = Stage.new(workspace, PLACE)
	stage = new
	for id, template in templates do
		new:warm(Robots.byId[id], template)
	end
	changed = 0
	panel:choose(chosen)
	panel:against(Robots.list[enemy], Levels.list[level])
	look()
	refresh()
	panel.gui.Enabled = true
	panel:arrange()
	context.Enabled = true
	hints()
	watch()

	dragged = nil
	table.insert(connections, RunService.PreSimulation:Connect(animate))
	table.insert(connections, panel.area.InputBegan:Connect(startDrag))
	table.insert(connections, UserInputService.InputChanged:Connect(drag))
	table.insert(connections, UserInputService.InputEnded:Connect(endDrag))
	table.insert(connections, UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(hints))
	for _, name in { "MechMode", "MechLine" } do
		table.insert(connections, ReplicatedStorage:GetAttributeChangedSignal(name):Connect(look))
		table.insert(connections, ReplicatedStorage:GetAttributeChangedSignal(name):Connect(hints))
	end
	-- The names come with the mechs.
	table.insert(connections, CollectionService:GetInstanceAddedSignal(TAG):Connect(look))
	RunService:BindToRenderStep("MechChooseHold", Enum.RenderPriority.Input.Value + 1, hold)
	RunService:BindToRenderStep("MechChooseView", Enum.RenderPriority.Camera.Value, draw)
end

panel = Panel.new({
	pick = pick,
	enemy = function()
		changeEnemy(1)
	end,
	level = function()
		changeLevel(1)
	end,
	fight = fight,
	close = close,
})

local Key = Enum.KeyCode
action("Before", { Key.A, Key.Left, Key.ButtonL1 }, function()
	move(-1)
end)
action("Next", { Key.D, Key.Right, Key.ButtonR1 }, function()
	move(1)
end)
action("EnemyBefore", { Key.S, Key.Down }, function()
	changeEnemy(-1)
end)
action("EnemyNext", { Key.W, Key.Up }, function()
	changeEnemy(1)
end)
action("LevelBefore", { Key.Q }, function()
	changeLevel(-1)
end)
action("LevelNext", { Key.E }, function()
	changeLevel(1)
end)
action("Fight", { Key.Return, Key.KeypadEnter, Key.ButtonX }, fight)
action("Close", { Key.X, Key.Backspace, Key.ButtonB }, close)
-- Nothing happens on these; they must not reach the game behind the screen.
action(
	"Nothing",
	{ Key.Space, Key.F, Key.R, Key.T, Key.C, Key.G, Key.V, Key.B, Key.ButtonY, Key.ButtonL2, Key.ButtonR2 }
)
context.Parent = ReplicatedStorage

local gui = player:WaitForChild("PlayerGui")
panel.gui.Parent = gui
curtain.Parent = gui

Helm.choose.Event:Connect(open)

-- Once by itself, when nothing lies over the game any more. While others fight one can challenge them or join the line.
while player.Presence ~= Enum.PlayerPresence.Connected do
	player:GetPropertyChangedSignal("Presence"):Wait()
end
open()
