-- Dresses the cast from Roblox's own avatar catalogue and stores them in ServerStorage.DoorCast, ready to clone.
-- Run in Edit: python3 tools/studio.py people. Every item is made by Roblox; ids are listed in tools/ASSETS.md.
local Players, AssetService, InsertService = game:GetService("Players"), game:GetService("AssetService"), game:GetService("InsertService")
local rgb, V, CF = Color3.fromRGB, Vector3.new, CFrame.new
local T = Enum.AccessoryType
local store = game:GetService("ServerStorage")
local Rigs = game:GetService("ServerScriptService").DoorGame.Rigs:Clone() -- a copy, so the newest version runs
Rigs.Parent = store
local module = Rigs
Rigs = require(module)
module:Destroy()
local old = store:FindFirstChild("DoorCast")
if old then old:Destroy() end
local cast = Instance.new("Folder")
cast.Name = "DoorCast"

local BODY = { cityMan = 321, cityWoman = 337, officer = 349, postman = 736, tuxedo = 57, bones = 416 }
local looks = {}
local function outfit(bundle)
	if not looks[bundle] then
		for _, it in AssetService:GetBundleDetailsAsync(BODY[bundle]).Items do
			if it.Type == "UserOutfit" then looks[bundle] = Players:GetHumanoidDescriptionFromOutfitIdAsync(it.Id) break end
		end
	end
	return looks[bundle]:Clone()
end
local function dress(bundle, skin, o)
	local d = outfit(bundle)
	for _, k in { "HeadColor", "TorsoColor", "LeftArmColor", "RightArmColor", "LeftLegColor", "RightLegColor" } do d[k] = skin end
	for k, v in o.set or {} do d[k] = v end
	if o.wear then
		local list = d:GetAccessories(true)
		for i, w in o.wear do table.insert(list, { AssetId = w[1], AccessoryType = w[2], IsLayered = true, Order = i }) end
		d:SetAccessories(list, true)
	end
	local m = Players:CreateHumanoidModelFromDescriptionAsync(d, Enum.HumanoidRigType.R15)
	for _, s in m:GetDescendants() do if s:IsA("LuaSourceContainer") then s:Destroy() end end -- the game animates them itself
	return m
end
-- One flat colour in place of an item's picture
local function plain(part, color, mat)
	if part:IsA("MeshPart") then part.TextureID = "" end
	for _, d in part:GetChildren() do
		if d:IsA("SpecialMesh") then d.TextureId, d.VertexColor = "", V(1, 1, 1)
		elseif d:IsA("SurfaceAppearance") then d:Destroy() end
	end
	part.Color, part.Material = color, mat or Enum.Material.Fabric
end
local function tint(part, c) for _, d in part:GetDescendants() do if d:IsA("SpecialMesh") then d.VertexColor = c end end end
local function worn(m, kind) for _, a in m:GetChildren() do if a:IsA("Accessory") and a.AccessoryType == kind then return a.Handle, a end end end
local function grow(m, kind, k, drop) -- keeps the item where it sits on the body
	local handle = worn(m, kind)
	for _, d in handle:GetChildren() do
		if d:IsA("SpecialMesh") then d.Scale *= k elseif d:IsA("Attachment") then d.Position = d.Position * k + V(0, drop or 0, 0) elseif d:IsA("Weld") then d.C0 = CF(d.C0.Position * k + V(0, drop or 0, 0)) * d.C0.Rotation end
	end
	handle.Size *= k
end
local function finish(m, name)
	m.Name = name
	local h = m:FindFirstChildOfClass("Humanoid")
	h.DisplayDistanceType, h.HealthDisplayType = Enum.HumanoidDisplayDistanceType.None, Enum.HumanoidHealthDisplayType.AlwaysOff
	h.BreakJointsOnDeath, h.RequiresNeck = false, false
	h.AutomaticScalingEnabled = false -- or Roblox puts the stretched limbs back to normal
	local paint = m:FindFirstChildOfClass("BodyColors") -- the parts already have their colours
	if paint then paint:Destroy() end
	Rigs.settle(m)
	m.Parent = cast
	return m
end

