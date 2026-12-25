-- Turns the dressed characters in ServerStorage.DoorCast (made by tools/build_people.luau) into visitors and monsters.
local CollectionService = game:GetService("CollectionService")
local PhysicsService = game:GetService("PhysicsService")
local store = game:GetService("ServerStorage")
local rgb, V, CF, A = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local rad = math.rad
local Rigs = {}
local TRUE_FORM = { mimic = true, smiler = true, long = true, crawler = true }

-- Makes limbs longer or thinner. Joints sit on attachments, so moving those keeps the body together.
function Rigs.stretch(m, sizes)
	for name, k in sizes do
		local p = m[name]
		p.Size *= k
		for _, a in p:GetChildren() do if a:IsA("Attachment") then a.Position *= k end end
	end
end
function Rigs.limbs(arm, leg, body)
	local t = { UpperTorso = body, LowerTorso = body }
	for _, side in { "Left", "Right" } do
		t[side .. "UpperArm"], t[side .. "LowerArm"] = arm, arm
		t[side .. "UpperLeg"], t[side .. "LowerLeg"] = leg, leg
	end
	return t
end
-- Puts every piece where its joints say it goes, in the pose the joints ask for
function Rigs.settle(m)
	local done, again = { [m.HumanoidRootPart] = true }, true
	local joints, welds = {}, {}
	for _, d in m:GetDescendants() do if d:IsA("AnimationConstraint") then table.insert(joints, d) elseif d:IsA("Weld") then table.insert(welds, d) end end
	while again do
		again = false
		for _, j in joints do
			local a, b = j.Attachment0, j.Attachment1
			if done[a.Parent] and not done[b.Parent] then
				b.Parent.CFrame = a.Parent.CFrame * a.CFrame * (j:GetAttribute("Pose") or CF()) * b.CFrame:Inverse()
				done[b.Parent], again = true, true
			end
		end
		for _, w in welds do
			local a, b = w.Part0, w.Part1
			if a and b and done[b] and not done[a] then a.CFrame = b.CFrame * w.C1 * w.C0:Inverse() done[a], again = true, true
			elseif a and b and done[a] and not done[b] then b.CFrame = a.CFrame * w.C0 * w.C1:Inverse() done[b], again = true, true end
		end
	end
end
-- How high the middle of the body is above the soles
function Rigs.height(m)
	local low = math.huge
	for _, side in { "Left", "Right" } do local f = m[side .. "Foot"] low = math.min(low, f.Position.Y - f.Size.Y / 2) end
	return m.HumanoidRootPart.Position.Y - low
end

local function frame(parent, x, y, w, h, color, round)
	local f = Instance.new("Frame")
	f.AnchorPoint, f.Position, f.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(x, y), UDim2.fromScale(w, h)
	f.BackgroundColor3, f.BorderSizePixel, f.Parent = color, 0, parent
	local c = Instance.new("UICorner")
	c.CornerRadius, c.Parent = UDim.new(round or 1, 0), f
	return f
end

-- The Smiler's mouth. Below 1 shows nothing, so its face is the ordinary one.
function Rigs.face(model, mouth)
	local face = model:FindFirstChild("Face")
	if not face then return end
	local gui = face.Gui
	gui:ClearAllChildren()
	if mouth < 1 then return end
	local ink, white = rgb(20, 8, 10), rgb(250, 246, 236)
	local w, h = 0.35 + mouth * 0.2, 0.1 + mouth * 0.08
	local m = frame(gui, 0.5, 0.74, w, h, ink, 0.45)
	frame(m, 0.5, 0.5, 0.94, 0.74, white, 0.4)
	for i = 1, 3 + mouth * 2 do frame(m, i / (4 + mouth * 2), 0.5, 0.015, 0.76, ink, 0) end
	frame(m, 0.5, 0.5, 0.94, 0.06, ink, 0)
	if mouth >= 3 then for _, s in { -1, 1 } do
		frame(gui, 0.5 + s * 0.2, 0.42, 0.26, 0.24, ink)
		frame(gui, 0.5 + s * 0.2, 0.42, 0.06, 0.06, white)
	end end
	gui.LightInfluence = mouth >= 3 and 0.35 or 1
