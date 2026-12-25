-- The full-screen scares. Each monster has its own, played by its own body: posed by hand, joint by joint, in front of the camera.
local CF, ANG, V3, rad = CFrame.new, CFrame.Angles, Vector3.new, math.rad
local Faces = {}

-- A copy of a character whose joints can be set anywhere, even where nothing is simulated
local function puppet(source)
	local m = source:Clone()
	local joints, held, tied, limb = {}, {}, {}, {}
	for _, d in m:GetDescendants() do
		if d:IsA("AnimationConstraint") then table.insert(joints, { name = d.Name, from = d.Attachment0.Parent, to = d.Attachment1.Parent, a = d.Attachment0.CFrame, b = d.Attachment1.CFrame:Inverse() })
		elseif d:IsA("Weld") and d.Part0 and d.Part1 then table.insert(tied, d)
		elseif d:IsA("BasePart") then d.Anchored = true end
	end
	local order, done = {}, { [m.HumanoidRootPart] = true }
	for _ = 1, #joints do
		for _, j in joints do if done[j.from] and not done[j.to] then done[j.to] = true limb[j.to] = true table.insert(order, j) end end
	end
	local again = true
	while again do -- teeth, claws and hats ride on whatever they are fixed to
		again = false
		for _, w in tied do
			local p, q = w.Part0, w.Part1
			if done[p] and not done[q] then table.insert(held, { q, p, p.CFrame:ToObjectSpace(q.CFrame) }) done[q], again = true, true
			elseif done[q] and not done[p] then table.insert(held, { p, q, q.CFrame:ToObjectSpace(p.CFrame) }) done[p], again = true, true end
		end
	end
	local doll = { model = m }
	function doll.pose(at, turns)
		m.HumanoidRootPart.CFrame = at
		for _, j in order do j.to.CFrame = j.from.CFrame * j.a * (turns[j.name] or CF()) * j.b end
		for _, h in held do h[1].CFrame = h[2].CFrame * h[3] end
	end
	return doll
end

