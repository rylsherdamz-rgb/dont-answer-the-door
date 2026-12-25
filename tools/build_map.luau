-- Builds the whole house and garden from parts. Safe to run again: it replaces Workspace.Map.
local Lighting = game:GetService("Lighting")
local CollectionService = game:GetService("CollectionService")
local SoundService = game:GetService("SoundService")
local M = Enum.Material
local rgb = Color3.fromRGB
local old = workspace:FindFirstChild("Map")
if old then old:Destroy() end
local map = Instance.new("Folder")
map.Name = "Map"

local group
local function section(name)
	group = Instance.new("Model")
	group.Name = name
	group.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	group.Parent = map
	return group
end
local function P(name, size, cf, color, mat, props)
	local p = Instance.new("Part")
	p.Name, p.Size, p.Color, p.Material = name, size, color, mat or M.SmoothPlastic
	p.CFrame = typeof(cf) == "Vector3" and CFrame.new(cf) or cf
	p.Anchored = true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in props or {} do p[k] = v end
	p.Parent = group
	return p
end
local V, CF = Vector3.new, CFrame.new
local cyl = Enum.PartType.Cylinder
local ball = Enum.PartType.Ball
local up = CFrame.Angles(0, 0, math.rad(90))
local function light(part, class, color, range, brightness, house)
	local l = Instance.new(class)
	l.Color, l.Range, l.Brightness, l.Shadows = color, range, brightness, true
	l.Parent = part
	if house then CollectionService:AddTag(l, "HouseLight") CollectionService:AddTag(part, "HouseBulb") end
	return l
end
local function prompt(part, name, action, object, hold, dist)
	local p = Instance.new("ProximityPrompt")
	p.Name, p.ActionText, p.ObjectText, p.HoldDuration = name, action, object, hold or 0
	p.MaxActivationDistance, p.RequiresLineOfSight = dist or 9, false
	p.Parent = part
	CollectionService:AddTag(p, "Station")
	return p
end

-- Creator Store models live in ServerStorage.Store with every script removed (ids in tools/ASSETS.md).
local Store = game:GetService("ServerStorage"):FindFirstChild("Store")
local function inner(m) while #m:GetChildren() == 1 and m:GetChildren()[1]:IsA("Model") do m = m:GetChildren()[1] end return m end
-- Stands a copy on the floor at pos, turned to yaw degrees. "tip" stands up models that were saved lying down.
local function place(source, pos, yaw, scale, tip)
	if not source then warn("Missing store model near", pos) return end
	local c = source:Clone()
	if c:IsA("BasePart") then local h = Instance.new("Model") c.Parent = h c = h end
	for _, d in c:GetDescendants() do if d:IsA("BasePart") and d.Transparency >= 1 then d:Destroy() end end
	if scale then c:ScaleTo(c:GetScale() * scale) end
	local lo, hi = Vector3.one * math.huge, Vector3.one * -math.huge
	local cf = c:GetBoundingBox()
	local turn = CFrame.Angles(0, math.rad(yaw or 0), 0) * (tip or CFrame.new())
	local rot = turn * cf.Rotation:Inverse()
	c:PivotTo(rot * c:GetPivot().Rotation + rot * (c:GetPivot().Position - cf.Position))
	for _, d in c:GetDescendants() do if d:IsA("BasePart") then
		d.Anchored = true
		local s, x, y, z = d.Size / 2, d.CFrame.RightVector, d.CFrame.UpVector, d.CFrame.LookVector
		local e = V(math.abs(x.X) * s.X + math.abs(y.X) * s.Y + math.abs(z.X) * s.Z, math.abs(x.Y) * s.X + math.abs(y.Y) * s.Y + math.abs(z.Y) * s.Z, math.abs(x.Z) * s.X + math.abs(y.Z) * s.Y + math.abs(z.Z) * s.Z)
		lo, hi = lo:Min(d.Position - e), hi:Max(d.Position + e)
	end end
	c:PivotTo(c:GetPivot() + pos - V((lo.X + hi.X) / 2, lo.Y, (lo.Z + hi.Z) / 2))
	c.Parent = group
	return c
end
local lounge, decor, kitchen = inner(Store.Lounge):GetChildren(), inner(Store.Furniture):GetChildren(), inner(Store.Kitchen)

-- Something that can be knocked over. The game puts it all back before the next night.
local function loose(p, density)
	p.Anchored, p.CanCollide = false, true
	p.CustomPhysicalProperties = PhysicalProperties.new(density or 0.6, 0.55, 0.2)
	CollectionService:AddTag(p, "Loose")
	return p
end

-- One panel of the store curtain, stretched to fit: "cf" is its middle, facing the room
local function drape(name, cf, wide, tall)
	local c = Store.Curtain:FindFirstChildWhichIsA("MeshPart", true):Clone()
	c.Name, c.Size, c.CFrame, c.Color, c.Material = name, V(wide, tall, 0.5), cf, rgb(98, 30, 40), M.Fabric
	c.Anchored, c.CanCollide, c.CanQuery, c.DoubleSided = true, false, false, true
	c.Parent = group
	CollectionService:AddTag(c, "Drape")
	return c
end

local WOOD, DARK, TRIM = rgb(104, 68, 50), rgb(74, 48, 40), rgb(222, 208, 188)
local RED, SIDING, BRASS = rgb(116, 62, 62), rgb(116, 128, 132), rgb(176, 141, 91)
local GREEN, CREAM, BLUE, OCHRE = rgb(84, 98, 84), rgb(196, 180, 150), rgb(72, 84, 112), rgb(150, 118, 78)

-- Walls: axis "x" runs along X at z = fixed. Openings are {center, width, bottom, top}.
local function wall(axis, fixed, a, b, openings, colNeg, colPos)
	table.sort(openings, function(p, q) return p[1] < q[1] end)
	local function seg(from, to, y0, y1)
		if to - from < 0.05 or y1 - y0 < 0.05 then return end
		for side, col in { [-1] = colNeg, [1] = colPos } do
			local len, h, mid, y = to - from, y1 - y0, (from + to) / 2, (y0 + y1) / 2
			local off = fixed + side * 0.25
			local mat = col == SIDING and M.WoodPlanks or M.Plaster
			if axis == "x" then P("Wall", V(len, h, 0.5), V(mid, y, off), col, mat)
			else P("Wall", V(0.5, h, len), V(off, y, mid), col, mat) end
			if y0 == 1 and y1 > 8 and col ~= SIDING then
				local o2 = fixed + side * 0.55
				local size = axis == "x" and V(len, 3.4, 0.12) or V(0.12, 3.4, len)
				local rail = axis == "x" and V(len, 0.25, 0.25) or V(0.25, 0.25, len)
				local pos = axis == "x" and V(mid, 2.7, o2) or V(o2, 2.7, mid)
				P("Wainscot", size, pos, DARK, M.WoodPlanks, { CanCollide = false })
				P("Rail", rail, pos + V(0, 1.75, 0), WOOD, M.Wood, { CanCollide = false })
			end
		end
	end
	local at = a
	for _, o in openings do
		local l, r = o[1] - o[2] / 2, o[1] + o[2] / 2
		seg(at, l, 1, 13)
		seg(l, r, 1, o[3])
		seg(l, r, o[4], 13)
		-- frame
		local h, y = o[4] - o[3], (o[3] + o[4]) / 2
		for _, x in { l, r } do
			if axis == "x" then P("Frame", V(0.4, h, 1.4), V(x, y, fixed), TRIM, M.SmoothPlastic)
			else P("Frame", V(1.4, h, 0.4), V(fixed, y, x), TRIM, M.SmoothPlastic) end
		end
		if axis == "x" then P("Frame", V(o[2] + 0.8, 0.4, 1.4), V(o[1], o[4], fixed), TRIM, M.SmoothPlastic)
		else P("Frame", V(1.4, 0.4, o[2] + 0.8), V(fixed, o[4], o[1]), TRIM, M.SmoothPlastic) end
		if o[3] > 1 then
			local g = axis == "x" and V(o[2], h, 0.15) or V(0.15, h, o[2])
			local p = axis == "x" and V(o[1], y, fixed) or V(fixed, y, o[1])
			P("Glass", g, p, rgb(60, 80, 96), M.Fabric, { Transparency = 0.86 }) -- not real glass: that throws back the lamps and hides what is outside
			P("Sill", axis == "x" and V(o[2] + 1, 0.3, 1.8) or V(1.8, 0.3, o[2] + 1), p - V(0, h / 2, 0), TRIM, M.SmoothPlastic)
			P("Bar", axis == "x" and V(0.2, h, 0.3) or V(0.3, h, 0.2), p, TRIM, M.SmoothPlastic)
			P("Bar", axis == "x" and V(o[2], 0.2, 0.3) or V(0.3, 0.2, o[2]), p, TRIM, M.SmoothPlastic)
		end
		at = r
	end
	seg(at, b, 1, 13)
end

section("Shell")
P("Floor", V(57, 1, 45), V(0, 0.5, 0), WOOD, M.WoodPlanks)
P("Ceiling", V(57, 1, 45), V(0, 13.5, 0), rgb(150, 138, 124), M.Plaster)
wall("x", -22, -28.5, -6, { { -17, 8, 5, 10 } }, SIDING, GREEN)
wall("x", -22, -6, 6, { { 0, 5, 1, 10 } }, SIDING, RED)
wall("x", -22, 6, 28.5, { { 18, 8, 5, 10 } }, SIDING, CREAM)
wall("x", 22, -28.5, 28.5, { { -17, 8, 5, 10 }, { 17, 6, 6, 10 } }, BLUE, SIDING)
wall("z", -28, -22, 22, { { -11, 7, 5, 10 }, { 12, 7, 5, 10 } }, SIDING, GREEN)
wall("z", 28, -22, 22, { { -11, 7, 5, 10 } }, CREAM, SIDING)
wall("z", -6, -21.5, 21.5, { { -11, 6, 1, 10 }, { 11, 6, 1, 10 } }, GREEN, RED)
wall("z", 6, -21.5, 21.5, { { -11, 6, 1, 10 }, { 11, 6, 1, 10 } }, RED, CREAM)
wall("x", 0, -27.5, -6.5, { { -21, 6, 1, 10 } }, GREEN, BLUE)
wall("x", 0, 6.5, 27.5, { { 21, 6, 1, 10 } }, CREAM, OCHRE)
-- Roof and gables
local rise, run = 13, 26
local slope = math.sqrt(rise ^ 2 + run ^ 2)
for _, s in { -1, 1 } do
	P("Roof", V(62, 0.8, slope), CF(0, 14 + rise / 2, s * run / 2) * CFrame.Angles(s * math.atan(rise / run), 0, 0), rgb(58, 44, 50), M.Slate)
	for _, x in { -28, 28 } do
		local w = Instance.new("WedgePart")
		w.Name, w.Anchored, w.Color, w.Material = "Gable", true, SIDING, M.WoodPlanks
		w.Size = V(1, 11, 22)
		w.CFrame = CF(x, 19.5, s * 11) * CFrame.Angles(0, s == 1 and math.pi or 0, 0)
		w.Parent = group
	end
end
for _, s in { -1, 1 } do P("Eave", V(56, 2.6, 0.8), V(0, 14.4, s * 21.9), SIDING, M.WoodPlanks) end
P("Chimney", V(4, 12, 4), V(-18, 24, 6), rgb(38, 26, 26), M.Brick)

section("Porch")
P("Deck", V(26, 1, 11), V(0, 0.5, -28), rgb(112, 84, 68), M.WoodPlanks)
P("PorchRoof", V(28, 0.7, 13), CF(0, 12.6, -28.5) * CFrame.Angles(math.rad(-8), 0, 0), rgb(58, 44, 50), M.Slate)
for i = 1, 2 do P("Step", V(8, 0.5, 1.6), V(0, 0.75 - i * 0.25, -33.4 - i * 1.4), rgb(100, 76, 62), M.WoodPlanks) end
for _, x in { -12.4, -5.2, 5.2, 12.4 } do
	P("Post", V(0.8, 11, 0.8), V(x, 6.4, -33), TRIM, M.SmoothPlastic)
	P("PostCap", V(1.2, 0.4, 1.2), V(x, 1.4, -33), TRIM, M.SmoothPlastic)
