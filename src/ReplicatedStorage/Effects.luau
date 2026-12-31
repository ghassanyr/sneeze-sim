-- Sounds and puffs of smoke, shared by every script that makes something loud or messy.

local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local Effects = {}

function Effects.MakePlayer(sound): AudioPlayer
	local source = Instance.new("AudioPlayer")
	source.Asset = "rbxassetid://" .. sound.Id
	source.Volume = sound.Volume
	source.PlaybackSpeed = sound.Speed
	if sound.Start then
		source.PlaybackRegion = NumberRange.new(sound.Start, sound.Stop)
	end
	return source
end

-- Plays a sound that comes from a part, getting quieter with distance.
-- Pitch and loudness are optional: 1 is normal, lower is deeper or quieter.
function Effects.PlayFrom(part: BasePart, sound, pitch: number?, loudness: number?)
	local source = Effects.MakePlayer(sound)
	source.PlaybackSpeed *= pitch or 1
	source.Volume *= loudness or 1
	local emitter = Instance.new("AudioEmitter")
	emitter.DistanceAttenuationMode = Enum.DistanceAttenuationMode.InverseTapered
	emitter.DistanceAttenuationBounds = NumberRange.new(25, 350)
	local wire = Instance.new("Wire")
	wire.SourceInstance = source
	wire.TargetInstance = emitter
	wire.Parent = source
	source.Parent = emitter
	emitter.Parent = part
	source:Play()
	Debris:AddItem(emitter, 5)
end

local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

function Effects.Burst(frame: CFrame, amount: number, options)
	local holder = Instance.new("Part")
	holder.Name = "Puff"
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.CanTouch = false
	holder.Transparency = 1
	holder.Size = options.Area or Vector3.new(1, 1, 1)
	holder.CFrame = frame

	local emitter = Instance.new("ParticleEmitter")
	emitter.Enabled = false
	emitter.Texture = SMOKE
	emitter.EmissionDirection = options.Direction or Enum.NormalId.Front
	emitter.Color = ColorSequence.new(options.Color)
	emitter.Size = NumberSequence.new(options.StartSize, options.EndSize)
	emitter.Transparency = NumberSequence.new(0.2, 1)
	emitter.Lifetime = NumberRange.new(options.Life * 0.5, options.Life)
	emitter.Speed = NumberRange.new(options.Speed * 0.4, options.Speed)
	emitter.SpreadAngle = Vector2.new(options.Spread, options.Spread)
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.RotSpeed = NumberRange.new(-90, 90)
	emitter.Drag = options.Drag or 2
	emitter.Acceleration = options.Pull or Vector3.zero
	emitter.Parent = holder

	holder.Parent = Workspace
	emitter:Emit(math.max(1, math.floor(amount)))
	Debris:AddItem(holder, options.Life + 0.5)
end

return Effects