end

-- "o" is where the hand is, or halfway between both hands
local function item(kind, add, o)
	local wood, brass = rgb(98, 58, 40), rgb(176, 141, 91)
	if kind == "pie" then
		o *= A(math.rad(-38), 0, 0) -- tipped forward, to show what it is
		add("Tin", V(0.35, 1.3, 1.3), o * A(0, 0, math.rad(90)), rgb(170, 172, 176), M.Metal, "Cylinder")
		add("Crust", V(0.3, 1.16, 1.16), o * CF(0, 0.22, 0) * A(0, 0, math.rad(90)), rgb(206, 142, 74), M.Sand, "Cylinder")
		for i = -1, 1 do
			local w = i == 0 and 1.12 or 0.9
			add("Lattice", V(w, 0.07, 0.12), o * CF(0, 0.38, i * 0.3), rgb(172, 106, 50), M.Sand)
			add("Lattice", V(0.12, 0.08, w), o * CF(i * 0.3, 0.385, 0), rgb(160, 96, 44), M.Sand)
		end
	elseif kind == "umbrella" then
		local u = o * A(0, 0, math.rad(152)) * CF(1.5, 0, 0) -- rolled up, held by the handle and laid across the body
		add("Shaft", V(3.3, 0.1, 0.1), u, rgb(40, 34, 32), M.Metal, "Cylinder")
		for i, w in { 0.24, 0.36, 0.42, 0.36, 0.22 } do add("Canopy", V(0.42, w, w), u * CF(-1.35 + i * 0.4, 0, 0), rgb(32, 116, 128), M.Fabric, "Cylinder") end
		add("Handle", V(0.6, 0.18, 0.18), u * CF(-1.5, 0, 0), wood, M.Wood, "Cylinder")
		add("Hook", V(0.18, 0.5, 0.18), u * CF(-1.75, 0.2, 0), wood, M.Wood)
	elseif kind == "pizza" then
		o *= A(math.rad(-38), 0, 0)
		add("Box", V(2, 0.35, 2), o * CF(0, 0, -0.2), rgb(214, 188, 142), M.Cardboard)
		add("Label", V(0.06, 1.35, 1.35), o * CF(0, 0.19, -0.2) * A(0, 0, math.rad(90)), rgb(226, 170, 70), nil, "Cylinder")
		add("Sauce", V(0.06, 1.1, 1.1), o * CF(0, 0.21, -0.2) * A(0, 0, math.rad(90)), rgb(190, 54, 46), nil, "Cylinder")
		for _, d in { { -0.2, -0.05 }, { 0.22, -0.4 }, { 0.1, 0.1 }, { -0.15, -0.5 } } do add("Slice", V(0.06, 0.26, 0.26), o * CF(d[1], 0.23, d[2]) * A(0, 0, math.rad(90)), rgb(236, 190, 90), nil, "Cylinder") end
	elseif kind == "parcel" then
		add("Box", V(1.7, 1.3, 1.3), o, rgb(168, 124, 78), M.Cardboard)
		add("Tape", V(0.3, 1.34, 1.34), o, rgb(222, 200, 158))
	elseif kind == "radio" then
		add("Radio", V(0.5, 0.95, 0.34), o * CF(0, 0.3, -0.12), rgb(34, 36, 40))
		add("Grille", V(0.34, 0.3, 0.06), o * CF(0, 0.12, -0.28), rgb(84, 88, 92), M.DiamondPlate)
		add("Aerial", V(0.07, 0.75, 0.07), o * CF(0.17, 1.1, -0.12), rgb(120, 124, 128), M.Metal)
		add("Led", V(0.1, 0.1, 0.05), o * CF(-0.13, 0.62, -0.29), rgb(110, 230, 140), M.Neon)
	elseif kind == "clipboard" then
		o *= CF(0, 0.3, 0) * A(-0.5, 0, 0) -- every piece is placed on the board itself
		add("Board", V(1.2, 1.6, 0.1), o, wood, M.Wood)
		add("Sheet", V(1, 1.35, 0.12), o * CF(0, -0.06, 0), rgb(242, 236, 222))
		add("Clip", V(0.5, 0.2, 0.18), o * CF(0, 0.72, 0), brass, M.Metal)
	elseif kind == "aid" then
		o *= CF(0, -0.72, 0)
		add("Case", V(1.6, 1, 0.7), o * CF(0, -0.1, 0), rgb(236, 234, 226))
		add("Grip", V(0.8, 0.13, 0.13), o * CF(0, 0.72, 0), rgb(60, 60, 64))
		for _, x in { -0.34, 0.34 } do add("Post", V(0.12, 0.36, 0.13), o * CF(x, 0.54, 0), rgb(60, 60, 64)) end
		for _, s in { V(0.62, 0.2, 0.74), V(0.2, 0.62, 0.74) } do add("Cross", s, o * CF(0, -0.1, 0), rgb(190, 40, 44)) end
	elseif kind == "flowers" then
		o *= A(rad(-14), 0, rad(-8))
		add("Paper", V(0.75, 0.42, 0.42), o * CF(0, 0.22, 0) * A(0, 0, rad(90)), rgb(206, 186, 150), nil, "Cylinder")
		add("Wrap", V(0.4, 0.62, 0.62), o * CF(0, 0.55, 0) * A(0, 0, rad(90)), rgb(222, 204, 168), nil, "Cylinder")
		add("Stems", V(0.6, 0.18, 0.18), o * CF(0, -0.35, 0) * A(0, 0, rad(90)), rgb(66, 104, 58), nil, "Cylinder")
		add("Green", V(0.16, 0.7, 0.7), o * CF(0, 0.78, 0) * A(0, 0, rad(90)), rgb(58, 92, 52), M.Grass, "Cylinder")
		for i = 0, 12 do -- small heads, packed close
			local a, r = i * 2.4, 0.09 * math.sqrt(i) + (i > 0 and 0.02 or 0)
			local b = add("Flower", V(0.21, 0.21, 0.21), o * CF(math.cos(a) * r, 1.02 - r * 0.5, math.sin(a) * r), ({ rgb(236, 228, 214), rgb(178, 52, 76), rgb(222, 150, 160) })[i % 3 + 1], M.Fabric)
			b.Shape = Enum.PartType.Ball
		end
	elseif kind == "wreath" then
		for i = 0, 11 do
			local a = i / 12 * math.pi * 2
			add("Leaves", V(0.5, 0.42, 0.38), o * CF(math.cos(a) * 0.72, 0.35 + math.sin(a) * 0.72, -0.1) * A(0, 0, a + math.pi / 2), i % 2 == 0 and rgb(44, 78, 48) or rgb(58, 94, 56), M.Grass)
		end
		add("Bow", V(0.6, 0.26, 0.5), o * CF(0, -0.36, -0.12), rgb(120, 26, 36), M.Fabric)
	elseif kind == "candle" then
		add("Dish", V(0.1, 0.8, 0.8), o * A(0, 0, rad(90)), brass, M.Metal, "Cylinder")
		add("Wax", V(0.8, 0.28, 0.28), o * CF(0, 0.44, 0) * A(0, 0, rad(90)), rgb(236, 226, 200), nil, "Cylinder")
		local g = add("Flame", V(0.13, 0.26, 0.13), o * CF(0, 1, 0), rgb(255, 196, 96), M.Neon)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Parent = rgb(255, 180, 90), 7, 0.7, g
	elseif kind == "toolbox" then
		o *= CF(0, -0.75, 0) -- hangs from its grip
		add("Box", V(1.9, 0.9, 0.9), o * CF(0, -0.2, 0), rgb(176, 48, 44), M.Metal)
		add("Lid", V(1.95, 0.15, 0.95), o * CF(0, 0.3, 0), rgb(120, 32, 32), M.Metal)
		add("Grip", V(1, 0.14, 0.14), o * CF(0, 0.75, 0), rgb(40, 40, 44), M.Metal)
		for _, x in { -0.45, 0.45 } do
			add("Post", V(0.12, 0.4, 0.14), o * CF(x, 0.55, 0), rgb(40, 40, 44), M.Metal)
			add("Latch", V(0.24, 0.34, 0.08), o * CF(x, 0.18, -0.47), rgb(190, 192, 196), M.Metal)
		end
	elseif kind == "lantern" then
		o *= CF(0, -0.75, 0)
		add("Base", V(0.8, 0.2, 0.8), o * CF(0, -0.6, 0), rgb(48, 46, 50), M.Metal)
		local g = add("Glow", V(0.55, 0.8, 0.55), o * CF(0, -0.1, 0), rgb(255, 208, 120), M.Neon)
		add("Cap", V(0.8, 0.2, 0.8), o * CF(0, 0.4, 0), rgb(48, 46, 50), M.Metal)
		add("Ring", V(0.5, 0.1, 0.1), o * CF(0, 0.75, 0), rgb(48, 46, 50), M.Metal)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Parent = rgb(255, 196, 110), 8, 0.8, g
	end