end
for _, s in { -1, 1 } do
	P("Railing", V(7.2, 0.3, 0.4), V(s * 8.8, 4, -33), TRIM, M.SmoothPlastic)
	for i = 0, 5 do P("Baluster", V(0.25, 2.8, 0.25), V(s * (6 + i * 1.1), 2.5, -33), TRIM, M.SmoothPlastic) end
	P("Railing", V(0.4, 0.3, 10), V(s * 12.4, 4, -28), TRIM, M.SmoothPlastic)
end
P("Doormat", V(4.4, 0.12, 2.6), V(0, 1.06, -24.6), rgb(84, 60, 44), M.Fabric)
local lamp = P("PorchLamp", V(0.8, 1.2, 0.8), V(3.7, 8.8, -23), rgb(255, 222, 170), M.Neon)
P("LampCap", V(1.1, 0.25, 1.1), V(3.7, 9.5, -23), rgb(30, 26, 28), M.Metal)
light(lamp, "PointLight", rgb(255, 224, 184), 22, 1.4, true)
-- Rocking chair
for _, x in { -9.7, -7.5 } do
	P("Rocker", V(0.25, 0.3, 3.4), V(x, 1.2, -27), DARK, M.Wood)
	P("ChairLeg", V(0.25, 2.2, 0.25), V(x, 2.3, -27.9), DARK, M.Wood)
	P("ChairLeg", V(0.25, 4.2, 0.25), V(x, 3.3, -26), DARK, M.Wood)
end
P("ChairSeat", V(2.4, 0.25, 2.2), V(-8.6, 2.6, -27), WOOD, M.Wood)
for i = 0, 4 do P("Slat", V(0.25, 2.4, 0.2), V(-9.5 + i * 0.45, 4, -26), WOOD, M.Wood) end
for _, x in { 8, 10.4 } do
	P("Pot", V(1.4, 1.5, 1.5), CF(x, 1.8, -25) * up, rgb(150, 82, 58), M.Slate, { Shape = cyl })
	P("DeadPlant", V(1.8, 1.8, 1.8), V(x, 3.2, -25), rgb(76, 70, 52), M.Grass, { Shape = ball })
end

section("Door")
local door = P("FrontDoor", V(4.6, 8.8, 0.45), V(0, 5.4, -22), rgb(122, 40, 44), M.Wood)
for _, y in { 3, 7.4 } do for _, x in { -1.1, 1.1 } do
	P("Panel", V(1.7, 2.6, 0.6), V(x, y, -22), rgb(100, 32, 38), M.Wood, { CanCollide = false })
end end
P("Peephole", V(0.7, 0.45, 0.45), CF(0, 6.1, -22) * CFrame.Angles(0, math.rad(90), 0), BRASS, M.Metal, { Shape = cyl })
P("Knob", V(0.5, 0.5, 0.5), V(1.8, 4.9, -21.5), BRASS, M.Metal, { Shape = ball })
P("Knocker", V(1, 0.3, 0.3), V(0, 7.2, -22.4), BRASS, M.Metal)
P("Bolt", V(1.2, 0.25, 0.3), V(1.8, 5.8, -21.6), BRASS, M.Metal)
local doorStation = P("DoorStation", V(4, 4, 1), V(0, 5, -20.8), RED, nil, { Transparency = 1, CanCollide = false, CanQuery = false })
prompt(doorStation, "Peep", "Look outside", "Front door", 0, 10)
light(P("PeepCam", V(0.2, 0.2, 0.2), CF(0, 6.1, -22.8), RED, nil, { Transparency = 1, CanCollide = false, CanQuery = false }), "PointLight", rgb(170, 195, 235), 14, 0.7) -- moonlight, so faces show in a blackout
P("VisitorSpot", V(1, 0.1, 1), CF(0, 1, -29.5) * CFrame.Angles(0, math.pi, 0), RED, nil, { Transparency = 1, CanCollide = false, CanQuery = false })
P("HuntSpawn", V(1, 0.1, 1), CF(0, 1, -18) * CFrame.Angles(0, math.pi, 0), RED, nil, { Transparency = 1, CanCollide = false, CanQuery = false })

section("Hall")
P("Runner", V(5, 0.1, 36), V(0, 1.05, 1), rgb(98, 26, 36), M.Fabric)
for _, x in { -2.2, 2.2 } do P("RunnerEdge", V(0.25, 0.12, 36), V(x, 1.06, 1), BRASS, M.Fabric) end
P("Console", V(1.8, 0.3, 7), V(-4.4, 4, 1), WOOD, M.Wood)
for _, z in { -2, 4 } do P("ConsoleLeg", V(1.4, 3, 0.4), V(-4.4, 2.5, z), DARK, M.Wood) end
for i = 1, 3 do
	local z = -3 + i * 2
	P("Dish", V(0.2, 1.1, 1.1), CF(-4.4, 4.25, z) * up, BRASS, M.Metal, { Shape = cyl })
	P("Candle", V(1.4, 0.55, 0.55), CF(-4.4, 5, z) * up, rgb(236, 224, 196), M.SmoothPlastic, { Shape = cyl })
	local f = P("Flame" .. i, V(0.35, 0.7, 0.35), V(-4.4, 6, z), rgb(255, 150, 50), M.Neon, { CanCollide = false })
	Instance.new("SpecialMesh", f).MeshType = Enum.MeshType.Sphere
	light(f, "PointLight", rgb(255, 170, 90), 13, 1.1)
end
-- Grandfather clock at the end of the hall
for _, d in place(Store.Clock, V(0, 1, 19.9), 90, 1.25):GetDescendants() do
	if d:IsA("BasePart") and d.Color.R < 0.5 then d.Color = DARK end
end
local face = P("ClockFace", V(1.25, 1.25, 0.1), V(-0.1, 8.37, 19.1), CREAM, M.SmoothPlastic)
local sg = Instance.new("SurfaceGui")
sg.Face, sg.SizingMode, sg.PixelsPerStud = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.PixelsPerStud, 60
sg.Parent = face
local t = Instance.new("TextLabel")
t.Name, t.Size, t.BackgroundTransparency, t.TextScaled, t.Text = "Time", UDim2.fromScale(1, 1), 1, true, "12:00"
t.Font, t.TextColor3 = Enum.Font.Bodoni, rgb(40, 18, 20)
t.Parent = sg
for i, z in { -5, 5.5 } do
	P("PictureFrame", V(0.25, 3.2, 2.4), V(5.3, 7.4, z), BRASS, M.Wood)
	local photo = P("Picture", V(0.3, 2.7, 1.9), V(5.25, 7.4, z), rgb(96, 82, 62), M.Fabric)
	photo:SetAttribute("Who", i == 1 and "edith" or "vale1pie")
	photo:SetAttribute("Label", i == 1 and "Edith Marlow" or "Mrs. Vale") -- the game puts an old photograph in
end
local function ceilingLamp(x, z, color, range, b)
	local shade = place(Store.Pendant, V(x, 9.4, z), 0, 0.85)
	shade:PivotTo(shade:GetPivot() + V(0, 13 - (shade:GetBoundingBox().Y + shade:GetExtentsSize().Y / 2), 0)) -- up to the ceiling
	for _, d in shade:GetDescendants() do if d:IsA("BasePart") then d.CanCollide, d.CastShadow = false, false end end
	CollectionService:AddTag(shade, "Swing")
	local bulb = P("Bulb", V(0.7, 0.7, 0.7), V(x, 9.3, z), rgb(255, 224, 176), M.Neon, { Shape = ball, CanCollide = false })
	light(bulb, "PointLight", color, range, b, true)
	bulb.Parent = shade -- so the light swings with it
end
local WARM = rgb(255, 214, 168)
ceilingLamp(0, -11, WARM, 20, 0.9)
ceilingLamp(0, 12, WARM, 18, 0.7)

local function chair(x, z, yaw)
	for _, d in place(Store.Chair, V(x, 1, z), yaw, 1.05):GetDescendants() do if d:IsA("BasePart") then d.Color = rgb(150, 112, 88) loose(d) end end
end
section("LivingRoom")
P("Rug", V(11, 0.1, 8), V(-14, 1.05, -8.6), rgb(64, 78, 76), M.Fabric)
place(lounge[3], V(-12.6, 1, -4.2), 90, 0.9) -- clear of both doorways, with room to crouch behind it
place(lounge[4], V(-16.4, 1, -18.6), 0)
place(lounge[1], V(-14, 1, -9.6), 0, 0.85)
for _, d in place(lounge[8], V(-26.2, 1, -1.8), 0):GetDescendants() do
	if d:IsA("BasePart") and d.Material == M.Neon then CollectionService:AddTag(d, "HouseBulb") end
end
light(P("LampGlow", V(0.5, 0.5, 0.5), V(-26.2, 7, -1.8), rgb(255, 214, 160), M.Neon, { CanCollide = false }), "PointLight", rgb(255, 190, 120), 16, 0.9, true)
-- Camera desk by the side wall
P("Desk", V(3, 0.3, 9), V(-25.8, 4, -16), WOOD, M.Wood)
for _, z in { -20, -12 } do P("DeskSide", V(2.8, 3, 0.4), V(-25.8, 2.5, z), DARK, M.Wood) end
for i, z in { -18.8, -16, -13.2 } do
	P("Monitor", V(1.6, 2.1, 2.4), V(-26.2, 5.3, z), rgb(56, 52, 50), M.SmoothPlastic)
	local s = P("Screen" .. i, V(0.1, 1.6, 1.9), V(-25.36, 5.4, z), rgb(16, 30, 24), M.SmoothPlastic)
	do -- a dim green picture with a label and scan lines
		local g = Instance.new("SurfaceGui")
		g.Face, g.LightInfluence, g.Brightness, g.SizingMode, g.PixelsPerStud, g.Parent = Enum.NormalId.Right, 0, 1.4, Enum.SurfaceGuiSizingMode.PixelsPerStud, 60, s
		local bg = Instance.new("Frame")
		bg.Size, bg.BackgroundColor3, bg.BorderSizePixel, bg.Parent = UDim2.fromScale(1, 1), rgb(38, 66, 52), 0, g
		local shade = Instance.new("UIGradient")
		shade.Rotation, shade.Color, shade.Parent = 90, ColorSequence.new(rgb(90, 90, 90), rgb(255, 255, 255)), bg
		for l = 0, 23 do
			local f = Instance.new("Frame")
			f.Size, f.Position, f.BackgroundColor3, f.BackgroundTransparency, f.BorderSizePixel, f.Parent = UDim2.new(1, 0, 0, 1), UDim2.fromScale(0, l / 24), rgb(0, 0, 0), 0.6, 0, bg
		end
		local t = Instance.new("TextLabel")
		t.Text, t.Font, t.TextSize, t.TextColor3, t.BackgroundTransparency = "CAM " .. i, Enum.Font.Code, 16, rgb(185, 227, 196), 1
		t.Size, t.Position, t.TextXAlignment, t.Parent = UDim2.new(1, -12, 0, 20), UDim2.fromOffset(7, 5), Enum.TextXAlignment.Left, bg
	end
	light(s, "SurfaceLight", rgb(130, 215, 200), 8, 0.7, true).Face = Enum.NormalId.Right