local SKIN = { fair = rgb(234, 192, 164), warm = rgb(214, 160, 126), old = rgb(228, 190, 168) }
for w, c in { rgb(150, 34, 40), rgb(40, 96, 62) } do
	local m = dress("cityWoman", SKIN.old, { set = { HairAccessory = "81688919", FaceAccessory = "121390054", NeckAccessory = "99860652", WidthScale = 1.02, HeightScale = 0.94 },
		wear = { { 9274449156, T.DressSkirt }, { 6984771334, T.Sweater } } })
	plain(worn(m, T.Hair), rgb(196, 194, 192), Enum.Material.Fabric)
	plain(worn(m, T.Neck), c)
	grow(m, T.Neck, 0.74, 0.28)
	plain(worn(m, T.Face), rgb(52, 38, 34), Enum.Material.SmoothPlastic)
	grow(m, T.Face, 0.68, 0.02)
	plain(worn(m, T.DressSkirt), rgb(58, 50, 62))
	finish(m, "vale" .. w)
end
for w, c in { rgb(176, 36, 40), rgb(38, 78, 158) } do
	local m = dress("postman", SKIN.warm, { set = { HatAccessory = "348212308", HairAccessory = outfit("cityMan").HairAccessory, Head = outfit("cityMan").Head } })
	plain(worn(m, T.Hat), c)
	grow(m, T.Hat, 1.2)
	grow(m, T.Hair, 0.92)
	plain(worn(m, T.Hair), rgb(66, 44, 32))
	finish(m, "pip" .. w)
end
for w = 1, 2 do
	local m = dress("officer", SKIN.warm, { set = { FaceAccessory = "", HairAccessory = "3814481268" } })
	plain(worn(m, T.Hair), rgb(44, 32, 28))
	grow(m, T.Hair, 0.93, 0.05) -- or it comes through the cap
	grow(m, T.Hat, 1.05)
	finish(m, "reed" .. w)
end
for w, c in { rgb(238, 184, 34), rgb(236, 236, 232) } do
	local m = dress("cityMan", SKIN.fair, { set = { HatAccessory = "1080945", FaceAccessory = "158066137" } })
	plain(worn(m, T.Hat), c, Enum.Material.SmoothPlastic)
	grow(m, T.Hair, 0.9, 0.06)
	grow(m, T.Hat, 1.16, 0.1) -- down on his head, not on top of his hair
	grow(m, T.Face, 1, 0.07) -- the moustache belongs under the nose
	finish(m, "sam" .. w)
end
for w, c in { rgb(226, 230, 232), rgb(52, 92, 156) } do -- Nurse Nell
	local m = dress("cityWoman", SKIN.warm, { wear = { { 6984771334, T.Sweater } } })
	plain(worn(m, T.Sweater), c)
	finish(m, "nell" .. w)
end
for w, c in { rgb(20, 18, 22), rgb(214, 210, 200) } do -- Mr. Moss: a top hat, made here so that it fits his head
	local m = dress("tuxedo", rgb(206, 190, 178), { set = { HatAccessory = "", Head = outfit("cityMan").Head, WidthScale = 0.82, DepthScale = 0.85, HeadScale = 0.84 } })
	local h = m.Head
	for _, d in { { "Brim", 0.09, 1.55, 0, c }, { "Crown", 0.9, 1.14, 0.45, c }, { "Ribbon", 0.2, 1.17, 0.14, rgb(96, 24, 32) } } do
		local p = Instance.new("Part")
		p.Name, p.Size, p.Color, p.Material, p.Shape = d[1], V(d[2], d[3], d[3]) * V(1, h.Size.X, h.Size.X), d[5], Enum.Material.Fabric, Enum.PartType.Cylinder
		p.CFrame = h.CFrame * CF(0, h.Size.Y * 0.27, 0.03) * CFrame.Angles(math.rad(4), 0, 0) * CF(0, d[4], 0) * CFrame.Angles(0, 0, math.rad(90))
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, false, true
		local j = Instance.new("Weld")
		j.Part0, j.Part1, j.C0, j.Parent = h, p, h.CFrame:ToObjectSpace(p.CFrame), p
		p.Parent = m
	end
	finish(m, "moss" .. w)
end
do
	local m = dress("cityWoman", SKIN.old, { set = { HairAccessory = "3814481268" }, wear = { { 9240776381, T.DressSkirt }, { 8648380153, T.Jacket } } })
	plain(worn(m, T.Hair), rgb(214, 212, 210))
	finish(m, "edith")
end

-- THE THINGS THAT AREN'T PEOPLE
local function stretch(m, sizes) Rigs.stretch(m, sizes) Rigs.settle(m) return m end
local limbs = Rigs.limbs
local function dark(p, color, mat)
	p.TextureID = ""
	for _, d in p:GetChildren() do if d:IsA("SurfaceAppearance") then d:Destroy() end end
	p.Color, p.Material = color, mat or Enum.Material.Slate