end

-- How the arms are held: shoulder and elbow bend in degrees, and how far the hand turns in
local POSE = {
	hang = { 14, 58, 4 }, -- something with a handle, held out in front
	raise = { 14, 82, 6 }, -- something small, held up in one hand
	both = { 26, 66, 15 }, -- something wide, in both hands
	phone = { 34, 128, 14 }, -- a receiver at the ear
}
local WAY = { umbrella = "raise", radio = "raise", flowers = "raise", candle = "raise", toolbox = "hang", lantern = "hang", aid = "hang" }
local BANDS = { rgb(178, 34, 36), rgb(232, 232, 226) } -- Officer Reed's armbands
PhysicsService:RegisterCollisionGroup("Limbs") -- only the middle of a body bumps into things
PhysicsService:CollisionGroupSetCollidable("Limbs", "Default", false)
PhysicsService:CollisionGroupSetCollidable("Limbs", "Limbs", false)
PhysicsService:RegisterCollisionGroup("Girth") -- keeps walls at arm's length, but people can still squeeze past each other
PhysicsService:CollisionGroupSetCollidable("Girth", "Girth", false)
PhysicsService:CollisionGroupSetCollidable("Girth", "Limbs", false)
-- An unseen ring round the chest, so that arms and shoulders stop at a wall and don't come out of the other side.
function Rigs.girth(c, wide)
	local root = c:FindFirstChild("HumanoidRootPart")
	if not root or c:FindFirstChild("Girth") then return end
	local p = Instance.new("Part")
	p.Name, p.Shape, p.Size, p.Transparency, p.Massless, p.CanTouch, p.CanQuery, p.CastShadow = "Girth", Enum.PartType.Cylinder, V(2.6, wide, wide), 1, true, false, false, false
	p.CustomPhysicalProperties = PhysicalProperties.new(0.01, 0, 0, 100, 100)
	p.CollisionGroup = "Girth"
	local at = CF(0, 0.5, 0) * A(0, 0, math.pi / 2)
	p.CFrame = root.CFrame * at
	local w = Instance.new("Weld")
	w.Part0, w.Part1, w.C0, w.Parent = root, p, at, p
	p.Parent = c
