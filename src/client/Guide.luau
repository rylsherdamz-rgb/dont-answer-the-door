-- Draws an outline round whatever needs doing next: the front door on a knock, the fuse box in a blackout, the next job.
local Collection = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local PLAIN = { Tiles = true, CrisperShell = true, MainInterior = true } -- never part of an outline
return function(ui)
	local map, State, me, Config = ui.map, ui.State, ui.me, ui.Config
	local shelf = Instance.new("Folder")
	shelf.Name, shelf.Parent = "Guide", workspace
	local AMBER, RED = Color3.fromRGB(255, 196, 104), Color3.fromRGB(235, 74, 62)

	-- Roblox only outlines solid things, so the outline goes on the furniture itself. These are the pieces that make up each spot.
	local PIECES = {
		Wardrobe = { "DoorTop", "DoorLow" }, UnderBed = { "Vintage Bed" }, UnderTable = { "Table" }, UnderConsole = { "Console" }, BehindSofa = { "Couch", "MeshPart" }, BehindBoxes = { "Box" },
		cat1 = { "Tin" }, dust1 = { "MeshPart" }, table1 = { "CounterTop" }, clock1 = { "Part" }, laundry1 = { "Prop" }, plant2 = { "Prop" },
		bin1 = { "Bin", "Prop" }, bin2 = { "Crate" }, bed1 = { "Vintage Bed" }, mirror1 = { "MirrorFrame" }, picture1 = { "Prop" }, mop1 = { "Prop", "Bucket" }, mop2 = { "Prop" }, post1 = { "Prop" },
		post2 = { "CounterTop" }, trap1 = { "TrapBoard" }, trap2 = { "TrapBoard" }, trap3 = { "TrapBoard" }, tea1 = { "Kettle" }, tea2 = { "SideTable" }, piano1 = { "Old Piano" },
	}
	local function whole(p) -- a store model counts as one thing
		local m = p
		while m.Parent and m.Parent.Parent ~= map and m.Parent ~= map do m = m.Parent end
		return m
	end
	local function near(cf, size, fits)
		local list, seen = {}, {}
		for _, p in workspace:GetPartBoundsInBox(cf, size) do
			if p.Transparency > 0.9 or not p:IsDescendantOf(map) or not fits(p) then continue end
			local m = whole(p)
			if not seen[m] and #list < 24 then seen[m] = true table.insert(list, m) end
		end
		return list
	end
	local function shapes(key, spot)
		if key == "door" then return { map.Door.FrontDoor } end
		if key == "window" then
			local at = spot.Outside.WorldCFrame
			local flat = math.abs(at.LookVector.X) > 0.5
			local pane = Vector3.new(flat and spot.Position.X or at.X, 7.5, flat and at.Z or spot.Position.Z)
			return near(CFrame.new(pane) * at.Rotation, Vector3.new(8.6, 6, 3), function(p) return p.Name == "Frame" or p.Name == "Sill" or p.Name == "Bar" end)
		end
		if spot.Name == "Curtains" then return { map:FindFirstChild("HideDrape", true) } end
		local names = PIECES[spot.Name]
		if names then return near(spot.CFrame, spot.Size + Vector3.one * 3, function(p) return table.find(names, p.Name) ~= nil end) end
		return near(spot.CFrame, spot.Size + Vector3.one * 0.3, function(p) return not PLAIN[p.Name] and not p:IsDescendantOf(map.Shell) and math.max(p.Size.X, p.Size.Y, p.Size.Z) < 11 end)
	end

	local wanted = "" -- which outlines are up now
	local lit = {}
	local function targets()
		local s = State:GetAttributes()
		if s.Phase ~= "Night" or me:GetAttribute("Ghost") or me:GetAttribute("Hidden") or ui.open() ~= nil then return {} end
		local list = {}
		if s.Hunt or s.Event == "hide" then
			for _, spot in Collection:GetTagged("HideSpot") do table.insert(list, { "hide", spot }) end
		elseif s.Event == "lights" then
			for _, w in map.Switches:GetChildren() do
				local sw = w:FindFirstChild("Switch")
				if sw and sw.ActionText == "Switch off" then table.insert(list, { "switch", w }) end
			end
		elseif s.Event then return {}
		elseif s.Window and map.Windows:FindFirstChild(s.Window) then table.insert(list, { "window", map.Windows[s.Window] })
		elseif s.Power == false then table.insert(list, { "fuse", map.Utility.FuseStation })
		elseif s.Visitor then table.insert(list, { "door", map.Door.DoorStation })
		else
			local carry, open_ = me:GetAttribute("Carry"), {}
			for _, c in Config.Chores do
				for i, words in c.steps do
					if map.Chores[c.id .. i].Chore.Enabled then
						local at = table.find(string.split(s.Chores or "", "\n"), words) or 99
						table.insert(open_, { at = carry == c.id and 0 or at, spot = map.Chores[c.id .. i], words = words })
					end
				end
			end
			table.sort(open_, function(a, b) return a.at < b.at end)
			if #open_ > 0 then -- with friends about, everyone is sent to a different job
				local place = 0 -- everyone's own list puts them first, so count by id, which is the same for all
				for _, p in Players:GetPlayers() do if p.UserId < me.UserId then place += 1 end end
				local n = open_[1].at == 0 and 1 or place % #open_ + 1
				list[1] = { "job", open_[n].spot, open_[n].words }
			end
		end
		return list
	end

	local out = {}
	function out.refresh()
		local list = targets()
		local names = {}
		for i, t in list do names[i] = t[1] .. t[2]:GetFullName() .. tostring(t[2].Position) end
		local now = table.concat(names, "|")
		if now == wanted then return end
		wanted = now
		shelf:ClearAllChildren()
		table.clear(lit)
		out.words = nil
		for _, t in list do
			for _, thing in shapes(t[1], t[2]) do
				local h = Instance.new("Highlight")
				h.Name, h.FillTransparency, h.OutlineColor, h.DepthMode = t[1], 1, (t[1] == "window" or t[1] == "fuse") and RED or AMBER, Enum.HighlightDepthMode.AlwaysOnTop
				h.Adornee, h.Parent = thing, shelf
				table.insert(lit, h)
			end
			out.words = t[3]
		end
		if out.changed then out.changed() end
	end
	task.spawn(function()
		while true do
			local ok, why = pcall(out.refresh)
			if not ok then warn("Outline: " .. tostring(why)) end
			task.wait(0.25)
		end
	end)
	RunService.Heartbeat:Connect(function() -- breathes slowly
		local a = 0.3 + math.sin(os.clock() * 3) * 0.25
		for _, h in lit do h.OutlineTransparency = a end
	end)
	return out
end