end
local function strip(m, keep) for _, a in m:GetChildren() do if a:IsA("Accessory") and not keep then a:Destroy() end end end
local function fix(head, p, at) -- a piece that belongs to the head
	p.CFrame = head.CFrame * at
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, false, true
	local w = Instance.new("Weld")
	w.Part0, w.Part1, w.C0, w.Parent = head, p, at, p
	p.Parent = head.Parent
	return p
end
local function bit(head, name, size, at, color, mat, shape)
	local p = Instance.new("Part")
	p.Name, p.Size, p.Color, p.Material, p.CastShadow = name, size, color, mat or Enum.Material.SmoothPlastic, false
	if shape then p.Shape = shape end
	return fix(head, p, at)
end
local BALL, NEON = Enum.PartType.Ball, Enum.Material.Neon
local BLACK, PALE = rgb(9, 8, 10), rgb(236, 232, 220)
local ANG = CFrame.Angles
-- A long thin spike: Roblox's own cone, tip upwards
local CONE = AssetService:CreateMeshPartAsync(Content.fromUri("rbxassetid://1033714"))
local function spike(to, name, size, at, color, mat)
	local p = CONE:Clone()
	p.Name, p.Size, p.Color, p.Material, p.CastShadow = name, size, color, mat, false
	return fix(to, p, at)
end
local function claws(m, long, color, mat) -- at the ends of the fingers
	for _, side in { "LeftHand", "RightHand" } do
		local h = m[side]
		for i = 1, 4 do
			local reach = long * (1 - math.abs(i - 2.4) * 0.14)
			spike(h, "Claw", V(0.1, reach, 0.1), CF(0, -h.Size.Y * 0.36, (i - 2.5) * h.Size.Z * 0.2) * ANG(math.rad((2.5 - i) * 5), 0, 0) * CF(0, -reach / 2, 0) * ANG(math.pi, 0, 0), color, mat)
		end
	end
end
-- A starved, blackened body with the crone's head
local function starved(name, long, roll)
	local m = dress("bones", BLACK, {})
	strip(m)
	for _, p in m:GetChildren() do if p:IsA("MeshPart") then dark(p, rgb(22, 18, 18)) end end
	stretch(m, long)
	stretch(m, { LeftHand = V(1, 1.9, 1.15), RightHand = V(1, 1.9, 1.15) }) -- fingers far too long
	local head = m.Head
	local mesh
	for _, d in store.DoorPeople.crone:GetDescendants() do if d:IsA("MeshPart") and string.find(string.lower(d.Name), "head") then mesh = d:Clone() end end
	local k = 2.1 / mesh.Size.Y
	mesh.Name, mesh.Size = "Mask", mesh.Size * k
	local skin = Instance.new("SurfaceAppearance")
	skin.ColorMap, skin.Color, skin.Parent = mesh.TextureID, rgb(88, 100, 96), mesh -- the same face, long dead
	fix(head, mesh, roll * CF(0, -0.42, -0.1))
	head.Transparency = 1
	for _, side in { -1, 1 } do
		local hole = bit(head, "Socket", V(0.3, 0.26, 0.24), roll * CF(side * 0.19, 0.08, -0.5), Color3.new(), NEON)
		local eye = bit(head, "Eye", V(0.05, 0.05, 0.05), roll * CF(side * 0.18, 0.08, -0.63), PALE, NEON)
		Instance.new("SpecialMesh", hole).MeshType = Enum.MeshType.Sphere
		Instance.new("SpecialMesh", eye).MeshType = Enum.MeshType.Sphere
	end
	return finish(m, name), mesh
end
starved("mimic", limbs(V(1.05, 1.5, 1.05), V(1, 1.32, 1), V(0.72, 1.2, 0.85)), CF())
starved("crawler", limbs(V(0.95, 2.5, 0.95), V(0.95, 1.95, 0.95), V(0.72, 1.5, 0.85)), ANG(0, 0, math.rad(24))) -- arms like a spider, and its neck is broken
-- A smooth head, and a way to set things into its surface: "turn" is degrees round from the front, "y" is height
local function skull(m, size, color, lift, mat)
	local h = m.Head
	h.Transparency = 1
	for _, d in h:GetChildren() do if d:IsA("Decal") then d:Destroy() end end
	local p = bit(h, "Mask", size, CF(0, lift, 0), color, mat or NEON) -- black neon takes no light at all: a hole in the shape of a man
	Instance.new("SpecialMesh", p).MeshType = Enum.MeshType.Sphere
	local a, b, c = size.X / 2, size.Y / 2, size.Z / 2
	return function(name, turn, y, sz, sunk, col, mat, round, tilt)
		local r, t = math.sqrt(math.max(0, 1 - (y / b) ^ 2)), math.rad(turn)
		local q = bit(h, name, sz, CF(0, lift, 0) * CF(a * r * math.sin(t), y, -c * r * math.cos(t)) * ANG(0, -t, 0) * ANG(math.asin(math.clamp(y / b, -1, 1)) * 0.7, 0, tilt or 0) * CF(0, 0, sunk), col, mat)
		if round then Instance.new("SpecialMesh", q).MeshType = Enum.MeshType.Sphere end
		return q
	end