function Faces.new(lens, cam, Looks, rng)
	local dolls = {}
	local function doll(name)
		if not Looks:FindFirstChild(name) then return nil end
		if not dolls[name] then dolls[name] = puppet(Looks[name]) end
		return dolls[name]
	end
	local function only(d) for _, x in dolls do x.model.Parent = x == d and lens or nil end end
	local function jerk(size) return (rng:NextNumber() - 0.5) * 2 * size end
	local function both(t, name, make) for _, side in { "Left", "Right" } do t[side .. name] = make(side == "Left" and -1 or 1) end end
	local START = CF(0, 0, 0) -- everything faces -Z, towards the camera

	local acts = {}
	-- The Smiler never moves while you can see it. Each time the light comes back it is nearer, and its head has gone further over.
	function acts.smiler()
		local d = doll("smiler")
		local cuts = { { 0, 9, 0.1 }, { 0.3, 0 }, { 0.42, 5.4, 0.5 }, { 0.68, 0 }, { 0.78, 2.5, 1.0 } }
		local last, tilt = 0, 0
		return 1.75, function(t, calm)
			only(d)
			local n = 1
			for i, c in cuts do if t >= c[1] then n = i end end
			local c = cuts[n]
			lens.ImageTransparency = c[2] == 0 and 1 or 0
			if t > last then last = t + 0.05 tilt = jerk(0.14) * calm end
			local far, bite = c[2], math.clamp((t - 1.2) / 0.4, 0, 1) ^ 2
			if n == 5 then far = far - math.min(t - 0.78, 0.4) * 0.8 - bite * 0.95 end
			local turns = { Neck = ANG(0, 0, (c[3] or 0) + (n == 5 and tilt or 0)) }
			both(turns, "Shoulder", function(s) return ANG(n == 5 and 1.75 or 0.1, 0, s * (n == 5 and 0.55 or 0.12)) end)
			both(turns, "Elbow", function() return ANG(n == 5 and 0.75 or 0, 0, 0) end)
			d.pose(START, turns)
			local eye = d.model.Head.Position - V3(0, 0.08 + bite * 0.12, 0)
			cam.FieldOfView = 50 + bite * 26
			cam.CFrame = CFrame.lookAt(eye + V3(0, 0.02, -math.max(far, 0.95)), eye)
		end, { cuts = { 0.42, 0.78 }, hit = 0.78 }
	end
	-- The Mimic is still your neighbour for a moment. Then the head breaks sideways, and the neighbour comes off.
	function acts.mimic(who)
		local person, d = who and doll(who), doll("mimic")
		local turnAt, last, snap = person and 0.62 or 0, 0, CF()
		return turnAt + 1.15, function(t, calm)
			if t < turnAt then
				only(person)
				local a = math.clamp((t - 0.16) / 0.4, 0, 1)
				person.pose(START, { Neck = ANG(0, a * 0.2, a ^ 3 * 1.5), LeftShoulder = ANG(0, 0, -0.08), RightShoulder = ANG(0, 0, 0.08) })
				local eye = person.model.Head.Position
				cam.FieldOfView, cam.CFrame = 46, CFrame.lookAt(eye + V3(0, 0.05, -4.2 + a * 0.7), eye)
				return
			end
			only(d)
			t -= turnAt
			local rush, bite = 1 - (1 - math.min(t / 0.14, 1)) ^ 3, math.clamp((t - 0.72) / 0.3, 0, 1) ^ 2
			if t > last then last = t + rng:NextNumber(0.045, 0.1) snap = ANG(jerk(0.16) * calm, jerk(0.3) * calm, jerk(0.5) * calm) end
			local claw = math.sin(t * 24) * 0.22 * calm
			local turns = { Waist = ANG(-0.25 - bite * 0.2, 0, 0), Neck = ANG(0.25, 0, 0) * snap }
			both(turns, "Shoulder", function(s) return ANG(1.45 + claw * s, 0, s * 0.42) end)
			both(turns, "Elbow", function(s) return ANG(0.55 - claw * s, 0, 0) end)
			d.pose(START, turns)
			local eye = d.model.Head.Position
			cam.FieldOfView = 52 + bite * 18
			cam.CFrame = CFrame.lookAt(eye + V3(jerk(0.02) * calm, 0.05, -(7 - rush * 4.7 - math.min(t, 0.72) * 0.6 - bite * 0.75)), eye)
		end, { hit = turnAt, late = turnAt > 0 }
	end
	-- The Long Guest is too tall for the picture. First a tie. Then it bends down to look at you.
	function acts.long()
		local d = doll("long")
		return 1.95, function(t, calm)
			only(d)
			local a = math.clamp((t - 0.35) / 0.42, 0, 1)
			a = a * a * (3 - 2 * a)
			local bite = math.clamp((t - 1.35) / 0.42, 0, 1) ^ 2
			local turns = { Waist = ANG(-1.05 * a, 0, 0), Neck = ANG(0.75 * a, 0, math.sin(t * 5) * 0.12 * a * calm + a * 0.28) }
			both(turns, "Shoulder", function(s) return ANG(1.5 * a + math.sin(t * 7 + s) * 0.05 * calm, 0, s * 0.5 * a) end)
			both(turns, "Elbow", function() return ANG(0.5 * a, 0, 0) end)
			d.pose(START, turns)
			local chest, head = d.model.LowerTorso.Position + V3(0, 0.5, 0), d.model.Head
			local eye = chest:Lerp(head.Position, a)
			cam.FieldOfView = 50 + bite * 12
			cam.CFrame = CFrame.lookAt(eye + V3(0, -0.9 * a, -(5.4 - 2.2 * a - bite * 1.95)), eye)
		end, { hit = 0.5, late = true }
	end
	-- The Crawler comes along the floor, all elbows, and then straight up at you.
	function acts.crawler()
		local d = doll("crawler")
		local last, look, nod = 0, 0, 0
		return 1.6, function(t, calm)
			only(d)
			local run, leap = math.clamp(t / 0.62, 0, 1), math.clamp((t - 0.62) / 0.16, 0, 1)
			local bite, step = math.clamp((t - 1.12) / 0.32, 0, 1) ^ 2, t * 30
			if t > last then last = t + 0.05 look, nod = jerk(0.5) * calm, jerk(0.22) * calm end
			local turns = { Waist = ANG(rad(-6) + leap * 0.5, 0, math.sin(step) * 0.14 * (1 - leap)), Neck = ANG(rad(78) - leap * 0.95 + nod, 0, look) }
			both(turns, "Hip", function(s) return ANG(0, 0, s * 0.6) * ANG(rad(125) + math.sin(step + (s == 1 and math.pi or 0)) * 0.4, 0, 0) end)
			both(turns, "Knee", function() return ANG(rad(-75), 0, 0) end)
			both(turns, "Shoulder", function(s) return ANG(0, 0, s * (0.62 - leap * 0.2)) * ANG(rad(48) + leap * 1.3 - math.sin(step + (s == 1 and math.pi or 0)) * 0.45 * (1 - leap), 0, 0) end)
			both(turns, "Elbow", function() return ANG(rad(80) - leap * 0.5, 0, 0) end)
			d.pose(CF(0, 2.2 + leap * 1.6, 0) * ANG(rad(-88) + leap * rad(62), math.sin(step) * 0.1 * (1 - leap), 0), turns)
			local eye = d.model.Head.Position
			local far = 9 * (1 - run) + 3.6 - leap * 1.4 - bite * 1.2
			cam.FieldOfView = 54 + bite * 26
			cam.CFrame = CFrame.lookAt(eye + V3(jerk(0.03) * calm, 0.5 * (1 - leap), -math.max(far, 1)), eye)
		end, { hit = 0.62, late = true }
	end

	local out = {}
	function out.has(kind) return acts[kind] ~= nil and Looks:FindFirstChild(kind) ~= nil end
	function out.start(kind, who) return acts[kind](who and Looks:FindFirstChild(who) and who or nil) end -- how long it lasts, what to do each frame, and when the scream comes
	function out.stop() only(nil) lens.ImageTransparency = 0 end
	return out
end
return Faces
