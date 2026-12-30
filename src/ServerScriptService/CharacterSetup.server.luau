--!strict
-- Prepares every character: decides what it bumps into, and gives it a big nose.

local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")

-- "Characters" don't bump into each other or themselves, so floppy limbs can't jam
-- and nobody gets blocked at the pepper. "Ghosts" pass through everything.
for _, name in { "Characters", "Ghosts" } do
	if not PhysicsService:IsCollisionGroupRegistered(name) then
		PhysicsService:RegisterCollisionGroup(name)
	end
end
PhysicsService:CollisionGroupSetCollidable("Characters", "Characters", false)
PhysicsService:CollisionGroupSetCollidable("Characters", "Ghosts", false)
PhysicsService:CollisionGroupSetCollidable("Ghosts", "Ghosts", false)
PhysicsService:CollisionGroupSetCollidable("Ghosts", "Default", false)

-- Size and position of each piece, in studs, measured from the middle of the face.
local NOSE_PIECES = {
	{ Name = "Bridge", Size = Vector3.new(0.4, 0.85, 0.5), Offset = Vector3.new(0, 0.2, -0.1) },
	{ Name = "Tip", Size = Vector3.new(0.72, 0.6, 0.75), Offset = Vector3.new(0, -0.12, -0.36) },
	{ Name = "LeftSide", Size = Vector3.new(0.44, 0.42, 0.5), Offset = Vector3.new(-0.32, -0.17, -0.16) },
	{ Name = "RightSide", Size = Vector3.new(0.44, 0.42, 0.5), Offset = Vector3.new(0.32, -0.17, -0.16) },
	{ Name = "LeftNostril", Size = Vector3.new(0.2, 0.16, 0.2), Offset = Vector3.new(-0.17, -0.3, -0.55), Dark = true },
	{ Name = "RightNostril", Size = Vector3.new(0.2, 0.16, 0.2), Offset = Vector3.new(0.17, -0.3, -0.55), Dark = true },
}

local function addNose(character: Model)
	local head = character:WaitForChild("Head", 10)
	if not head or not head:IsA("BasePart") or character:FindFirstChild("BigNose") then
		return
	end
	local face = head:FindFirstChild("FaceFrontAttachment")
	local center = if face and face:IsA("Attachment") then face.CFrame else CFrame.new(0, 0, -head.Size.Z / 2)
	local scale = head.Size.Y / 1.2

	local nose = Instance.new("Model")
	nose.Name = "BigNose"
	for _, piece in NOSE_PIECES do
		local part = Instance.new("Part")
		part.Name = piece.Name
		part.Size = piece.Size * scale
		part.Color = if piece.Dark then Color3.fromRGB(70, 30, 30) else head.Color
		part.Material = Enum.Material.SmoothPlastic
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Massless = true
		part.CastShadow = false
		part.CollisionGroup = "Characters"
		part:SetAttribute("Offset", piece.Offset * scale)

		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = part

		local weld = Instance.new("Weld")
		weld.Part0 = head
		weld.Part1 = part
		weld.C0 = center * CFrame.new(piece.Offset * scale)
		weld.Parent = part
		part.Parent = nose
	end
	nose.Parent = character
end

local function onCharacter(character: Model)
	local function prepare(item: Instance)
		if item:IsA("BasePart") then
			item.CollisionGroup = "Characters"
		end
	end
	character.DescendantAdded:Connect(prepare)
	for _, item in character:GetDescendants() do
		prepare(item)
	end
	addNose(character)
end

local function onPlayer(player: Player)
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		onCharacter(player.Character)
	end
end

Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayer, player)
end
