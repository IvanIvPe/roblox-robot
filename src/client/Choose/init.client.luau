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

local Keys = require(script.Parent:WaitForChild("Keys"))
local Mine = require(script.Parent:WaitForChild("Mine"))
local Panel = require(script:WaitForChild("Panel"))
local Stage = require(script:WaitForChild("Stage"))

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Light = require(Shared:WaitForChild("Arena"):WaitForChild("Light"))
local Mech = Shared:WaitForChild("Mech")
local Helm = require(Mech:WaitForChild("Helm"))
local Levels = require(Mech:WaitForChild("Levels"))
local Paints = require(Mech:WaitForChild("Paints"))
local Points = require(Mech:WaitForChild("Points"))
local Pose = require(Mech:WaitForChild("Pose"))
local Robots = require(Mech:WaitForChild("Robots"))
local Sounds = require(Mech:WaitForChild("Sounds"))
local mech = require(Mech) :: any
local TAG, FOLDER = mech.TAG, mech.FOLDER

local USUAL_VIEW = 70
local player = Players.LocalPlayer

-- Far above everything else in the place.
local PLACE = CFrame.new(0, 3000, 0)
-- After the choice moves on, this long until the robot on the table changes: running over the cards builds nothing.
local SETTLES = 0.12
-- Before the default scripts look at the same keys, and before our own buttons.
local PRIORITY = 3000
-- After the server said yes, the player sits in the robot within this time.
local PATIENCE = 5
-- And gets out of it within this one.
local GETS_OUT = 3
-- A paint that the player has is worn as soon as they have looked at it for this long.
local WEARS = 0.3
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
-- On the robot now, also one that the player doesn't have yet.
local paint = Paints.USUAL
local changed = 0
-- The first visit: only the robots to choose from, and the easiest enemy.
local fresh = false
-- Until the player has chosen something, the robot of the last time is shown.
local touched = false
-- Counts the changes of the paint.
local tried = 0
-- What stands on the table: the robot, its paint, and whether its model was there.
local shownId: string?
local shownPaint = ""
local shownReady = false
-- 0 is a random enemy.
local enemy = 0
local level = table.find(Levels.list, Levels.usual) or 1
-- What was before, for the way back.
local before: { frame: CFrame, fov: number, prompts: boolean, touch: boolean, players: boolean }?

local panel: Panel.Panel
local hints: () -> ()
local padKey = Keys.name

local tick, picked, go = Sounds.around("Tick"), Sounds.around("Pick"), Sounds.around("Go")
local unlocked = Sounds.around("Unlock")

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

-- Writes the robot and its paint on the screen.
local function present()
	panel:choose(Robots.painted(chosen.id, paint))
	panel.colors:show(Mine.save, chosen.id, paint)
end

local function take(id: string)
	chosen = Robots.byId[id]
	paint = if Mine.save then Points.wearing(Mine.save, id) else Paints.USUAL
	changed = os.clock()
	present()
	refresh()
end

local function pick(id: string)
	if busy or id == chosen.id then
		return
	end
	touched = true
	Sounds.play(picked)
	take(id)
end

-- Tells the server which paint to wear or to buy.
local function wish(robot: string, id: string, buy: boolean): (boolean, string?)
	local reached, ok, message = pcall(function()
		return (ReplicatedStorage:WaitForChild("MechPaint") :: RemoteFunction):InvokeServer(robot, id, buy)
	end)
	return reached and ok, if reached then message else nil
end

-- Wears what the player looks at, if they have it. Yields.
local function wear()
	tried += 1
	local save = Mine.save
	if save and Points.owns(save, chosen.id, paint) and Points.wearing(save, chosen.id) ~= paint then
		wish(chosen.id, paint, false)
	end
end

local function try(id: string)
	if busy or id == paint then
		return
	end
	touched = true
	paint = id
	tried += 1
	local mine = tried
	Sounds.play(tick)
	present()
	task.delay(WEARS, function()
		if mine == tried and Helm.choosing then
			wear()
		end
	end)
end