end

-- Returns a standing character. Its pivot is 3 studs above its soles, whatever its height.
-- "tall" gives the Long Guest's real height while keeping its disguise; "phone" puts a receiver in the left hand.
function Rigs.build(look, carrying, tall, wear)
	local cast = store:WaitForChild("DoorCast")
	local model = (cast:FindFirstChild(look .. (wear or 1)) or cast:FindFirstChild(look) or cast.mimic):Clone()
	model.Name = "Visitor"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	model:SetAttribute("Look", look)
	model:SetAttribute("Crawl", look == "crawler" or nil)
	local root, human = model.HumanoidRootPart, model:FindFirstChildOfClass("Humanoid")
	model.PrimaryPart = root
	human.AutomaticScalingEnabled = false
	if tall == true then Rigs.stretch(model, Rigs.limbs(V(0.95, 1.4, 0.95), V(0.95, 1.6, 0.95), V(1, 1.2, 1))) end
	root.CFrame = CF(0, 3, 0)
	Rigs.settle(model)
	local feet = Rigs.height(model)
	root.PivotOffset = CF(0, 3 - feet, 0)
	model:SetAttribute("Feet", feet)
	human.HipHeight = feet - root.Size.Y / 2
	human.EvaluateStateMachine = false -- nothing to work out until it walks by itself

	local function pose(side, way)
		local p, turn = POSE[way], side == "Right" and 1 or -1
		model[side .. "UpperArm"][side .. "Shoulder"]:SetAttribute("Pose", A(0, rad(p[3] * turn), 0) * A(rad(p[1]), 0, 0))
		model[side .. "LowerArm"][side .. "Elbow"]:SetAttribute("Pose", A(rad(p[2]), 0, 0))
		model[side .. "Hand"][side .. "Wrist"]:SetAttribute("Pose", CF())
	end
	local way = carrying and (WAY[carrying] or "both") or tall == "phone" and "phone"
	if way == "both" then pose("Left", way) end
	if way == "phone" then pose("Left", way) elseif way then pose("Right", way) end
	if way then Rigs.settle(model) end

	local function make(to, name, sz, cf, color, mat, shape)
		local p = Instance.new("Part")
		p.Name, p.Size, p.CFrame, p.Color, p.Material = name, sz, cf, color, mat or M.SmoothPlastic
		if shape == "Cylinder" then p.Shape = Enum.PartType.Cylinder end
		p.Massless = true
		local w = Instance.new("Weld")
		w.Part0, w.Part1, w.C0, w.Parent = to, p, to.CFrame:ToObjectSpace(cf), p
		p.Parent = model
		return p
	end
	if look == "reed" then
		for _, side in { "LeftUpperArm", "RightUpperArm" } do
			local arm = model[side]
			make(arm, "Band", V(0.3, arm.Size.Z + 0.05, arm.Size.X + 0.05), arm.CFrame * CF(0, -arm.Size.Y * 0.12, 0) * A(0, 0, math.pi / 2), BANDS[wear or 1], M.Fabric, "Cylinder")
		end
	end
	if not TRUE_FORM[look] then
		local h = model.Head
		local plate = make(h, "Face", V(h.Size.X, h.Size.X, 0.05), h.CFrame * CF(0, -0.02, -h.Size.Z * 0.5 - 0.03), rgb(0, 0, 0))
		plate.Transparency = 1
		local gui = Instance.new("SurfaceGui")
		gui.Name, gui.Face, gui.SizingMode, gui.PixelsPerStud, gui.Parent = "Gui", Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.PixelsPerStud, 200, plate
	end
	local function grip(side) local h = model[side .. "Hand"] return (h.CFrame * CF(0, -h.Size.Y * 0.14, 0)).Position end -- the palm, not the fingertips
	if way == "phone" then
		local h, black = CF(grip("Left")) * A(rad(-20), 0, 0), rgb(24, 22, 24)
		make(model.LeftHand, "Receiver", V(0.12, 0.7, 0.16), h, black)
		for _, y in { -0.32, 0.32 } do make(model.LeftHand, "Receiver", V(0.22, 0.16, 0.22), h * CF(0.06, y, 0), black) end
	elseif way then
		local at, to = grip("Right"), model.RightHand
		if way == "both" then at, to = at:Lerp(grip("Left"), 0.5) + V(0, 0.05, -0.15), model.UpperTorso end
		item(carrying, function(...) return make(to, ...) end, CF(at))
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanQuery, d.CanTouch, d.CanCollide, d.Anchored = false, false, d == root, d == root
			if d ~= root then d.CollisionGroup = "Limbs" end
		end
	end
	CollectionService:AddTag(model, "Rig")
	return model