end
do -- the Smiler: a man-shaped hole with too many teeth
	local m = dress("cityMan", BLACK, {})
	strip(m)
	for _, p in m:GetChildren() do if p:IsA("MeshPart") then dark(p, Color3.new(), NEON) end end
	stretch(m, limbs(V(0.82, 1.75, 0.82), V(0.85, 1.4, 0.85), V(0.9, 1.15, 0.9)))
	claws(m, 1.25, Color3.new(), NEON)
	local set = skull(m, V(1.3, 1.95, 1.4), Color3.new(), 0.1)
	for i = -9, 9 do -- needles from ear to ear, no two alike
		local a = i / 9
		local y, rough = -0.4 + a * a * 0.46, (i * 53 % 7) / 7
		for _, row in { 1, -1 } do
			local long = (0.36 - math.abs(a) * 0.17) * (0.72 + 0.4 * (row > 0 and rough or 1 - rough))
			local seat = set("Seat", a * 68, y + row * 0.17 * (1 - math.abs(a) * 0.45), V(0.02, 0.02, 0.02), 0, Color3.new(), NEON, false, a * 0.6)
			local at = m.Head.CFrame:ToObjectSpace(seat.CFrame)
			seat:Destroy()
			spike(m.Head, row > 0 and "Tooth" or "LowTooth", V(0.078, long, 0.078), at * CF(0, -row * long / 2, 0) * (row > 0 and ANG(math.pi, 0, 0) or CF()), rgb(150, 142, 118), NEON)
		end
	end
	for _, side in { -1, 1 } do set("Eye", side * 21, 0.3, V(0.085, 0.085, 0.05), 0, rgb(255, 250, 236), NEON, true) end
	finish(m, "smiler")
end
do -- the Long Guest: dressed for dinner, with a head that opens down the middle
	local m = dress("tuxedo", rgb(84, 80, 76), { set = { Head = outfit("cityMan").Head, WidthScale = 0.8, DepthScale = 0.8 } })
	strip(m)
	stretch(m, limbs(V(0.72, 2.1, 0.8), V(0.78, 2.25, 0.85), V(0.82, 1.4, 0.88)))
	stretch(m, { LeftHand = V(0.75, 1.7, 0.75), RightHand = V(0.75, 1.7, 0.75) })
	local set = skull(m, V(1, 2.2, 1.15), rgb(58, 55, 52), 0.38, Enum.Material.Sand) -- no eyes, no nose
	for _, side in { "LeftHand", "RightHand" } do dark(m[side], rgb(50, 47, 45), Enum.Material.Sand) end
	set("Slit", 0, -0.08, V(0.3, 1.62, 0.16), 0, Color3.new(), NEON, true) -- only this, from the brow to the chin
	for i = -8, 8 do for _, side in { -1, 1 } do
		local y = i * 0.088
		local wide = 0.15 * math.sqrt(1 - (y / 0.82) ^ 2)
		local seat = set("Seat", side * math.deg(math.asin(wide / 0.5)), y - 0.08, V(0.02, 0.02, 0.02), -0.09 * (1 - (y / 0.82) ^ 2) - 0.015, BLACK, NEON)
		local at = m.Head.CFrame:ToObjectSpace(seat.CFrame)
		seat:Destroy()
		local long = (0.15 + (i * 31 + side * 3) % 5 * 0.03) * (1 - math.abs(i) * 0.07)
		spike(m.Head, side < 0 and "FangL" or "FangR", V(0.055, long, 0.055), at * CF(-side * long / 2, 0, 0) * ANG(0, 0, side * math.pi / 2), rgb(150, 140, 116), Enum.Material.SmoothPlastic)
	end end
	claws(m, 0.8, rgb(34, 30, 30), Enum.Material.Sand)
	finish(m, "long")
end
cast.Parent = store
local n = {}
for _, m in cast:GetChildren() do table.insert(n, m.Name) end
return table.concat(n, " ")