local function nextPaint()
	if fresh then
		return
	end
	local list = Paints.lists[chosen.id]
	local index = 1
	for i, entry in list do
		if entry.id == paint then
			index = i
		end
	end
	try(list[index % #list + 1].id)
end

local buying = false
local function unlock()
	local save = Mine.save
	if busy or buying or fresh or not save or Points.owns(save, chosen.id, paint) then
		return
	end
	local entry = Paints.byId[chosen.id][paint]
	if entry.wins then
		panel:say(`Win {entry.wins} fights with this robot on Hard, on Extreme or against players.`)
		return
	elseif entry.price and save.Points < entry.price then
		panel:say(`{Points.amount(entry.price - save.Points)} to go. Win fights to get them.`)
		return
	end
	buying = true
	local ok, message = wish(chosen.id, paint, true)
	buying = false
	if ok then
		Sounds.play(unlocked)
		if stage then
			stage.flash = 2.5
		end
	elseif Helm.choosing then
		panel:say(message or "That did not work. Try again.")
	end
end

-- The save has come, or something in it is different.
local function saveChanged()
	local save = Mine.save
	if not save then
		return
	end
	if fresh ~= not save.Taught then
		fresh = not save.Taught
		if fresh then
			level, enemy = 1, 0
		end
		panel:simplify(fresh)
		hints()
	end
	if not touched and not busy then
		-- What was fought with the last time.
		if Robots.byId[save.Robot] then
			chosen = Robots.byId[save.Robot]
		end
		for i, each in Levels.list do
			if each.id == save.Level then
				level = i
			end
		end
		paint = Points.wearing(save, chosen.id)
		panel:against(Robots.list[enemy], Levels.list[level])
	end
	present()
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
	if busy or fresh then
		return
	end
	enemy = (enemy + way) % (#Robots.list + 1)
	Sounds.play(tick)
	panel:against(Robots.list[enemy], Levels.list[level])
end

local function changeLevel(way: number)
	if busy or fresh then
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
	if mode == "versus" or ReplicatedStorage:GetAttribute("MechShut") then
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
	touched = true
	Sounds.play(go)
	refresh()
	local mine = opening
	wear()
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

function hints()
	local input = UserInputService.PreferredInput
	if input == Enum.PreferredInput.Gamepad then
		local left, right = padKey(Enum.KeyCode.ButtonL1), padKey(Enum.KeyCode.ButtonR1)
		panel:hints(
			`[{padKey(Enum.KeyCode.ButtonX)}]`,
			`{left} / {right}  robot     Right stick  turn     {padKey(Enum.KeyCode.ButtonB)}  close`
		)
		panel.colors:hint(`[{padKey(Enum.KeyCode.ButtonY)}]`, `[{padKey(Enum.KeyCode.ButtonR2)}]`)
	elseif input == Enum.PreferredInput.KeyboardAndMouse then
		-- Against a player there is no enemy and no level to choose.
		local mode = ReplicatedStorage:GetAttribute("MechMode")
		local computer = if mode == "versus" or mode == "solo" or fresh then "" else "    W / S  enemy    Q / E  level"
		panel:hints("[Enter]", `A / D  robot{computer}    Drag  turn    X  close`)
		panel.colors:hint("[F]", "[R]")
	else
		panel:hints("", "Drag to turn the robot")
		panel.colors:hint("", "")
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
		shownId, shownReady, shownPaint = chosen.id, ready, paint
		stage:show(Robots.painted(chosen.id, paint), paint, templates[chosen.id])
	elseif shownId == chosen.id and shownPaint ~= paint then
		shownPaint = paint
		stage:paint(Robots.painted(chosen.id, paint), paint)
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
	local free = panel:free(screen)
	camera.CFrame, camera.FieldOfView = stage:view(screen, free.X, free.Y)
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
		-- Not the wide one of the cockpit: the driver may be on foot when this screen closes.
		fov = if Helm.cockpit and Helm.model then USUAL_VIEW else camera.FieldOfView,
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
	-- Not in a paint that was only tried on.
	take(chosen.id)
	local save = Mine.save
	if save and save.Robot == chosen.id and Mine.canUnlock() then
		-- The one that can be unlocked now is what the player came for.
		paint = (Points.goal(save, chosen.id) :: Points.Goal).paint.id
		present()
	end
	changed = 0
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
	for _, name in { "MechMode", "MechLine", "MechShut" } do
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
	paint = try,
	unlock = unlock,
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
action("Paint", { Key.F, Key.ButtonY }, nextPaint)
action("Unlock", { Key.R, Key.ButtonR2 }, unlock)
action("Fight", { Key.Return, Key.KeypadEnter, Key.ButtonX }, fight)
action("Close", { Key.X, Key.Backspace, Key.ButtonB }, close)
-- Nothing happens on these; they must not reach the game behind the screen.
action("Nothing", { Key.Space, Key.T, Key.C, Key.G, Key.ButtonL2 })
context.Parent = ReplicatedStorage

local gui = player:WaitForChild("PlayerGui")
panel.gui.Parent = gui
curtain.Parent = gui

-- From inside a mech one gets out first.
Helm.choose.Event:Connect(function()
	if Helm.model then
		(ReplicatedStorage:WaitForChild("MechCommand") :: RemoteEvent):FireServer("Leave")
		local began = os.clock()
		while Helm.model and os.clock() - began < GETS_OUT do
			task.wait()
		end
	end
	open()
end)
Mine.changed.Event:Connect(saveChanged)
saveChanged()

-- Once by itself, when nothing lies over the game any more. While others fight one can challenge them or join the line.
while player.Presence ~= Enum.PlayerPresence.Connected do
	player:GetPropertyChangedSignal("Presence"):Wait()
end
open()