end

-- A mimic keeps wearing what it took: the hat, cap or scarf of the neighbour it pretended to be
function Rigs.dressAs(m, who, wear)
	local from = store.DoorCast:FindFirstChild(who .. (wear or 1))
	if not from then return end
	for _, a in from:GetChildren() do
		if not a:IsA("Accessory") or a.AccessoryType ~= Enum.AccessoryType.Hat and a.AccessoryType ~= Enum.AccessoryType.Neck then continue end
		local w = a.Handle:FindFirstChildWhichIsA("Weld", true)
		local to = w and m:FindFirstChild((w.Part0 == a.Handle and w.Part1 or w.Part0).Name)
		if not to then continue end
		local at = (w.Part0 == a.Handle and w.Part1 or w.Part0).CFrame:ToObjectSpace(a.Handle.CFrame)
		local h = a.Handle:Clone()
		for _, d in h:GetDescendants() do if d:IsA("Weld") or d:IsA("Attachment") or d:IsA("LuaSourceContainer") then d:Destroy() end end
		h.Color = h.Color:Lerp(rgb(0, 0, 0), 0.45)
		for _, d in h:GetDescendants() do if d:IsA("SpecialMesh") then d.VertexColor *= 0.45 elseif d:IsA("SurfaceAppearance") then d.Color = rgb(115, 110, 108) end end
		h.Anchored, h.CanCollide, h.CanQuery, h.CanTouch, h.Massless, h.CollisionGroup = false, false, false, false, true, "Limbs"
		h.CFrame = to.CFrame * at
		local n = Instance.new("Weld")
		n.Part0, n.Part1, n.C0, n.Parent = to, h, at, h
		h.Parent = m
	end
