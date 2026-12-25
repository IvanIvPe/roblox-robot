--!strict
-- All sounds of the mech in one list. They come from the Pro Sound Effects library that Roblox offers to every game.
-- `from` skips the silence at the start (measured), so that the hit is heard when it is seen.
-- The volumes are measured too: alone, each sound peaks at 0.2 to 0.6 at its player. Above 1 at the ear it crackles; the
-- limiter below holds them together under that.

local Sounds = {}

-- With `glide` the pitch slides to that speed in GLIDE seconds: a machine that goes off or on.
type Entry = { id: number, from: number, volume: number, speed: number, fade: number?, glide: number? }
export type Voice = { entry: Entry, player: AudioPlayer, stopping: number }

local LIST: { [string]: Entry } = {
	-- Robot Footsteps, Large Metal Clunks, Heavy 1 and 21; slower, for the size.
	StepR = { id = 9118240078, from = 0.14, volume = 1, speed = 0.7 },
	StepL = { id = 9118242144, from = 0.17, volume = 1, speed = 0.7 },
	-- Servo, Giant Machine, Mechanical
	Open = { id = 9125925349, from = 0.1, volume = 0.65, speed = 0.95 },
	Close = { id = 9125925349, from = 0.1, volume = 0.55, speed = 1.2 },
	-- Metal Impact, Sledge Hammer Hits On I-Beam
	Lock = { id = 9125672726, from = 0, volume = 0.8, speed = 0.8 },
	-- Pod, Slow Turbine, Wind Up To Big Blast: the part where it rises
	Charge = { id = 9125772427, from = 2.95, volume = 1.4, speed = 1, fade = 0.12 },
	-- Power Explosions, Big Heavy Searing Boom 2 and Giant Air Blast
	Fire = { id = 9117876706, from = 0.1, volume = 0.85, speed = 1 },
	Blast = { id = 9125577695, from = 0.2, volume = 0.6, speed = 0.85 },
	-- Medium Pressure Air Release 4
	Vent = { id = 9116495977, from = 0, volume = 1.5, speed = 1, fade = 0.5 },
	-- Avalanche Crashing 3 and Snow Impact, Big Hits
	Crash = { id = 9113216700, from = 0.13, volume = 0.75, speed = 0.95 },
	Snow = { id = 9125965109, from = 0.15, volume = 0.6, speed = 0.8 },
	-- Alien Machine Gun Servo 1: the part where it turns
	Drill = { id = 9113092756, from = 0.16, volume = 0.9, speed = 0.8 },
	-- Helicopter Crash 1 and Robot Impact, Metal Clangs 4
	Hit = { id = 9114795278, from = 0.08, volume = 0.75, speed = 0.85 },
	Clang = { id = 9125819216, from = 0.04, volume = 0.6, speed = 0.75 },
	-- The punches. Web Whoosh Fast Heavy Swooshes 4, Energy Cloud Whooshing By Very Fast 2, Dirt Explosion 3
	Whoosh = { id = 9120629728, from = 0.21, volume = 1.2, speed = 0.85 },
	Slash = { id = 9114328260, from = 0.85, volume = 1.6, speed = 1 },
	Quake = { id = 9114086859, from = 0, volume = 1.1, speed = 0.75 },
	-- The powers. Ice Block Drop To Concrete Shatter 2, Gas Fire Explosion 3, Whooshy Zaps 4, Phasey Synth Power Up 2
	Nova = { id = 9114856016, from = 0.58, volume = 1.35, speed = 0.85 },
	Flame = { id = 9114554567, from = 0, volume = 0.9, speed = 0.85, fade = 0.25 },
	Dash = { id = 9120747983, from = 0.42, volume = 1.4, speed = 1 },
	Fortress = { id = 9117297453, from = 0.38, volume = 2.8, speed = 0.85 },
	-- What a hit leaves behind. Electric Zaps 4, Fire Burst 9 (its tail), Ice Freeze Large Piece Crackles
	Zap = { id = 9114277338, from = 0.14, volume = 2.8, speed = 1 },
	Burn = { id = 9114429860, from = 1.4, volume = 1.2, speed = 0.85, fade = 0.5 },
	Freeze = { id = 9125611419, from = 0.34, volume = 0.55, speed = 1 },
	-- Pod Big Blasts Whine 7, and the pod of the cannon
	Off = { id = 9117730563, from = 3.1, volume = 1, speed = 1.1, fade = 0.4, glide = 0.3 },
	On = { id = 9125772427, from = 2.6, volume = 0.9, speed = 0.4, fade = 0.4, glide = 1.1 },
}

local GLIDE = 1.6

local FAR = { [0] = 1, [60] = 1, [140] = 0.55, [280] = 0.2, [480] = 0 }

local GROUP = "Mechs"
local listening = false

-- The mechs have their own listener on the camera, so that a limiter can hold them all together: in a fight a shot, a hit,
-- a drill and four feet can come at once.
local function listen()
	if listening then
		return
	end
	listening = true
	local listener = Instance.new("AudioListener")
	listener.Name = "MechListener"
	listener.AudioInteractionGroup = GROUP
	local limiter = Instance.new("AudioLimiter")
	limiter.MaxLevel = -1
	local output = Instance.new("AudioDeviceOutput")
	for _, pair in { { listener, limiter }, { limiter, output } } :: { { Instance } } do
		local wire = Instance.new("Wire")
		wire.SourceInstance, wire.TargetInstance = pair[1], pair[2]
		wire.Parent = pair[2]
	end
	limiter.Parent, output.Parent = listener, listener
	listener.Parent = workspace.CurrentCamera
end

-- A sound at a part or an attachment, ready to be played again and again.
function Sounds.voice(name: string, parent: Instance): Voice
	listen()
	local entry = LIST[name]
	local player = Instance.new("AudioPlayer")
	player.Name = name
	player.Asset = `rbxassetid://{entry.id}`
	local emitter = Instance.new("AudioEmitter")
	emitter:SetDistanceAttenuation(FAR)
	emitter.AudioInteractionGroup = GROUP
	local wire = Instance.new("Wire")
	wire.SourceInstance, wire.TargetInstance = player, emitter
	-- The emitter takes its place from its parent: anywhere else than right in the part it stays silent, without an error.
	wire.Parent, emitter.Parent, player.Parent = player, parent, parent
	return { entry = entry, player = player, stopping = 0 }
end

-- `strength` 0 to 1. Never twice exactly the same.
function Sounds.play(voice: Voice, strength: number?)
	local entry, player = voice.entry, voice.player
	voice.stopping += 1
	player:Stop()
	player.Volume = math.min(entry.volume * (strength or 1), 3)
	player.PlaybackSpeed = entry.speed * (0.95 + math.random() * 0.1)
	player.TimePosition = entry.from
	player:Play()
	local glide = entry.glide
	if glide then
		local mine = voice.stopping
		task.spawn(function()
			local passed = 0
			while passed < GLIDE and voice.stopping == mine do
				passed += task.wait()
				player.PlaybackSpeed = entry.speed + (glide - entry.speed) * math.min(passed / GLIDE, 1)
			end
			if voice.stopping == mine then
				Sounds.stop(voice)
			end
		end)
	end
end

function Sounds.stop(voice: Voice)
	local player = voice.player
	voice.stopping += 1
	local mine = voice.stopping
	local start = player.Volume
	local length = voice.entry.fade or 0.1
	task.spawn(function()
		local passed = 0
		while passed < length do
			passed += task.wait()
			if voice.stopping ~= mine then
				return
			end
			player.Volume = start * math.max(1 - passed / length, 0)
		end
		player:Stop()
	end)
end

return Sounds