end
P("Keyboard", V(0.9, 0.15, 2.4), V(-24.8, 4.2, -16), rgb(70, 64, 60))
chair(-22.4, -16, -90)
local camStation = P("CameraStation", V(2, 3, 6), V(-24.6, 4.5, -16), RED, nil, { Transparency = 1, CanCollide = false, CanQuery = false })
prompt(camStation, "Cameras", "Watch cameras", "Camera desk")
-- Bookcase, painting and the radio
local rng = Random.new(7)
local BOOKS = { rgb(120, 50, 52), rgb(60, 80, 92), rgb(150, 126, 84), rgb(66, 74, 56), rgb(92, 70, 96) }
place(lounge[6], V(-26.4, 1, -5.2), 90, 0.9)
P("RadioTable", V(2, 0.3, 3.4), V(-7.7, 3.6, -17), WOOD, M.Wood)
for _, z in { -18.4, -15.6 } do P("TableLeg", V(1.7, 2.5, 0.3), V(-7.7, 2.2, z), DARK, M.Wood) end
place(Store.Radio, V(-7.7, 3.75, -17), 90, 1)
light(P("RadioDial", V(0.05, 0.12, 0.6), V(-8.75, 4.4, -17), rgb(255, 190, 110), M.Neon, { CanCollide = false }), "PointLight", rgb(255, 180, 100), 6, 0.6, true)
local radio = P("RadioStation", V(1, 3, 3), V(-8.2, 4.8, -16.2), RED, nil, { Transparency = 1, CanCollide = false, CanQuery = false })
prompt(radio, "Radio", "Listen to the news", "Radio", 0.8, 6)
ceilingLamp(-18, -11, WARM, 28, 2)

section("Kitchen")
P("Tiles", V(21, 0.08, 21), V(17, 1.04, -11), rgb(150, 142, 124), M.CeramicTiles)
P("Counter", V(3, 3, 12), V(26, 2.5, -8), rgb(96, 104, 92), M.Wood)
P("CounterTop", V(3.3, 0.3, 12.2), V(25.9, 4.1, -8), rgb(206, 196, 178), M.Marble)
for i = 0, 3 do
	P("CupboardDoor", V(0.12, 2.4, 2.6), V(24.45, 2.5, -12.5 + i * 3), rgb(112, 120, 106), M.Wood)
	P("CupboardKnob", V(0.25, 0.25, 0.25), V(24.3, 3.2, -11.6 + i * 3), BRASS, M.Metal, { Shape = ball })
end
P("Sink", V(1.8, 0.2, 2.6), V(26, 4.2, -11), rgb(120, 124, 126), M.Metal)
P("Tap", V(0.2, 1.2, 0.2), V(27, 4.9, -11), rgb(160, 164, 166), M.Metal)
place(kitchen.Furniture_Kitchen_Oven, V(25.8, 1, -17.4), -90)
place(kitchen.Furniture_Kitchen_Fridge_Normal, V(9.8, 1, -2.4), 90, 0.9)
P("Table", V(6, 0.35, 4.4), V(17, 3.6, -10), WOOD, M.Wood)
for _, x in { 14.6, 19.4 } do for _, z in { -11.6, -8.4 } do P("Leg", V(0.4, 2.5, 0.4), V(x, 2.2, z), DARK, M.Wood) end end
for _, s in { -1, 1 } do
	chair(17, -10 + s * 3.4, s > 0 and 180 or 0)
end
P("Plate", V(0.1, 1.4, 1.4), CF(16, 3.85, -10) * up, rgb(214, 208, 196), M.SmoothPlastic, { Shape = cyl })
loose(P("Mug", V(0.7, 0.5, 0.5), CF(18.4, 4.13, -9.6) * up, RED, M.SmoothPlastic, { Shape = cyl }))
-- Guest list board, near the hall doorway
P("Board", V(4.6, 3.6, 0.25), V(9.6, 6.6, -21.2), rgb(150, 112, 76), M.Fabric)
P("BoardFrame", V(5, 4, 0.15), V(9.6, 6.6, -21.28), DARK, M.Wood)
P("Paper", V(2.4, 2.9, 0.1), V(9.6, 6.6, -21.05), rgb(240, 226, 202))
for i = 0, 6 do P("Line", V(1.8 - (i % 3) * 0.25, 0.08, 0.05), V(9.6, 7.7 - i * 0.35, -21), rgb(80, 40, 44)) end
P("Pin", V(0.3, 0.3, 0.3), V(9.6, 7.95, -20.95), rgb(180, 40, 44), nil, { Shape = ball })
local listStation = P("ListStation", V(4, 4, 1), V(9.6, 5.5, -20.5), RED, nil, { Transparency = 1, CanCollide = false, CanQuery = false })
prompt(listStation, "GuestList", "Read guest list", "Tonight's visitors", 1.5)
-- Wall phone, beside the guest list
P("PhoneBack", V(0.3, 2.6, 1.9), V(6.75, 5.8, -17.6), DARK, M.Wood)
P("PhoneBody", V(0.6, 1.7, 1.4), V(7.1, 5.7, -17.6), rgb(30, 28, 30), M.SmoothPlastic)
P("Dial", V(0.15, 1, 1), V(7.45, 5.5, -17.6), CREAM, M.SmoothPlastic, { Shape = cyl })
P("DialHub", V(0.2, 0.4, 0.4), V(7.48, 5.5, -17.6), BRASS, M.Metal, { Shape = cyl })
P("Handset", V(0.4, 0.35, 1.5), V(7.3, 6.75, -17.6), rgb(30, 28, 30), M.SmoothPlastic)
for _, z in { -18.2, -17 } do P("HandsetEnd", V(0.5, 0.6, 0.5), V(7.3, 6.65, z), rgb(30, 28, 30), M.SmoothPlastic) end
P("PhoneCord", V(1.8, 0.1, 0.1), CF(7.1, 4.2, -18.2) * up, rgb(30, 28, 30), M.SmoothPlastic, { Shape = cyl })
local phone = P("PhoneStation", V(1, 3, 2), V(8, 5, -17.4), RED, nil, { Transparency = 1, CanCollide = false, CanQuery = false })
prompt(phone, "Phone", "Use the phone", "Check a visitor's story", 0, 7)
ceilingLamp(17, -10, rgb(255, 224, 180), 28, 1.3)

section("Bedroom")
place(Store.Bed, V(-23, 1, 16.4), 180, 2.9)
P("Nightstand", V(2, 2.4, 2), V(-18, 2.2, 20), WOOD, M.Wood)
P("LampStem", V(1.2, 0.3, 0.3), CF(-17.6, 4, 20.4) * up, BRASS, M.Metal, { Shape = cyl })
light(P("LampShade", V(1.2, 1.4, 1.4), CF(-17.6, 5, 20.4) * up, rgb(255, 214, 160), M.Neon, { Shape = cyl }), "PointLight", WARM, 18, 0.9, true)
P("DiaryBook", V(0.8, 0.18, 1.1), CF(-18.2, 3.5, 19.6) * CFrame.Angles(0, 0.4, 0), rgb(92, 30, 36), M.Leather)
P("DiaryPages", V(0.74, 0.12, 1.04), CF(-18.2, 3.5, 19.58) * CFrame.Angles(0, 0.4, 0), CREAM)
local diary = P("DiaryStation", V(2, 2, 2), V(-18, 4, 19), RED, nil, { Transparency = 1, CanCollide = false, CanQuery = false })
prompt(diary, "Diary", "Read the diary", "Edith's diary", 0.5, 8)
place(Store.Piano.Model:FindFirstChild("Old Piano"), V(-8.2, 1, 18), 0)
P("Rug", V(8, 0.1, 7), V(-14, 1.05, 11), rgb(80, 58, 78), M.Fabric)
ceilingLamp(-16, 9, WARM, 26, 1.5)
loose(P("Ball", V(1.4, 1.4, 1.4), V(-12, 1.82, 9), rgb(128, 44, 46), M.Rubber, { Shape = ball }), 0.3).CustomPhysicalProperties = PhysicalProperties.new(0.3, 0.4, 0.6) -- it doesn't always stay where you left it

section("Utility")
place(Store.Washer, V(9.4, 1, 19.6), 180)
place(Store.Basket, V(13, 1, 19.7), 0, 1.1)
for s = 0, 2 do P("Shelf", V(1.6, 0.25, 7), V(26.6, 4 + s * 2.4, 8), WOOD, M.Wood) end
for s = 0, 2 do for i = 0, 3 do
	local h = rng:NextNumber(0.9, 1.6)
	local tin = P("Tin", V(h, 0.9, 0.9), CF(26.6, 4.13 + s * 2.4 + h / 2, 5.4 + i * 1.6) * up, rgb(126, 122, 114), M.CorrodedMetal, { Shape = cyl })
	loose(tin, 1.2)
	local label = P("Label", V(h * 0.62, 0.94, 0.94), tin.CFrame, BOOKS[rng:NextInteger(1, 5)], M.Cardboard, { Shape = cyl, CanCollide = false, Massless = true })
	local join = Instance.new("WeldConstraint")
	join.Part0, join.Part1, join.Parent = tin, label, tin
	label.Anchored = false