end
-- Black smoke comes off a monster wherever it goes
function Rigs.haunt(m)
	for name, rate in { UpperTorso = 16, Head = 7, LeftHand = 6, RightHand = 6 } do
		local e = Instance.new("ParticleEmitter")
		e.Name, e.Texture, e.Rate, e.Parent = "Smoke", "rbxasset://textures/particles/smoke_main.dds", rate, m[name]
		e.Color, e.LightInfluence, e.LightEmission = ColorSequence.new(rgb(4, 3, 5)), 0, 0
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 2.1) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.45), NumberSequenceKeypoint.new(1, 1) })
		e.Lifetime, e.Speed, e.SpreadAngle, e.RotSpeed, e.Rotation = NumberRange.new(0.9, 1.9), NumberRange.new(0.2, 0.9), Vector2.new(180, 180), NumberRange.new(-30, 30), NumberRange.new(0, 360)
		e.Acceleration, e.ZOffset = V(0, -0.7, 0), -0.4
	end
	local at = Instance.new("Attachment") -- just enough cold light to make out the face
	at.Name, at.Position, at.Parent = "Pallor", V(0, -0.5, -2), m.Head
	local l = Instance.new("PointLight")
	l.Color, l.Brightness, l.Range, l.Parent = rgb(170, 190, 215), 1.6, 5, at
end

-- Lets a standing character walk by itself.
function Rigs.wake(model, speed)
	local h = model:FindFirstChildOfClass("Humanoid")
	h.WalkSpeed = speed
	for _, s in { "Climbing", "Swimming", "FallingDown", "Ragdoll", "Dead", "Jumping" } do h:SetStateEnabled(Enum.HumanoidStateType[s], false) end
	h.EvaluateStateMachine = true
	Rigs.girth(model, 3.2)
	model.PrimaryPart.Anchored = false
	model.PrimaryPart:SetNetworkOwner(nil)
	return h
end

return Rigs
