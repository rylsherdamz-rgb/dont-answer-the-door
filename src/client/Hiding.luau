-- How a hiding player's body looks to everybody else: tucked into the place, never standing up through it.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CF, ANG, rad = CFrame.new, CFrame.Angles, math.rad
local Hiding = {}

-- Nothing shows in these: closed doors, a heavy curtain, a cloth down to the floor
local CLOSED = { Wardrobe = true, Curtains = true, UnderConsole = true }
-- "body" is how the hips lean. "at" is where the head goes, from the seat that player looks out of; the rest hangs off it.
local function sides(t, name, make) for _, side in { "Left", "Right" } do t[side .. name] = make(side == "Left" and -1 or 1) end return t end
local FLAT = { body = ANG(rad(-88), 0, 0), Neck = ANG(rad(62), 0, 0) } -- on the belly, chin up
sides(FLAT, "Shoulder", function(s) return ANG(0, 0, s * 0.1) end)
FLAT.at = { CF(2.2, 0, 2.1) * ANG(0, rad(-90), 0), CF(0.4, 0, 3.7) * ANG(0, rad(-90), 0) } -- lengthways under the bed, side by side
sides(FLAT, "Hip", function(s) return ANG(0, 0, s * 0.08) end)
local FOURS = { body = ANG(rad(-84), 0, 0), Neck = ANG(rad(66), 0, 0) } -- hands and knees
FOURS.at = { CF(0, -0.1, 0.8), CF(0, -0.1, 0.8) }
sides(FOURS, "Shoulder", function() return ANG(rad(70), 0, 0) end)
sides(FOURS, "Elbow", function() return ANG(rad(42), 0, 0) end)
sides(FOURS, "Hip", function() return ANG(rad(112), 0, 0) end)
sides(FOURS, "Knee", function() return ANG(rad(-118), 0, 0) end)
local LOW = { body = ANG(rad(-16), 0, 0), Neck = ANG(rad(12), 0, 0) } -- crouched, arms round the knees
LOW.at = { CF(0.3, -2.4, 0.1) * ANG(0, rad(90), 0), CF(0.3, -2.4, 0.1) * ANG(0, rad(90), 0) } -- right down, below the top of what they hide behind
sides(LOW, "Shoulder", function(s) return ANG(rad(48), 0, 0) * ANG(0, 0, -s * 0.12) end)
sides(LOW, "Elbow", function() return ANG(rad(78), 0, 0) end)
sides(LOW, "Hip", function(s) return ANG(rad(118), 0, 0) * ANG(0, 0, s * 0.06) end)
sides(LOW, "Knee", function() return ANG(rad(-132), 0, 0) end)
sides(LOW, "Ankle", function() return ANG(rad(24), 0, 0) end)
local POSES = { UnderBed = FLAT, UnderTable = FOURS, BehindSofa = LOW, BehindBoxes = LOW }

local function placeOf(p) local h = p:GetAttribute("Hidden") return h and h:match("%.(%a+)%-?[%d%.e%-]*$") end
function Hiding.closed(p) local at = placeOf(p) return at ~= nil and POSES[at] == nil or CLOSED[at or ""] == true end

local bodies = {}
local function joints(c)
	local b = bodies[c]
	if b and b.Root and b.Root.Parent then return b end
	b = {}
	for _, j in c:GetDescendants() do if j:IsA("AnimationConstraint") then b[j.Name] = j end end
	bodies[c] = b
	c.Destroying:Once(function() bodies[c] = nil end)
	return b
end
local function hold(c, pose, now, seat)
	local j = joints(c)
	if not (j.Root and j.Waist and j.Neck) then return end
	local breath = math.sin(now * 2.1 + c:GetPivot().X) * 0.018 -- quick, shallow breaths
	for name, x in j do if name ~= "Root" then x.Transform = pose[name] or CF() end end
	j.Waist.Transform = ANG(breath, 0, 0)
	j.Neck.Transform = (pose.Neck or CF()) * ANG(0, math.noise(now * 0.5, c:GetPivot().Z) * 0.5, 0) -- looking about
	-- where the hips must be for the head to end up at the seat
	local up = j.Waist.Attachment0.CFrame * j.Waist.Transform * j.Waist.Attachment1.CFrame:Inverse()
	local head = pose.body * up * j.Neck.Attachment0.CFrame * j.Neck.Transform * j.Neck.Attachment1.CFrame:Inverse()
	local hips = pose.at[seat] * CF(-head.Position) * pose.body
	j.Root.Transform = j.Root.Attachment0.CFrame:Inverse() * hips * j.Root.Attachment1.CFrame
end
-- Facing a wall, a player's arms hang close instead of swinging into it
local WALLS = RaycastParams.new()
WALLS.FilterType, WALLS.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { workspace:WaitForChild("Map") }
local folded = setmetatable({}, { __mode = "k" })
local function fold(c, dt)
	local j, root = joints(c), c.PrimaryPart
	if not (root and j.LeftShoulder and j.RightShoulder and j.LeftElbow and j.RightElbow) then return end
	local near = workspace:Raycast(root.Position + Vector3.new(0, 0.5, 0), root.CFrame.LookVector * 3, WALLS) ~= nil
	local k = (folded[c] or 0) + ((near and 1 or 0) - (folded[c] or 0)) * math.min(1, dt * 12)
	folded[c] = k
	if k < 0.02 then return end
	for _, name in { "LeftShoulder", "RightShoulder", "LeftElbow", "RightElbow" } do j[name].Transform = j[name].Transform:Lerp(CF(), k) end
end
RunService.PreSimulation:Connect(function(dt)
	local now = os.clock()
	for _, p in Players:GetPlayers() do
		local pose = p.Character and POSES[placeOf(p) or ""]
		if pose then hold(p.Character, pose, now, p:GetAttribute("Seat") or 1) elseif p.Character then fold(p.Character, dt) end
	end
end)
return Hiding