end end
P("FuseBox", V(0.7, 3.4, 2.6), V(27.1, 6, 15), rgb(108, 114, 112), M.Metal)
P("FuseLid", V(0.12, 3, 2.2), V(26.7, 6, 15), rgb(82, 90, 88), M.Metal)
for i = 0, 3 do P("Switch", V(0.2, 0.5, 0.3), V(26.6, 6.6 - (i // 2) * 1.2, 14.5 + (i % 2) * 1), rgb(24, 22, 24)) end
P("Conduit", V(5, 0.35, 0.35), CF(27.2, 10.2, 15) * up, rgb(120, 124, 122), M.Metal, { Shape = cyl })
local fuse = P("FuseStation", V(1, 3, 3), V(26, 5, 15), RED, nil, { Transparency = 1, CanCollide = false, CanQuery = false })
prompt(fuse, "Fuse", "Reset the power", "Fuse box", 4).Enabled = false
ceilingLamp(16, 11, rgb(230, 224, 200), 26, 1.7)

-- Chores. A prop shows only while its job is between two stages: 0 is untouched, 9 means the job isn't on tonight's list.
section("Chores")
local function prop(id, from, to, size, cf, color, mat, props)
	local p = P("Prop", size, cf, color, mat, props)
	p.CanCollide = false
	p:SetAttribute("Chore", id) p:SetAttribute("From", from) p:SetAttribute("To", to)
end
local function job(name, pos, action)
	prompt(P(name, V(1, 1, 1), pos, RED, nil, { Transparency = 1, CanCollide = false, CanQuery = false }), "Chore", action, "", 3, 8).Enabled = false
end
job("dishes1", V(16, 4.4, -10.4), "Clear the table")
job("dishes2", V(25, 4.8, -11), "Wash the dishes")
for i = 0, 2 do
	prop("dishes", 0, 0, V(0.12, 1.3 - i * 0.1, 1.3 - i * 0.1), CF(15.2 + i * 0.08, 3.86 + i * 0.13, -11) * up, rgb(196, 180, 160), nil, { Shape = cyl })
	prop("dishes", 2, 9, V(0.12, 1.3, 1.3), CF(26, 4.32 + i * 0.13, -13.2) * up, rgb(226, 222, 212), nil, { Shape = cyl })
end
job("laundry1", V(13, 3.2, 18.4), "Pick up the laundry")
prop("laundry", 0, 0, V(1.4, 1.4, 1.4), V(13, 2.7, 19.7), rgb(120, 60, 66), M.Fabric, { Shape = ball })
prop("laundry", 0, 0, V(0.9, 0.12, 1.2), CF(12.6, 3.1, 19.1) * CFrame.Angles(0.9, 0.3, 0), rgb(196, 188, 172), M.Fabric)
job("laundry2", V(-25.4, 3.4, 4), "Put it away")
P("Chest", V(2.4, 1.8, 4.2), V(-26.2, 1.9, 4), WOOD, M.Wood)
P("ChestLid", V(2.6, 0.3, 4.4), V(-26.2, 2.95, 4), DARK, M.Wood)
for i, c in { rgb(120, 60, 66), rgb(206, 196, 178), rgb(92, 104, 112) } do prop("laundry", 2, 9, V(1.4, 0.22, 1.8), V(-26.2, 3 + i * 0.22, 4), c, M.Fabric) end
job("clock1", V(0, 5, 18.9), "Wind the clock")
job("plant1", V(25, 4.8, -9.4), "Fill the watering can")
job("plant2", V(4.4, 3.4, 17.6), "Water the plant")
do -- the fig tree: one pot, with a dry and a watered set of leaves
	local fig = place(Store.Fig, V(4.2, 1, 17.8), 0, 1.15)
	local leaves = fig:FindFirstChild("Meshes/fig_Plane.002", true)
	for dry = 0, 1 do
		local l = leaves:Clone()
		l.Name, l.CanCollide = "Prop", false
		l:SetAttribute("Chore", "plant") l:SetAttribute("From", dry == 1 and 0 or 2) l:SetAttribute("To", dry == 1 and 1 or 9)
		if dry == 1 then l.Size, l.CFrame, l.Color = l.Size * V(0.8, 0.86, 0.8), l.CFrame - V(0, l.Size.Y * 0.07, 0), rgb(196, 140, 84) else l.Color = rgb(176, 196, 170) end
		l.Parent = group
	end
	leaves:Destroy()
end
job("dust1", V(-24.8, 4.6, -5.2), "Dust the shelves")
job("cat1", V(25.4, 5, 6), "Take the cat food")
job("cat2", V(13, 1.8, -2.2), "Fill the bowl")
P("CatBowl", V(0.35, 1.1, 1.1), CF(13, 1.25, -2.2) * up, rgb(92, 116, 128), nil, { Shape = cyl, CanCollide = false })
prop("cat", 2, 9, V(0.1, 0.85, 0.85), CF(13, 1.42, -2.2) * up, rgb(112, 70, 44), M.Slate, { Shape = cyl })
job("table1", V(25, 4.8, -4.6), "Take a plate")
job("table2", V(17.4, 4.4, -8), "Set a place for Edith")
prop("table", 2, 9, V(0.1, 1.4, 1.4), CF(17, 3.85, -8.7) * up, rgb(226, 222, 212), nil, { Shape = cyl })
prop("table", 2, 9, V(0.06, 0.05, 1), V(16, 3.82, -8.7), rgb(176, 178, 180), M.Metal)

-- More jobs, added later. Everything between these two marks can be built on its own.
-- MORE JOBS START
job("bin1", V(22.4, 3.4, -19), "Tie up the rubbish")
P("Bin", V(2.4, 1.7, 1.7), CF(22.4, 2.2, -20) * up, rgb(92, 98, 100), M.Metal, { Shape = cyl })
P("BinRim", V(0.12, 1.86, 1.86), CF(22.4, 3.42, -20) * up, rgb(120, 126, 128), M.Metal, { Shape = cyl, CanCollide = false })
P("BinInside", V(0.02, 1.5, 1.5), CF(22.4, 3.49, -20) * up, rgb(18, 18, 20), nil, { Shape = cyl, CanCollide = false })
prop("bin", 0, 0, V(1.5, 1.5, 1.5), V(22.4, 3.5, -20), rgb(38, 40, 42), nil, { Shape = ball })
prop("bin", 0, 0, V(0.7, 0.05, 0.9), CF(22.2, 4.24, -19.9) * CFrame.Angles(0.2, 0.5, 0.1), rgb(196, 188, 170))
prop("bin", 0, 0, V(0.7, 0.34, 0.34), CF(22.9, 4.15, -20.1) * CFrame.Angles(0, 0.7, 0.4), rgb(146, 62, 50), M.Metal, { Shape = cyl })
job("bin2", V(25.2, 3, 2.6), "Leave the bag")
P("Crate", V(2.4, 1.5, 2.4), V(26, 1.8, 2.2), rgb(128, 96, 64), M.WoodPlanks)
P("CrateInside", V(2.1, 0.04, 2.1), V(26, 2.56, 2.2), rgb(40, 28, 20), M.Wood)
prop("bin", 2, 2, V(1.7, 1.7, 1.7), V(26, 3.1, 2.2), rgb(38, 40, 42), nil, { Shape = ball })
prop("bin", 2, 2, V(0.3, 0.6, 0.3), CF(26, 4.05, 2.2) * CFrame.Angles(0.2, 0, 0.2), rgb(38, 40, 42), M.Fabric)

job("bed1", V(-17.6, 4.2, 14.2), "Make the bed")
for _, l in { -- the blanket thrown back in folds, and a pillow on top of it
	{ -21.6, 4.42, 14.4, 5.2, 0.6, 3.4, 0.35, 1 }, { -22.8, 4.5, 14.9, 4.4, 0.7, 1.1, 0.3, 1 }, { -21.4, 4.55, 14.1, 4.6, 0.75, 0.9, 0.45, 1 }, { -20.6, 4.5, 13.4, 3.8, 0.7, 0.9, 0.2, 1 }, { -20, 4.45, 15.5, 2.6, 0.6, 1.3, -0.5, 1 }, { -23.8, 4.45, 13.9, 2.2, 0.55, 1.6, 0.9, 1 },
	{ -19.8, 4.85, 14.7, 2.3, 0.8, 1.5, 0.9, 2 },
} do
	prop("bed", 0, 0, V(l[4], l[5], l[6]), CF(l[1], l[2], l[3]) * CFrame.Angles(0.06, l[7], 0.04), l[8] == 1 and rgb(120, 112, 88) or rgb(40, 92, 78), M.Fabric)
	local all = group:GetChildren()
	Instance.new("SpecialMesh", all[#all]).MeshType = Enum.MeshType.Sphere
end

job("mirror1", V(-14.6, 5, 1.8), "Wipe the mirror")
P("MirrorFrame", V(3, 4.4, 0.2), V(-14.6, 5.9, 0.62), BRASS, M.Wood, { CanCollide = false })
P("MirrorGlass", V(2.5, 3.9, 0.1), V(-14.6, 5.9, 0.72), rgb(116, 128, 134), M.SmoothPlastic, { CanCollide = false, Reflectance = 0.35 })
do -- one handprint, a little too long in the fingers
	local hand = CF(-14.4, 5.9, 0.78) * CFrame.Angles(0, 0, -0.18)
	local smear = rgb(62, 38, 34)
	local flat = CFrame.Angles(0, math.rad(90), 0)
	local function dab(wide, x, y) prop("mirror", 0, 0, V(0.03, wide, wide), hand * CF(x, y, 0) * flat, smear, nil, { Shape = cyl }) end
	dab(0.7, 0, 0) dab(0.5, 0.08, -0.22) dab(0.46, -0.12, 0.12)
	for _, f in { { -0.27, 0.72, 0.17 }, { -0.09, 0.9, 0.05 }, { 0.1, 0.86, -0.06 }, { 0.27, 0.66, -0.2 }, { -0.36, 0.42, 0.85 } } do
		local way = CFrame.Angles(0, 0, f[3])
		local from = CF(f[1], f[3] > 0.5 and 0.02 or 0.24, 0) * way
		prop("mirror", 0, 0, V(0.13, f[2], 0.03), hand * from * CF(0, f[2] / 2, 0), smear)
		for k = 1, 2 do local at = (from * CF(0, f[2] * k / 2, 0)).Position dab(k == 2 and 0.19 or 0.16, at.X, at.Y) end
	end
	for i = -1, 1 do prop("mirror", 0, 0, V(0.045, 0.8 + i * 0.3, 0.02), CF(-14.4 + i * 0.19, 5.2 - i * 0.12, 0.78), smear) end -- where it ran
end

job("picture1", V(-4.2, 5.6, 17.4), "Straighten the picture")
for state = 0, 1 do -- crooked, then straight
	local at = CF(-5.34, 7.2, 17.4) * CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(0, 0, state == 0 and 0.3 or 0)
	local a, b = state, state == 0 and 0 or 9
	local function bit(w, h, x, y, z, color, mat, turn) prop("picture", a, b, V(w, h, 0.06), at * CF(x, y, z) * CFrame.Angles(0, 0, turn or 0), color, mat) end
	bit(3.1, 2.5, 0, 0, 0.02, BRASS, M.Wood)
	bit(2.6, 2, 0, 0, 0.06, rgb(66, 74, 88), M.Fabric) -- the house at dusk
	bit(2.6, 0.62, 0, -0.69, 0.08, rgb(52, 60, 46), M.Fabric)
	bit(1.1, 0.7, 0.1, -0.2, 0.1, rgb(116, 128, 132), M.Fabric)
	bit(1.3, 0.24, 0.1, 0.22, 0.11, rgb(62, 40, 38), M.Fabric)
	bit(0.2, 0.36, 0.1, -0.37, 0.12, rgb(116, 40, 40), M.Fabric)
	bit(0.16, 0.18, 0.44, -0.12, 0.12, rgb(236, 190, 104), M.Fabric)
	bit(0.06, 0.34, -0.8, -0.44, 0.12, rgb(16, 16, 18), M.Fabric) -- and somebody in the garden
end

job("mop1", V(23.8, 4, 2), "Take the mop")
P("Bucket", V(1.2, 1.3, 1.3), CF(22.8, 1.6, 1.6) * up, rgb(96, 108, 116), M.Metal, { Shape = cyl })
P("BucketWater", V(0.02, 1.12, 1.12), CF(22.8, 2.21, 1.6) * up, rgb(54, 60, 58), M.Glass, { Shape = cyl, CanCollide = false })
for _, r in { { 0, 0 }, { 2, 9 } } do -- gone while somebody has it
	local at = CF(24.15, 3.6, 1) * CFrame.Angles(-0.1, 0, -0.05)
	prop("mop", r[1], r[2], V(4.4, 0.16, 0.16), at * CF(0, 0.15, 0) * up, rgb(150, 112, 70), M.Wood, { Shape = cyl })
	prop("mop", r[1], r[2], V(0.18, 0.4, 0.4), at * CF(0, -2, 0) * up, rgb(120, 122, 124), M.Metal, { Shape = cyl })
	for k = 0, 9 do prop("mop", r[1], r[2], V(0.15, 0.72, 0.15), at * CF(0, -1.98, 0) * CFrame.Angles(0, k * 0.63, 0) * CF(0.2, -0.28, 0) * CFrame.Angles(0, 0, 0.42 + k % 3 * 0.1), rgb(190 - k % 3 * 12, 184 - k % 3 * 12, 168 - k % 3 * 12), M.Fabric) end
end
job("mop2", V(0, 1.8, -5), "Mop the floor")
for i = 0, 8 do -- bare wet feet, in from the front door
	local s = i % 2 * 2 - 1
	local at = CF(s * 0.55, 1.12, -18.4 + i * 2.3) * CFrame.Angles(0, s * -0.12, 0)
	prop("mop", 0, 1, V(0.03, 0.62, 0.62), at * CF(0, 0, 0.3) * up, rgb(44, 20, 20), nil, { Shape = cyl })
	prop("mop", 0, 1, V(0.34, 0.03, 0.8), at * CF(0, 0, -0.15), rgb(44, 20, 20), nil)
	prop("mop", 0, 1, V(0.03, 0.5, 0.5), at * CF(0, 0, -0.55) * up, rgb(44, 20, 20), nil, { Shape = cyl })
end

job("post1", V(-3.2, 2, -17), "Pick up the letters")
for i, l in { { -3.3, -17.4, 0.4 }, { -2.7, -16.8, -0.5 }, { -3.7, -16.6, 1.3 }, { -3, -17.9, 2.2 } } do
	local at = CF(l[1], 1.1 + i * 0.012, l[2]) * CFrame.Angles(0, l[3], 0)
	prop("post", 0, 0, V(1.05, 0.03, 0.68), at, rgb(220 - i * 9, 208 - i * 9, 180 - i * 8))
	prop("post", 0, 0, V(0.16, 0.02, 0.18), at * CF(0.38, 0.02, 0.2), rgb(150, 44, 44))
end
job("post2", V(25, 4.8, -2.8), "Leave the letters")
for i = 0, 3 do prop("post", 2, 2, V(0.7, 0.04, 1.05), CF(25.7, 4.28 + i * 0.045, -3) * CFrame.Angles(0, i * 0.22 - 0.3, 0), rgb(220 - i * 9, 208 - i * 9, 180 - i * 8)) end

for i, t in { { 14, -20.5, 0 }, { 19.4, 20.4, math.pi }, { -26.5, 8.2, math.pi / 2 } } do -- each one snaps shut as you look at it
	local at = CF(t[1], 1.14, t[2]) * CFrame.Angles(0, t[3], 0)
	job("trap" .. i, at * CF(0, 0.9, 0.8).Position, "Check the trap")
	P("TrapBoard", V(1.1, 0.12, 2), at, rgb(168, 130, 84), M.Wood, { CanCollide = false })
	P("TrapSpring", V(0.8, 0.16, 0.16), at * CF(0, 0.12, 0), rgb(140, 142, 144), M.Metal, { Shape = cyl, CanCollide = false })
	prop("trap", 0, i - 1, V(0.44, 0.1, 0.4), at * CF(0, 0.1, 0.6), rgb(212, 172, 78)) -- cheese
	for shut = 0, 1 do
		local a, b = shut == 0 and 0 or i, shut == 0 and i - 1 or 9
		local side = shut == 0 and -1 or 1
		for _, x in { -0.4, 0.4 } do prop("trap", a, b, V(0.07, 0.07, 0.8), at * CF(x, 0.14, side * 0.42), rgb(176, 178, 180), M.Metal) end
		prop("trap", a, b, V(0.87, 0.07, 0.07), at * CF(0, 0.14, side * 0.82), rgb(176, 178, 180), M.Metal)
	end
	for h = 0, 4 do prop("trap", i, 3, V(0.014, 0.014, 0.7 + h * 0.1), at * CF(-0.3 + h * 0.14, 0.2, 0.95) * CFrame.Angles(0.06, h * 0.3 - 0.6, 0), rgb(176, 176, 172), M.Fabric) end -- hair
end

job("tea1", V(23.6, 4.8, -16.8), "Make some tea")
P("Kettle", V(1, 1.1, 1.1), CF(25.4, 5.14, -16.8) * up, rgb(120, 46, 44), M.Metal, { Shape = cyl, CanCollide = false })
P("KettleLid", V(0.8, 0.5, 0.8), V(25.4, 5.68, -16.8), rgb(104, 40, 38), M.Metal, { Shape = ball, CanCollide = false })
P("KettleKnob", V(0.2, 0.2, 0.2), V(25.4, 5.98, -16.8), rgb(30, 28, 30), nil, { Shape = ball, CanCollide = false })
P("KettleSpout", V(0.8, 0.24, 0.24), CF(24.72, 5.3, -16.8) * CFrame.Angles(0, 0, -0.6), rgb(120, 46, 44), M.Metal, { Shape = cyl, CanCollide = false })
job("tea2", V(-19.7, 4, -17.2), "Leave the tea")
P("SideTable", V(0.2, 2, 2), CF(-19.8, 3.5, -18.2) * up, WOOD, M.Wood, { Shape = cyl })
P("SideTableLeg", V(2.4, 0.35, 0.35), CF(-19.8, 2.25, -18.2) * up, DARK, M.Wood, { Shape = cyl })
P("SideTableFoot", V(0.15, 1.3, 1.3), CF(-19.8, 1.08, -18.2) * up, DARK, M.Wood, { Shape = cyl })
P("Doily", V(0.03, 1.3, 1.3), CF(-19.8, 3.61, -18.2) * up, rgb(214, 204, 184), M.Fabric, { Shape = cyl, CanCollide = false })
prop("tea", 2, 2, V(0.05, 0.86, 0.86), CF(-19.8, 3.65, -18.2) * up, rgb(222, 214, 196), nil, { Shape = cyl })
prop("tea", 2, 2, V(0.44, 0.52, 0.52), CF(-19.8, 3.88, -18.2) * up, rgb(222, 214, 196), nil, { Shape = cyl })
prop("tea", 2, 2, V(0.02, 0.44, 0.44), CF(-19.8, 4.1, -18.2) * up, rgb(104, 58, 30), nil, { Shape = cyl })
prop("tea", 2, 2, V(0.2, 0.26, 0.08), V(-19.46, 3.9, -18.2), rgb(222, 214, 196))

job("piano1", V(-10.8, 4.2, 17.8), "Play the piano")
-- MORE JOBS END

-- Hiding places. Each has two seats, side by side, and a seat is where that player's camera sits. The cloth and wood around it is in Extras.
section("Hiding")
local function hide(name, partCF, size, viewCF, label, apart)
	local s = P(name, size, partCF, RED, nil, { Transparency = 1, CanCollide = false, CanQuery = false })
	CollectionService:AddTag(s, "HideSpot")
	for i = 1, 2 do
		local a = Instance.new("Attachment")
		a.Name, a.Parent = "Seat" .. i, s
		a.WorldCFrame = viewCF * CF((i * 2 - 3) * (apart or 0.9), 0, 0)
	end
	prompt(s, "Hide", "Hide", label, 0, 8)
end
local function wardrobe(x, z, ry, label)
	local o = CF(x, 1, z) * CFrame.Angles(0, ry, 0)
	P("Back", V(4.6, 8.4, 0.3), o * CF(0, 4.2, 1.4), DARK, M.Wood)
	for _, s in { -1, 1 } do
		P("Side", V(0.3, 8.4, 3), o * CF(s * 2.3, 4.2, 0), WOOD, M.Wood)
		P("DoorTop", V(2.15, 1.5, 0.25), o * CF(s * 1.12, 7.3, -1.5), WOOD, M.Wood)
		P("DoorLow", V(2.15, 3.6, 0.25), o * CF(s * 1.12, 2, -1.5), WOOD, M.Wood)
		for i = 0, 5 do P("Slat", V(2, 0.1, 0.3), o * CF(s * 1.12, 4.1 + i * 0.45, -1.5) * CFrame.Angles(0.5, 0, 0), DARK, M.Wood) end
		P("Handle", V(0.2, 0.9, 0.2), o * CF(s * 0.3, 3.5, -1.75), BRASS, M.Metal)
	end
	P("Top", V(5, 0.4, 3.4), o * CF(0, 8.5, 0), DARK, M.Wood)
	P("Blocker", V(4.4, 8, 0.2), o * CF(0, 4, -1.4), RED, nil, { Transparency = 1, CanQuery = false })
	hide("Wardrobe", o * CF(0, 3, 0), V(2, 4, 1), o * CF(0, 5.4, 0.5), label, 1)
end
wardrobe(-9, 3, math.pi, "Wardrobe")
wardrobe(23.4, 19.4, 0, "Cupboard")
hide("UnderBed", CF(-23, 2, 14), V(4, 1, 5), CF(-23, 1.6, 12.6), "Under the bed")
hide("UnderTable", CF(17, 2, -10), V(4, 2, 3), CF(15.6, 2.5, -10) * CFrame.Angles(0, math.pi / 2, 0), "Under the table")
hide("UnderConsole", CF(-4.6, 2, 1), V(1.4, 2, 5), CF(-5, 2.7, 1) * CFrame.Angles(0, -math.pi / 2, 0), "Under the hall table")
hide("BehindSofa", CF(-12.6, 3, -1.4), V(5, 3, 1), CF(-12.6, 5.05, -1.2), "Behind the sofa", 1.1)
for i, b in { { 9.2, 2.2, 2.4 }, { 11.8, 2.4, 2.6 }, { 10.4, 4.4, 2.2 } } do -- boxes nobody has unpacked, with room behind them
	P("Box", V(b[3], b[3], 2), CF(b[1], b[2], 4.2) * CFrame.Angles(0, (i - 2) * 0.08, 0), rgb(140, 106, 70), M.Cardboard)
	P("BoxTape", V(0.35, b[3] + 0.04, 2.04), CF(b[1], b[2], 4.2) * CFrame.Angles(0, (i - 2) * 0.08, 0), rgb(176, 150, 106), M.SmoothPlastic, { CanCollide = false })
end
hide("BehindBoxes", CF(10.4, 3, 2), V(4, 4, 1), CF(10.4, 5.72, 2) * CFrame.Angles(0, math.pi, 0), "Behind the boxes", 0.6)
-- Curtain in the living room window corner
drape("Drape", CF(-21.9, 5.8, -20.1), 1.8, 9.5) -- the living room has one long pair, and the right one is pulled wide enough to stand behind
drape("HideDrape", CF(-11.4, 5.8, -20), 4.2, 9.5).Size += V(0, 0, 0.4)
drape("Drape", CF(-9.5, 5.8, -20.7) * CFrame.Angles(0, math.rad(90), 0), 1.4, 9.5)
for _, w in { { 18, -20.75, 0, 8 }, { -17, 20.75, 0, 8 }, { 17, 20.75, 0, 6 }, { -26.75, -11, 90, 7 }, { -26.75, 12, 90, 7 }, { 26.75, -11, 90, 7 } } do -- drapes either side of every window
	local o = CF(w[1], 0, w[2]) * CFrame.Angles(0, math.rad(w[3]), 0)
	for _, s in { -1, 1 } do local at = o * CF(s * (w[4] / 2 + 0.1), 7.2, 0) if not (at.X < -26 and at.Z > 14) then drape("Drape", at, 1.7, 6.6) end end
	P("DrapeRail", V(0.2, 0.2, w[4] + 2.4), o * CF(0, 10.6, 0) * CFrame.Angles(0, math.rad(90), 0), BRASS, M.Metal, { CanCollide = false })
end
P("CurtainBlock", V(7.2, 10, 1.15), CF(-10.1, 6, -20.18), RED, nil, { Transparency = 1, CanQuery = false }) -- nobody can walk in behind it and get stuck; hiding is done with the button
P("CurtainRail", V(14.2, 0.25, 0.25), CF(-16.1, 10.6, -20), BRASS, M.Metal)
hide("Curtains", CF(-11, 3, -20.7), V(3, 4, 1), CF(-11, 5.3, -19.3) * CFrame.Angles(0, math.pi, 0), "Behind the curtain")

-- One lockable window per room. "Outside" is where something tries to climb in, facing the room.
section("Windows")
for name, d in {
	["Living room"] = { V(-17, 5.6, -20.6), CF(-17, 0, -24) * CFrame.Angles(0, math.pi, 0) },
	Kitchen = { V(18, 5.6, -20.6), CF(18, 0, -24) * CFrame.Angles(0, math.pi, 0) },
	Bedroom = { V(-26.6, 5.6, 10.5), CF(-30, 0, 12) * CFrame.Angles(0, -math.pi / 2, 0) },
	["Utility room"] = { V(15.6, 5.6, 20.6), CF(16, 0, 24) },
} do
	local s = P(name, V(2, 3, 2), d[1], RED, nil, { Transparency = 1, CanCollide = false, CanQuery = false })
	local a = Instance.new("Attachment")
	a.Name, a.Parent = "Outside", s
	a.WorldCFrame = d[2]
	prompt(s, "Lock", "Lock the window", name, 2, 9).Enabled = false
	local ap, em, wire = Instance.new("AudioPlayer"), Instance.new("AudioEmitter"), Instance.new("Wire")
	ap.Name, ap.Asset, ap.Volume, ap.PlaybackSpeed = "Bang", "rbxassetid://9120918417", 2.5, 0.7
	ap.Parent, em.Parent = s, s
	wire.SourceInstance, wire.TargetInstance, wire.Parent = ap, em, s
end

-- A light switch by every doorway
section("Switches")
for name, d in { Hall = { V(5.4, 5, -2.4), -1 }, ["Living room"] = { V(-6.6, 5.2, -6.6), -1 }, Kitchen = { V(6.6, 5.2, -6.6), 1 }, Bedroom = { V(-6.6, 5.2, 7), -1 }, ["Utility room"] = { V(6.6, 5.2, 7), 1 } } do
	P("Plate", V(0.14, 1, 0.7), d[1], CREAM, M.SmoothPlastic, { CanCollide = false })
	P("Toggle", V(0.2, 0.36, 0.16), d[1] + V(d[2] * 0.1, 0.06, 0), rgb(60, 52, 46), M.SmoothPlastic, { CanCollide = false })
	prompt(P(name, V(0.4, 1, 1), d[1] + V(d[2] * 0.3, 0, 0), RED, nil, { Transparency = 1, CanCollide = false, CanQuery = false }), "Switch", "Switch off", name .. " lights", 0, 7)
end

section("Security")
for name, d in {
	Porch = { V(10.5, 10.4, -24), V(-1, 4, -30) },
	Garden = { V(-13, 11, -34.2), V(-32, 1, -58) },
	Side = { V(29.5, 11, -20), V(36, 1, 8) },
	Street = { V(10, 9, -72), V(-9, 2, -88) },
} do
	local cam = P("Cam" .. name, V(0.7, 0.7, 1.4), CFrame.lookAt(d[1], d[2]), rgb(50, 50, 54), M.Metal, { CanCollide = false })
	P("CamLed", V(0.15, 0.15, 0.15), cam.CFrame * CF(0, 0.3, -0.75), rgb(220, 50, 50), M.Neon, { CanCollide = false })
end
P("CamPole", V(9.4, 0.4, 0.4), CF(10.3, 4.7, -71.1) * up, rgb(62, 58, 56), M.Metal, { Shape = cyl }) -- the street camera's own pole

section("Garden")
P("Ground", V(420, 2, 420), V(0, -1, 0), rgb(48, 60, 46), M.Grass)
for i = 0, 9 do P("PathStone", V(rng:NextNumber(3.6, 5), 0.2, 2.6), CF(rng:NextNumber(-0.6, 0.6), 0.06, -38 - i * 3.6) * CFrame.Angles(0, rng:NextNumber(-0.2, 0.2), 0), rgb(96, 98, 100), M.Slate) end
P("Road", V(420, 0.2, 18), V(0, 0.02, -88), rgb(40, 40, 44), M.Asphalt)
for x = -60, 60, 3 do if math.abs(x) > 4 then
	P("Picket", V(0.9, 3.4, 0.3), V(x, 1.7, -74), rgb(180, 176, 166), M.Wood)
end end
for _, s in { -1, 1 } do for _, y in { 1.1, 2.6 } do P("FenceRail", V(55, 0.3, 0.2), V(s * 33, y, -73.8), rgb(168, 164, 154), M.Wood) end end
P("MailPost", V(0.5, 3.6, 0.5), V(7, 1.8, -76), DARK, M.Wood)
P("Mailbox", V(1.4, 1.3, 2.4), V(7, 4, -76), rgb(112, 42, 50), M.Metal)
-- The neighbourhood
local function lamp_(x, z)
	place(Store.StreetLamp, V(x, 0, z), 0)
	light(P("StreetGlow", V(0.8, 1, 0.8), V(x, 13.2, z), rgb(255, 214, 150), M.Neon, { CanCollide = false }), "PointLight", rgb(255, 196, 120), 34, 1.6)
end
for _, x in { -46, -14, 24, 62 } do lamp_(x, -77) end
for _, x in { -52, 40 } do
	for _, d in place(Store.HouseB, V(x, 0, -128), 0):GetDescendants() do -- match their lawns to ours
		if d:IsA("BasePart") and d.Size.Y < 1.5 and d.Size.X * d.Size.Z > 60 and d.Color.G > d.Color.R then d.Color, d.Material = rgb(48, 60, 46), M.Grass end
	end
end
for _, d in { { -58, 8, -104 }, { 34, 18, -104 } } do light(P("WindowGlow", V(0.4, 0.4, 0.4), V(d[1], d[2], d[3]), rgb(255, 206, 130), M.Neon, { Transparency = 1, CanCollide = false }), "PointLight", rgb(255, 190, 110), 26, 1.8) end
place(Store.Church, V(-88, 0, -56), 0, 1.25)
light(P("ChurchLamp", V(0.6, 0.6, 0.6), V(-72, 9, -48), rgb(180, 210, 255), M.Neon, { Transparency = 1, CanCollide = false }), "PointLight", rgb(150, 180, 230), 46, 1.4)
place(Store.Graveyard, V(-62, 0, -40), 90)
place(Store.Shed, V(46, 0, 14), 90)
place(Store.PhoneBooth, V(14, 0, -78), 180, 1.15)
light(P("BoothLamp", V(0.5, 0.3, 0.5), V(14, 7.6, -78), rgb(190, 220, 255), M.Neon, { CanCollide = false }), "PointLight", rgb(170, 205, 255), 14, 1.2)
-- Trees: each spruce was saved lying down
local spruces = inner(Store.Spruces):GetChildren()
local function pine(x, z, i, k) place(spruces[(i - 1) % #spruces + 1], V(x, -0.4, z), x * 31 % 360, k or 1, CFrame.Angles(math.rad(-90), 0, 0)) end
for i, d in { { -30, -50 }, { 34, -50 }, { -44, -18 }, { 48, -10 }, { -22, -67 }, { 24, -64 }, { -40, 24 }, { 42, 34 }, { 0, 46 }, { 58, -62 }, { -20, 44 }, { 22, 48 }, { -58, 6 }, { 62, 18 }, { -98, -30 }, { -76, -78 } } do pine(d[1], d[2], i, 0.9 + (i % 3) * 0.15) end
for i = 1, 22 do
	local a = i / 22 * math.pi * 2
	local r = rng:NextNumber(120, 160)
	pine(math.cos(a) * r, math.sin(a) * r, i, rng:NextNumber(1.2, 1.7))
end

-- The hall across the lane, where players wait. It stands far from the house, facing its own bit of dark garden.
section("Lobby")
local Z = 8000 -- so far off that neither place can be seen from the other
P("LobbyFloor", V(35, 1, 29), V(0, 0.5, Z), WOOD, M.WoodPlanks)
P("LobbyCeiling", V(35, 1, 29), V(0, 13.5, Z), rgb(150, 138, 124), M.Plaster)
wall("x", Z - 14, -17, 17, { { -10.5, 7, 5, 10 }, { 0, 5, 1, 10 }, { 10.5, 7, 5, 10 } }, SIDING, GREEN)
wall("x", Z + 14, -17, 17, {}, GREEN, SIDING)
wall("z", -17, Z - 14, Z + 14, {}, SIDING, GREEN)
wall("z", 17, Z - 14, Z + 14, {}, GREEN, SIDING)
P("Runner", V(5, 0.1, 25), V(0, 1.05, Z), rgb(98, 26, 36), M.Fabric)
for _, x in { -2.2, 2.2 } do P("RunnerEdge", V(0.25, 0.12, 25), V(x, 1.06, Z), BRASS, M.Fabric) end
-- Paper signs. "side" is the wall face the paper looks out of.
local function board(name, size, pos, side, color)
	local f = P(name .. "Back", size + V(size.X < 1 and 0.02 or 0.4, 0.4, size.Z < 1 and 0.02 or 0.4), pos, DARK, M.Wood, { CanCollide = false })
	local look = Vector3.fromNormalId(side)
	f.CFrame -= look * 0.08
	local p = P(name, size, pos, color or CREAM, M.SmoothPlastic, { CanCollide = false })
	local g = Instance.new("SurfaceGui")
	g.Name, g.Face, g.SizingMode, g.PixelsPerStud, g.Parent = "Gui", side, Enum.SurfaceGuiSizingMode.PixelsPerStud, 60, p
	return p, g
end
local function line(g, name, str, y, h, size, font, color, align)
	local t = Instance.new("TextLabel")
	t.Name, t.Text, t.TextSize, t.Font, t.TextColor3, t.BackgroundTransparency = name, str, size, font, color, 1
	t.Position, t.Size, t.TextWrapped, t.TextYAlignment = UDim2.new(0, 14, y, 0), UDim2.new(1, -28, h, 0), true, Enum.TextYAlignment.Top
	t.TextXAlignment, t.Parent = align or Enum.TextXAlignment.Center, g
	return t
end
local INKY, TYPED, HAND = rgb(42, 28, 23), Enum.Font.SpecialElite, Enum.Font.PatrickHand
-- Four jobs on the right as you face the door, each with its tool on a shelf
for i, id in { "Doorkeeper", "Watcher", "Caller", "Fixer" } do
	local z = Z - 9 + (i - 1) * 6
	local spot = P(id, V(1, 4, 4), V(15, 5, z), RED, nil, { Transparency = 1, CanCollide = false, CanQuery = false })
	prompt(spot, "Role", "Be the " .. id, "", 0, 7)
	local s, g = board("Sign", V(0.1, 2.9, 4.2), V(16.3, 7.8, z), Enum.NormalId.Left)
	s.Parent = spot
	line(g, "Title", id, 0.08, 0.3, 34, TYPED, INKY)
	line(g, "Perk", "", 0.38, 0.36, 27, HAND, INKY)
	line(g, "Owner", "", 0.78, 0.2, 27, HAND, rgb(106, 83, 70))
	P("JobShelf", V(1.6, 0.25, 4.2), V(15.6, 4.9, z), WOOD, M.Wood)
	if i == 1 then
		P("Key", V(0.15, 0.9, 0.9), CF(15.5, 5.5, z - 0.8), BRASS, M.Metal, { Shape = cyl })
		P("KeyStem", V(0.14, 0.14, 1.6), V(15.5, 5.5, z + 0.4), BRASS, M.Metal)
		for k = 0, 1 do P("KeyTooth", V(0.14, 0.4, 0.16), V(15.5, 5.3, z + 0.8 + k * 0.3), BRASS, M.Metal) end
	elseif i == 2 then
		P("Monitor", V(1.2, 1.5, 1.9), V(15.7, 5.8, z), rgb(56, 52, 50))
		P("Screen", V(0.1, 1.1, 1.5), V(15.08, 5.85, z), rgb(60, 110, 86), M.Neon)
	elseif i == 3 then
		P("PhoneBase", V(1.1, 0.5, 1.3), V(15.6, 5.25, z), rgb(30, 28, 30))
		P("PhoneBar", V(0.35, 0.3, 1.8), V(15.6, 5.75, z), rgb(30, 28, 30))
		P("Dial", V(0.8, 0.12, 0.8), V(15.5, 5.52, z), CREAM)
	else
		P("Tools", V(0.9, 0.8, 1.9), V(15.6, 5.4, z), rgb(176, 48, 44), M.Metal)
		P("ToolGrip", V(0.14, 0.14, 1), V(15.6, 6, z), rgb(40, 40, 44), M.Metal)
	end
	local lamp2 = P("PictureLight", V(0.3, 0.2, 2), V(16, 9.7, z), rgb(255, 214, 160), M.Neon, { CanCollide = false })
	light(lamp2, "PointLight", rgb(255, 200, 130), 9, 0.8)
end
-- Endings on the left wall
for i, id in { "full", "home", "taken", "porch", "booth", "dark" } do
	local col, row = (i - 1) % 3, (i - 1) // 3
	local _, g = board(id, V(0.1, 2.5, 4.6), V(-16.3, 9 - row * 3.3, Z + 6 - col * 5.6), Enum.NormalId.Right, rgb(164, 149, 122))
	line(g, "Title", "?", 0.14, 0.5, 28, TYPED, INKY)
	line(g, "Hint", "", 0.62, 0.34, 25, HAND, INKY)
end
do
	local _, g = board("EndingsTitle", V(0.1, 0.9, 7), V(-16.3, 11.4, Z + 0.4), Enum.NormalId.Right)
	line(g, "Title", "How it can end", 0.16, 0.8, 38, TYPED, INKY)
	local _, n = board("Rules", V(8.6, 5.6, 0.1), V(0, 7.6, Z + 13.3), Enum.NormalId.Front)
	line(n, "Title", "Minding number 14", 0.05, 0.14, 44, TYPED, INKY)
	line(n, "Body", "1.  When someone knocks, look through the peephole.\n2.  Check them against the guest list, the radio and the cameras. Ask them questions. Ring them at home.\n3.  Every liar gets one thing wrong.\n4.  Let people in. They help. Turn the others away.\n5.  If one gets in, hide.\n6.  Do the housework between knocks. She'd notice.\n7.  Keep one candle lit until 6 AM.", 0.21, 0.78, 28, HAND, INKY, Enum.TextXAlignment.Left)
	light(P("RulesLight", V(3, 0.2, 0.3), V(0, 10.8, Z + 12.9), rgb(255, 214, 160), M.Neon, { CanCollide = false }), "PointLight", rgb(255, 200, 130), 10, 0.8)
end
-- Either side of the door: who is in the hall, and how to bring friends
do
	local _, g = board("WhosHere", V(4, 5.2, 0.1), V(4.9, 7.7, Z - 13.3), Enum.NormalId.Back)
	line(g, "Title", "Who's here", 0.04, 0.14, 38, TYPED, INKY)
	for i = 1, 4 do
		local row = Instance.new("Frame")
		row.Name, row.BackgroundTransparency, row.Position, row.Size, row.Parent = "Seat" .. i, 1, UDim2.fromScale(0, 0.18 + (i - 1) * 0.2), UDim2.fromScale(1, 0.19), g
		local face = Instance.new("ImageLabel")
		face.Name, face.Position, face.Size, face.BorderSizePixel, face.BackgroundColor3, face.Image, face.Parent = "Face", UDim2.fromOffset(14, 2), UDim2.fromOffset(52, 52), 0, rgb(200, 186, 160), "", row
		for name, d in { Name_ = { 0, 27, 26, INKY }, Doing = { 27, 24, 20, rgb(106, 83, 70) } } do
			local t = Instance.new("TextLabel")
			t.Name, t.Text, t.TextSize, t.Font, t.TextColor3, t.BackgroundTransparency = name, "", d[3], HAND, d[4], 1
			t.Position, t.Size, t.TextXAlignment, t.TextTruncate, t.Parent = UDim2.fromOffset(76, d[1]), UDim2.new(1, -88, 0, d[2]), Enum.TextXAlignment.Left, Enum.TextTruncate.AtEnd, row
		end
	end
	local _, f = board("Together", V(4, 5.2, 0.1), V(-4.9, 7.7, Z - 13.3), Enum.NormalId.Back)
	line(f, "Title", "Play together", 0.05, 0.14, 27, TYPED, INKY)
	line(f, "Body", "Get in a van to join its group. Each van holds four. Everyone votes on the door.", 0.2, 0.36, 25, HAND, INKY)
	line(f, "BestTitle", "Best in the hall", 0.59, 0.1, 22, TYPED, INKY)
	line(f, "Best", "", 0.71, 0.27, 24, HAND, rgb(106, 83, 70))
	prompt(P("InviteStation", V(3, 3, 1), V(-4.9, 5, Z - 12.6), RED, nil, { Transparency = 1, CanCollide = false, CanQuery = false }), "Invite", "Invite friends", "", 0, 7)
	for _, x in { -4.9, 4.9 } do light(P("PictureLight", V(2, 0.2, 0.3), V(x, 10.7, Z - 12.9), rgb(255, 214, 160), M.Neon, { CanCollide = false }), "PointLight", rgb(255, 200, 130), 8, 0.6) end
end
-- Somewhere to sit
P("Rug", V(9, 0.1, 9), V(-9.5, 1.06, Z - 5), rgb(64, 78, 76), M.Fabric)
place(lounge[4], V(-12.6, 1, Z - 8.6), 90)
place(lounge[4], V(-6.6, 1, Z - 8.6), 0)
place(lounge[1], V(-9.6, 1, Z - 4.6), 0)
-- Two games against the back wall, to pass the time and earn something for the night
do
	local z = Z + 13.2
	local _, a = board("QuizSign", V(5.2, 1.9, 0.1), V(-11, 10.7, Z + 13.3), Enum.NormalId.Front)
	line(a, "Title", "Who was that?", 0.1, 0.4, 40, TYPED, INKY)
	line(a, "Hint", "One look. Then a question.", 0.56, 0.4, 30, HAND, INKY)
	P("QuizFrame", V(5.4, 8.6, 0.3), V(-11, 5.3, z), TRIM, M.Wood)
	P("QuizDoor", V(4.4, 8.1, 0.4), V(-11, 5.05, z - 0.1), RED, M.Wood)
	for _, y in { 3, 7.2 } do for _, x in { -1, 1 } do P("Panel", V(1.6, 2.5, 0.5), V(-11 + x, y, z - 0.12), rgb(98, 50, 50), M.Wood, { CanCollide = false }) end end
	P("QuizEye", V(0.3, 0.6, 0.6), CF(-11, 5.4, z - 0.45) * CFrame.Angles(0, math.rad(90), 0), BRASS, M.Metal, { Shape = cyl, CanCollide = false })
	P("QuizLens", V(0.1, 0.34, 0.34), CF(-11, 5.4, z - 0.62) * CFrame.Angles(0, math.rad(90), 0), rgb(255, 214, 150), M.Neon, { Shape = cyl, CanCollide = false })
	prompt(P("QuizStation", V(3, 3, 1), V(-11, 5, z - 0.8), RED, nil, { Transparency = 1, CanCollide = false, CanQuery = false }), "Quiz", "Play Who was that?", "", 0, 8)

	local _, c = board("CupsSign", V(5.2, 1.9, 0.1), V(10, 9.4, Z + 13.3), Enum.NormalId.Front)
	line(c, "Title", "Find the key", 0.1, 0.4, 40, TYPED, INKY)
	line(c, "Hint", "Watch the right cup.", 0.56, 0.4, 30, HAND, INKY)
	P("CupsTable", V(6.4, 0.3, 3), V(10, 4, Z + 11.4), WOOD, M.Wood)
	P("CupsCloth", V(5.4, 0.06, 2.4), V(10, 4.18, Z + 11.4), rgb(64, 78, 76), M.Fabric)
	for _, x in { -2.9, 2.9 } do for _, q in { -1.2, 1.2 } do P("CupsLeg", V(0.35, 2.9, 0.35), V(10 + x, 2.45, Z + 11.4 + q), DARK, M.Wood) end end
	for i = 1, 3 do
		local at = V(10 + (2 - i) * 1.7, 4.21, Z + 11.4) -- 1 is on the left as you face the wall
		local m = Instance.new("Model")
		m.Name = "Cup" .. i
		local parts = {
			P("Bowl", V(0.85, 0.95, 0.95), CF(at + V(0, 0.46, 0)) * up, rgb(232, 224, 210), M.SmoothPlastic, { Shape = cyl, CanCollide = false }),
			P("Lip", V(0.12, 1.12, 1.12), CF(at + V(0, 0.06, 0)) * up, rgb(150, 62, 58), M.SmoothPlastic, { Shape = cyl, CanCollide = false }),
			P("Foot", V(0.14, 0.6, 0.6), CF(at + V(0, 0.95, 0)) * up, rgb(150, 62, 58), M.SmoothPlastic, { Shape = cyl, CanCollide = false }),
		}
		for _, p in parts do p.Parent = m end
		m.WorldPivot = CF(at)
		m.Parent = group
	end
	local key = P("CupKey", V(0.7, 0.08, 0.12), V(10, 4.26, Z + 11.4), BRASS, M.Metal, { CanCollide = false, Transparency = 1 })
	local ring = P("CupKeyRing", V(0.08, 0.34, 0.34), CF(10.4, 4.26, Z + 11.4) * up, BRASS, M.Metal, { Shape = cyl, CanCollide = false, Transparency = 1 })
	local hold = Instance.new("Model")
	hold.Name = "TableKey"
	key.Parent, ring.Parent = hold, hold
	hold.WorldPivot = CF(10, 4.21, Z + 11.4)
	hold.Parent = group
	prompt(P("CupsStation", V(3, 2, 1), V(10, 5, Z + 10.4), RED, nil, { Transparency = 1, CanCollide = false, CanQuery = false }), "Cups", "Play Find the key", "", 0, 8)
	light(P("GamesLight", V(2, 0.2, 0.3), V(10, 10.9, Z + 12.9), rgb(255, 214, 160), M.Neon, { CanCollide = false }), "PointLight", rgb(255, 200, 130), 12, 0.9)
	light(P("GamesLight", V(2, 0.2, 0.3), V(-11, 12.2, Z + 12.7), rgb(255, 214, 160), M.Neon, { CanCollide = false }), "PointLight", rgb(255, 200, 130), 12, 0.9)
end
local function hallLamp(x, z) -- never goes out with the house's power
	P("Cord", V(0.12, 1.6, 0.12), V(x, 12.2, z), DARK, M.Metal, { CanCollide = false })
	P("Shade", V(0.9, 2.4, 2.4), CF(x, 11.2, z) * up, rgb(96, 34, 40), M.Fabric, { Shape = cyl, CanCollide = false, CastShadow = false })
	light(P("LobbyBulb", V(0.8, 0.8, 0.8), V(x, 10.6, z), rgb(255, 224, 176), M.Neon, { Shape = ball, CanCollide = false }), "PointLight", WARM, 26, 1.2)
end
hallLamp(-8.5, Z - 4) hallLamp(5, Z - 4) hallLamp(0, Z + 8)

-- THE DEPOT: a big dark garage in front of the hall. Walk into the back of a van to join its group.
section("Depot")
do
	local CONCRETE, STEEL, GLOW = rgb(70, 68, 66), rgb(52, 50, 52), rgb(255, 196, 104)
	P("DepotFloor", V(152, 1, 113), V(0, 0.5, Z - 70.5), CONCRETE, M.Concrete)
	P("DepotCeiling", V(152, 1, 113), V(0, 24.5, Z - 70.5), rgb(40, 38, 40), M.CorrodedMetal)
	for _, x in { -46.5, 46.5 } do P("DepotWall", V(59, 24, 1), V(x, 12, Z - 14), rgb(84, 66, 58), M.Brick) end
	P("DepotWall", V(34.6, 11, 1), V(0, 19, Z - 14), rgb(84, 66, 58), M.Brick)
	for _, x in { -75.5, 75.5 } do P("DepotWall", V(1, 24, 113), V(x, 12, Z - 70.5), rgb(84, 66, 58), M.Brick) end
	P("DepotWall", V(152, 24, 1), V(0, 12, Z - 126.5), rgb(84, 66, 58), M.Brick)
	for _, x in { -50, -25, 0, 25, 50 } do
		P("Column", V(1.4, 24, 1.4), V(x, 12, Z - 74), STEEL, M.Metal)
		P("ColumnBand", V(1.5, 1.6, 1.5), V(x, 3.4, Z - 74), rgb(150, 112, 40), M.Metal, { CanCollide = false })
	end
	for _, z in { -34, -58, -82, -106 } do P("Beam", V(151, 1.2, 1), V(0, 23.4, Z + z), STEEL, M.Metal, { CanCollide = false }) end
	for _, x in { -51, -17, 17, 51 } do for _, z in { -36, -62 } do
		P("DepotCord", V(0.12, 4, 0.12), V(x, 21.6, Z + z), DARK, M.Metal, { CanCollide = false })
		P("DepotShade", V(1, 3.6, 3.6), CF(x, 19.6, Z + z) * up, rgb(44, 50, 46), M.Metal, { Shape = cyl, CanCollide = false, CastShadow = false })
		local b = P("DepotBulb", V(1, 1, 1), V(x, 18.9, Z + z), rgb(255, 224, 176), M.Neon, { Shape = ball, CanCollide = false, CastShadow = false })
		CollectionService:AddTag(light(b, "PointLight", rgb(255, 198, 128), 40, 1.1), "DepotLight")
		CollectionService:AddTag(b, "DepotBulb")
	end end
	local paints = { rgb(122, 116, 104), rgb(74, 40, 40), rgb(46, 58, 70), rgb(92, 82, 58), rgb(52, 64, 54), rgb(60, 48, 62) }
	for k, size in require(game:GetService("ReplicatedStorage").DoorGame.Config:Clone()).Vans do -- a copy, because Studio remembers the old values
		local x, b, paint = -62.5 + (k - 1) * 25, Z - 80, paints[k]
		for _, s in { -9, 9 } do P("BayLine", V(0.5, 0.04, 40), V(x + s, 1.02, b - 10), rgb(168, 130, 46), M.SmoothPlastic, { CanCollide = false }) end
		P("Deck", V(12, 0.6, 24), V(x, 2.3, b - 12), rgb(60, 56, 54), M.DiamondPlate)
		for _, s in { -1, 1 } do
			P("Side", V(0.3, 8.8, 24), V(x + s * 5.85, 7, b - 12), paint, M.Metal)
			P("Ply", V(0.1, 8.4, 23.6), V(x + s * 5.65, 6.9, b - 12), rgb(74, 58, 44), M.WoodPlanks)
			P("Bench", V(1.7, 0.35, 20), V(x + s * 4.7, 4.3, b - 12.5), rgb(88, 40, 40), M.Fabric)
			P("BenchBox", V(1.4, 1.6, 20), V(x + s * 4.8, 3.4, b - 12.5), rgb(40, 34, 32), M.Metal)
			P("OpenDoor", V(0.25, 8.4, 5.6), CF(x + s * 6.1, 6.9, b) * CFrame.Angles(0, s * math.rad(16), 0) * CF(0, 0, 2.8), paint, M.Metal, { CanCollide = false })
			local tail = P("TailLight", V(0.6, 1.3, 0.2), V(x + s * 5.6, 3.6, b + 0.15), rgb(200, 26, 22), M.Neon, { CanCollide = false })
			if s == 1 then light(tail, "PointLight", rgb(255, 40, 30), 9, 1).Shadows = false end
			for _, z in { -5, -27.5 } do P("Wheel", V(1.1, 3.4, 3.4), V(x + s * 5.7, 2.7, b + z), rgb(24, 23, 24), M.Rubber, { Shape = cyl, CanCollide = false }) end
			P("VanHeadlight", V(1.1, 0.8, 0.2), V(x + s * 3.8, 3.8, b - 31.4), rgb(255, 236, 196), M.Neon, { CanCollide = false })
		end
		P("Front", V(12, 8.8, 0.3), V(x, 7, b - 23.85), paint, M.Metal)
		P("Roof", V(12, 0.3, 24), V(x, 11.5, b - 12), paint, M.Metal)
		P("Cab", V(10.6, 6.6, 7.2), V(x, 5.2, b - 27.7), paint, M.Metal)
		P("Windscreen", V(9.4, 2.6, 0.2), V(x, 6.9, b - 31.35), rgb(18, 22, 28), M.Glass)
		P("Bumper", V(12, 0.7, 0.5), V(x, 1.75, b - 0.1), STEEL, M.Metal, { CanCollide = false })
		P("Ramp", V(8, 0.2, 6.3), CF(x, 1.72, b + 3) * CFrame.Angles(math.atan(1.6 / 6), 0, 0), rgb(66, 62, 58), M.DiamondPlate)
		local strip = P("VanLamp", V(0.5, 0.15, 7), V(x, 11.2, b - 9), GLOW, M.Neon, { CanCollide = false, CastShadow = false })
		light(strip, "PointLight", GLOW, 17, 1.5)
		P("Shutter", V(17, 15, 0.4), V(x, 8.5, Z - 125.8), rgb(62, 64, 66), M.CorrodedMetal)
		for y = 2, 15 do P("Slat", V(17, 0.12, 0.6), V(x, y, Z - 125.8), rgb(40, 40, 42), M.Metal, { CanCollide = false }) end
		P("Doors" .. k, V(11.6, 8.7, 0.3), V(x, 7, b - 0.3), paint, M.Metal, { Transparency = 1, CanCollide = false })
		P("Zone" .. k, V(11, 9, 22), V(x, 6.8, b - 12), RED, nil, { Transparency = 1, CanCollide = false, CanQuery = false })
		prompt(P("Go" .. k, V(1, 1, 1), V(x, 5, b - 22), RED, nil, { Transparency = 1, CanCollide = false, CanQuery = false }), "Go", "Leave now", "", 0.6, 8)
		-- The lit sign over the back doors, and a smaller one inside
		local _, g = board("VanSign" .. k, V(13, 5.2, 0.12), V(x, 15.6, b + 1.5), Enum.NormalId.Back, rgb(18, 15, 15))
		g.LightInfluence, g.Brightness, g.PixelsPerStud = 0, 1.8, 34
		line(g, "Title", "Van " .. k, 0.05, 0.36, 62, TYPED, rgb(255, 185, 94))
		line(g, "Count", "0 of " .. size, 0.4, 0.32, 54, TYPED, CREAM)
		line(g, "Hint", "Walk in to join", 0.73, 0.25, 40, HAND, rgb(196, 176, 150))
		for _, s in { -5, 5 } do P("SignChain", V(0.12, 5.4, 0.12), V(x + s, 21, b + 1.5), DARK, M.Metal, { CanCollide = false }) end
		local _, n = board("VanInside" .. k, V(8.6, 4.6, 0.1), V(x, 7.8, b - 23.3), Enum.NormalId.Back, rgb(18, 15, 15))
		n.LightInfluence, n.Brightness = 0, 1.4
		line(n, "Title", "", 0.05, 0.22, 48, TYPED, rgb(255, 185, 94))
		line(n, "Names", "", 0.28, 0.48, 32, HAND, CREAM)
		line(n, "Time", "", 0.78, 0.2, 36, TYPED, rgb(226, 88, 72))
	end
	-- Somewhere to wait, and things nobody has cleared away
	for _, x in { -60, -44, 44, 60 } do
		P("WaitSeat", V(10, 0.4, 2.2), V(x, 2.6, Z - 17.5), rgb(84, 58, 40), M.WoodPlanks)
		P("WaitBack", V(10, 2.2, 0.3), V(x, 4, Z - 16.4), rgb(84, 58, 40), M.WoodPlanks)
		for _, s in { -4.2, 4.2 } do P("WaitLeg", V(0.4, 1.5, 2), V(x + s, 1.7, Z - 17.5), STEEL, M.Metal) end
	end
	local r = Random.new(5)
	for i = 1, 16 do
		local s = r:NextNumber(2.4, 4)
		P("Crate", V(s, s, s), CF((i % 2 == 0 and 1 or -1) * r:NextNumber(66, 72), 1 + s / 2, Z - r:NextNumber(22, 72)) * CFrame.Angles(0, r:NextNumber(0, 1.5), 0), rgb(96, 70, 46), M.WoodPlanks)
	end
	local _, w = board("HallSign", V(15, 2.6, 0.1), V(0, 15.4, Z - 14.7), Enum.NormalId.Front)
	line(w, "Title", "Waiting room", 0.06, 0.5, 64, TYPED, INKY)
	line(w, "Body", "Jobs, games and how it can end", 0.56, 0.4, 42, HAND, INKY)
	for i, m in { { -26, "Tom Harker", "Went to fix a lamp on Hollow Lane. His van came back without him." }, { -34, "Ruth", "Answered the door at ten past two. Nobody had knocked." }, { 26, "Two hikers", "Last seen waving from the trees. They were very tall." }, { 34, "Edith Marlow", "If she rings you, don't say your address." } } do
		local _, g = board("Missing", V(4.4, 5.6, 0.1), V(m[1], 6.8 + i % 2 * 0.5, Z - 14.7), Enum.NormalId.Front)
		line(g, "Title", "Missing", 0.05, 0.16, 48, TYPED, rgb(130, 30, 30))
		line(g, "Name", m[2], 0.25, 0.14, 32, TYPED, INKY)
		line(g, "Body", m[3], 0.44, 0.52, 32, HAND, INKY)
	end
end

section("Street")
-- One lane each, noses toward the phone booth: { x, z, yaw, x of the headlights }
for name, d in { Van = { -9, -83, 98, -2.4 }, PoliceCar = { -9, -92, 90, -0.4 } } do
	local car = place(Store[name], V(d[1], 0.12, d[2]), d[3])
	if car then
		car.Name = name
		local lo, hi = V(1, 1, 1) * math.huge, V(1, 1, 1) * -math.huge
		for _, p in car:GetDescendants() do
			if p:IsA("BasePart") then
				p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
				lo, hi = lo:Min(p.Position), hi:Max(p.Position)
			end
		end
		-- One plain solid shape instead of dozens of odd ones
		local nose = name == "Van" and 1.3 or 0 -- the van's bumper sticks out past its lights
		P("Body", V(d[4] - lo.X + 0.6 + nose, hi.Y - 0.4, hi.Z - lo.Z + 0.6), V((lo.X + d[4] + nose) / 2, hi.Y / 2 + 0.2, (lo.Z + hi.Z) / 2), DARK, nil, { Transparency = 1, CanQuery = false }).Parent = car
		for _, z in { -1.8, 1.8 } do
			local b = P("Headlight", V(0.3, 0.4, 0.4), V(d[4], 2.2, (lo.Z + hi.Z) / 2 + z), rgb(255, 240, 210), M.Neon, { CanCollide = false })
			light(b, "PointLight", rgb(255, 236, 200), 16, 1)
			b.Parent = car
		end
	end
end
-- Edges, so nobody wanders off outside
P("Barrier", V(6, 12, 1), V(0, 7, -23.2), RED, nil, { Transparency = 1, CanQuery = false }).Name = "DoorBarrier"

local spawnAt = workspace:FindFirstChild("SpawnLocation")
if spawnAt then
	spawnAt.CFrame, spawnAt.Size = CF(0, 1.1, 8000 - 36), V(40, 0.2, 12)
	spawnAt.Transparency, spawnAt.CanCollide, spawnAt.Duration = 1, false, 0
	for _, d in spawnAt:GetChildren() do if d:IsA("Decal") then d.Transparency = 1 end end
end
local base = workspace:FindFirstChild("Baseplate")
if base then base:Destroy() end

-- 3D knock at the door
local ap, em, wire = Instance.new("AudioPlayer"), Instance.new("AudioEmitter"), Instance.new("Wire")
ap.Name, ap.Asset, ap.Volume = "Knock", "rbxassetid://9120918417", 2
ap.Parent, em.Parent = door, door
wire.SourceInstance, wire.TargetInstance, wire.Parent = ap, em, door
pcall(function() SoundService.DefaultListenerLocation = Enum.ListenerLocation.Camera end)

map.Parent = workspace

Lighting.ClockTime, Lighting.Brightness, Lighting.EnvironmentDiffuseScale = 0, 2.2, 0.3
Lighting.Ambient, Lighting.OutdoorAmbient = rgb(66, 60, 74), rgb(104, 122, 152)
Lighting.ExposureCompensation, Lighting.EnvironmentSpecularScale = 0.15, 0.4
for _, c in { "Atmosphere", "ColorCorrectionEffect", "BloomEffect" } do
	local e = Lighting:FindFirstChildOfClass(c) or Instance.new(c)
	e.Parent = Lighting
	if c == "Atmosphere" then e.Density, e.Color, e.Decay, e.Haze, e.Glare = 0.38, rgb(70, 88, 104), rgb(26, 30, 44), 2, 0
	elseif c == "ColorCorrectionEffect" then e.Contrast, e.Saturation, e.TintColor = 0.06, -0.28, rgb(240, 244, 255)
	else e.Intensity, e.Size, e.Threshold = 0.5, 20, 1.4 end
end
pcall(function() Lighting.LightingStyle = Enum.LightingStyle.Realistic end)
local sp = game:GetService("StarterPlayer")
sp.CameraMode, sp.CharacterWalkSpeed = Enum.CameraMode.LockFirstPerson, 14
pcall(function() sp.CharacterUseJumpPower = true sp.CharacterJumpPower = 0 end)
return #map:GetDescendants()
