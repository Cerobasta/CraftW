local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local VirtualInputManager = game:GetService("VirtualInputManager")
local GuiService = game:GetService("GuiService")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

-- // CONFIGURATION // --
local BossList = {"Cthulhu", "Herculus", "Hydra", "Rex"}
local TPMethods = {"Above", "Behind", "Below"}

local Settings = {
	OrbitEnabled = false,
	TPEnabled = false,
	AimbotEnabled = false,
	AutoM1Enabled = false,
	AutoUtilityEnabled = false,
	AutoCastEnabled = false,
	AutoReadyEnabled = false,
	TPMethod = "Above",
	TPDistance = 7,
	UtilityCooldown = 0.5,
	CastCooldown = 0.1,
	ReadyCooldown = 1.0,
	SelectedWeapon = "None",
	TargetIndex = 1,
	TargetName = BossList[1],
	Radius = 25,
	Speed = 3,
	Height = 5,
	AimPart = "HumanoidRootPart",
	Smoothness = 1
}

local function getNetworkRequest()
	local net = ReplicatedStorage:FindFirstChild("Network")
	return net and net:FindFirstChild("Request")
end

local function getTargetData()
	local target = workspace:FindFirstChild(Settings.TargetName)
	if not target then return nil, nil, nil, false end
	if target:IsA("BasePart") then return target, target, nil, true end

	local root = target:FindFirstChild("HumanoidRootPart")
		or target:FindFirstChild(Settings.AimPart)
		or target:FindFirstChildWhichIsA("BasePart")
	local hum = target:FindFirstChildOfClass("Humanoid")
	local alive = root ~= nil and (hum == nil or hum.Health > 0)
	return target, root, hum, alive
end

local function getTPOffsetCFrame(targetRoot)
	local d = Settings.TPDistance
	if Settings.TPMethod == "Above" then return targetRoot.CFrame * CFrame.new(0, d, 0)
	elseif Settings.TPMethod == "Behind" then return targetRoot.CFrame * CFrame.new(0, 0, d)
	elseif Settings.TPMethod == "Below" then return targetRoot.CFrame * CFrame.new(0, -d, 0) end
	return targetRoot.CFrame
end

local function triggerRefightVote()
	local pGui = LocalPlayer:FindFirstChild("PlayerGui")
	local voteGui = pGui and pGui:FindFirstChild("RefightVote")
	if not voteGui or not voteGui.Enabled then return end

	local root = voteGui:FindFirstChild("Root")
	local btn = root and root:FindFirstChild("Button")
	if not btn or not btn.Visible then return end

	local fired = false
	if getconnections then
		pcall(function()
			for _, conn in ipairs(getconnections(btn.MouseButton1Click)) do conn:Fire() fired = true end
			for _, conn in ipairs(getconnections(btn.Activated)) do conn:Fire() fired = true end
		end)
	end

	if not fired then
		local inset = GuiService:GetGuiInset()
		local centerX = btn.AbsolutePosition.X + (btn.AbsoluteSize.X * 0.5)
		local centerY = btn.AbsolutePosition.Y + (btn.AbsoluteSize.Y * 0.5) + inset.Y
		pcall(function()
			VirtualInputManager:SendMouseButtonEvent(centerX, centerY, 0, true, game, 1)
			task.wait(0.05)
			VirtualInputManager:SendMouseButtonEvent(centerX, centerY, 0, false, game, 1)
		end)
	end
end
-- Destroy any old Boss Hub UI before loading the new one
for _, guiName in ipairs({"CeroBossHubUI", "BossHubGUI"}) do
	pcall(function()
		if CoreGui:FindFirstChild(guiName) then CoreGui[guiName]:Destroy() end
	end)
	local pGui = LocalPlayer:FindFirstChild("PlayerGui")
	if pGui and pGui:FindFirstChild(guiName) then pGui[guiName]:Destroy() end
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "CeroBossHubUI"
ScreenGui.ResetOnSpawn = false
pcall(function() ScreenGui.Parent = CoreGui end)
if not ScreenGui.Parent then ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui") end

local CircleBtn = Instance.new("TextButton", ScreenGui)
CircleBtn.Size = UDim2.new(0, 44, 0, 44)
CircleBtn.Position = UDim2.new(0.08, 0, 0.22, 0)
CircleBtn.BackgroundColor3 = Color3.fromRGB(22, 24, 28)
CircleBtn.Text = "C"
CircleBtn.TextColor3 = Color3.fromRGB(45, 210, 125)
CircleBtn.Font = Enum.Font.GothamBlack
CircleBtn.TextSize = 18
CircleBtn.Active = true
CircleBtn.Draggable = true
Instance.new("UICorner", CircleBtn).CornerRadius = UDim.new(1, 0)
local CircleStroke = Instance.new("UIStroke", CircleBtn)
CircleStroke.Color = Color3.fromRGB(50, 55, 62)
CircleStroke.Thickness = 2

local MainFrame = Instance.new("Frame", ScreenGui)
MainFrame.Size = UDim2.new(0, 460, 0, 290)
MainFrame.Position = UDim2.new(0.5, -230, 0.5, -145)
MainFrame.BackgroundColor3 = Color3.fromRGB(22, 24, 27)
MainFrame.Active = true
MainFrame.Draggable = true
MainFrame.Visible = true
Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 10)
local MainStroke = Instance.new("UIStroke", MainFrame)
MainStroke.Color = Color3.fromRGB(42, 46, 52)
MainStroke.Thickness = 1.5

local Sidebar = Instance.new("Frame", MainFrame)
Sidebar.Size = UDim2.new(0, 125, 1, -16)
Sidebar.Position = UDim2.new(0, 8, 0, 8)
Sidebar.BackgroundColor3 = Color3.fromRGB(28, 30, 34)
Instance.new("UICorner", Sidebar).CornerRadius = UDim.new(0, 8)

local HubHeader = Instance.new("TextLabel", Sidebar)
HubHeader.Size = UDim2.new(1, 0, 0, 28)
HubHeader.BackgroundTransparency = 1
HubHeader.Text = "BOSS HUB"
HubHeader.TextColor3 = Color3.fromRGB(45, 210, 125)
HubHeader.Font = Enum.Font.GothamBlack
HubHeader.TextSize = 12

local ContentArea = Instance.new("Frame", MainFrame)
ContentArea.Size = UDim2.new(1, -149, 1, -16)
ContentArea.Position = UDim2.new(0, 141, 0, 8)
ContentArea.BackgroundTransparency = 1

local Tabs = {}
local TabButtons = {}

local function createTab(name, order)
	local btn = Instance.new("TextButton", Sidebar)
	btn.Size = UDim2.new(1, -12, 0, 32)
	btn.Position = UDim2.new(0, 6, 0, 32 + ((order - 1) * 38))
	btn.BackgroundColor3 = Color3.fromRGB(34, 37, 42)
	btn.Text = name
	btn.TextColor3 = Color3.fromRGB(185, 190, 198)
	btn.Font = Enum.Font.GothamSemibold
	btn.TextSize = 12
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

	local page = Instance.new("ScrollingFrame", ContentArea)
	page.Size = UDim2.new(1, 0, 1, 0)
	page.BackgroundTransparency = 1
	page.ScrollBarThickness = 3
	page.BorderSizePixel = 0
	page.Visible = (order == 1)

	local layout = Instance.new("UIListLayout", page)
	layout.Padding = UDim.new(0, 7)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		page.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 10)
	end)

	Tabs[name] = page
	TabButtons[name] = btn

	btn.MouseButton1Click:Connect(function()
		for tName, p in pairs(Tabs) do
			p.Visible = (tName == name)
			TabButtons[tName].TextColor3 = (tName == name) and Color3.fromRGB(45, 210, 125) or Color3.fromRGB(185, 190, 198)
			TabButtons[tName].BackgroundColor3 = (tName == name) and Color3.fromRGB(38, 44, 48) or Color3.fromRGB(34, 37, 42)
		end
	end)

	if order == 1 then
		btn.TextColor3 = Color3.fromRGB(45, 210, 125)
		btn.BackgroundColor3 = Color3.fromRGB(38, 44, 48)
	end
	return page
end

local function addToggle(page, labelText, callback)
	local card = Instance.new("TextButton", page)
	card.Size = UDim2.new(1, -6, 0, 36)
	card.BackgroundColor3 = Color3.fromRGB(31, 33, 38)
	card.Text = ""
	card.AutoButtonColor = false
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 7)

	local lbl = Instance.new("TextLabel", card)
	lbl.Size = UDim2.new(1, -40, 1, 0)
	lbl.Position = UDim2.new(0, 12, 0, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = labelText
	lbl.TextColor3 = Color3.fromRGB(220, 224, 230)
	lbl.Font = Enum.Font.GothamSemibold
	lbl.TextSize = 12
	lbl.TextXAlignment = Enum.TextXAlignment.Left

	local dot = Instance.new("Frame", card)
	dot.Size = UDim2.new(0, 12, 0, 12)
	dot.Position = UDim2.new(1, -24, 0.5, -6)
	dot.BackgroundColor3 = Color3.fromRGB(235, 64, 64)
	Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)

	local state = false
	card.MouseButton1Click:Connect(function()
		state = not state
		dot.BackgroundColor3 = state and Color3.fromRGB(45, 215, 115) or Color3.fromRGB(235, 64, 64)
		callback(state)
	end)
end

local function addButton(page, initialText, onClick)
	local card = Instance.new("TextButton", page)
	card.Size = UDim2.new(1, -6, 0, 36)
	card.BackgroundColor3 = Color3.fromRGB(31, 33, 38)
	card.Text = "  " .. initialText
	card.TextColor3 = Color3.fromRGB(220, 224, 230)
	card.Font = Enum.Font.GothamSemibold
	card.TextSize = 12
	card.TextXAlignment = Enum.TextXAlignment.Left
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 7)

	card.MouseButton1Click:Connect(function()
		onClick(card)
	end)
	return card
end

local function addSlider(page, text, minVal, maxVal, defaultVal, callback)
	local card = Instance.new("Frame", page)
	card.Size = UDim2.new(1, -6, 0, 52)
	card.BackgroundColor3 = Color3.fromRGB(31, 33, 38)
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 7)

	local lbl = Instance.new("TextLabel", card)
	lbl.Size = UDim2.new(1, -75, 0, 22)
	lbl.Position = UDim2.new(0, 12, 0, 4)
	lbl.BackgroundTransparency = 1
	lbl.Text = text
	lbl.TextColor3 = Color3.fromRGB(220, 224, 230)
	lbl.Font = Enum.Font.GothamSemibold
	lbl.TextSize = 12
	lbl.TextXAlignment = Enum.TextXAlignment.Left

	local badge = Instance.new("TextLabel", card)
	badge.Size = UDim2.new(0, 48, 0, 20)
	badge.Position = UDim2.new(1, -60, 0, 5)
	badge.BackgroundColor3 = Color3.fromRGB(20, 22, 25)
	badge.Text = tostring(defaultVal)
	badge.TextColor3 = Color3.fromRGB(220, 224, 230)
	badge.Font = Enum.Font.GothamBold
	badge.TextSize = 11
	Instance.new("UICorner", badge).CornerRadius = UDim.new(0, 5)

	local track = Instance.new("TextButton", card)
	track.Size = UDim2.new(1, -24, 0, 8)
	track.Position = UDim2.new(0, 12, 0, 34)
	track.BackgroundColor3 = Color3.fromRGB(20, 22, 25)
	track.Text = ""
	track.AutoButtonColor = false
	Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)

	local pct = (defaultVal - minVal) / (maxVal - minVal)
	local fill = Instance.new("Frame", track)
	fill.Size = UDim2.new(pct, 0, 1, 0)
	fill.BackgroundColor3 = Color3.fromRGB(45, 215, 115)
	Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

	local dragging = false
	local function update(pos)
		local relX = math.clamp((pos.X - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
		fill.Size = UDim2.new(relX, 0, 1, 0)
		local val = math.floor(minVal + (maxVal - minVal) * relX)
		badge.Text = tostring(val)
		callback(val)
	end

	track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			MainFrame.Draggable = false
			page.ScrollingEnabled = false
			update(input.Position)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			update(input.Position)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
			MainFrame.Draggable = true
			page.ScrollingEnabled = true
		end
	end)
end
local FarmTab = createTab("Boss Farm", 1)
local CombatTab = createTab("Combat", 2)
local AimTab = createTab("Aimbot", 3)
local SettingsTab = createTab("Offsets", 4)

-- // 1. BOSS FARM TAB // --
addButton(FarmTab, "Target Boss: " .. Settings.TargetName .. " (1/" .. #BossList .. ")", function(btn)
	Settings.TargetIndex = (Settings.TargetIndex % #BossList) + 1
	Settings.TargetName = BossList[Settings.TargetIndex]
	btn.Text = "  Target Boss: " .. Settings.TargetName .. " (" .. Settings.TargetIndex .. "/" .. #BossList .. ")"
end)

addToggle(FarmTab, "Orbit Boss", function(v) Settings.OrbitEnabled = v end)
addToggle(FarmTab, "TP Lock Boss", function(v) Settings.TPEnabled = v end)
addToggle(FarmTab, "Auto Ready (Dungeon)", function(v) Settings.AutoReadyEnabled = v end)

local tpIdx = 1
addButton(FarmTab, "TP Method: " .. Settings.TPMethod, function(btn)
	tpIdx = (tpIdx % #TPMethods) + 1
	Settings.TPMethod = TPMethods[tpIdx]
	btn.Text = "  TP Method: " .. Settings.TPMethod
end)

-- // 2. COMBAT TAB // --
addToggle(CombatTab, "Auto Equip + M1", function(v) Settings.AutoM1Enabled = v end)
addToggle(CombatTab, "Auto Utility (ID 26)", function(v) Settings.AutoUtilityEnabled = v end)
addToggle(CombatTab, "AutoCast (Melee)", function(v) Settings.AutoCastEnabled = v end)

local function getWeapons()
	local tools = {}
	local char = LocalPlayer.Character
	local bp = LocalPlayer:FindFirstChild("Backpack")
	if char then
		for _, v in ipairs(char:GetChildren()) do
			if v:IsA("Tool") and not table.find(tools, v.Name) then table.insert(tools, v.Name) end
		end
	end
	if bp then
		for _, v in ipairs(bp:GetChildren()) do
			if v:IsA("Tool") and not table.find(tools, v.Name) then table.insert(tools, v.Name) end
		end
	end
	return tools
end

local weaponIdx = 0
addButton(CombatTab, "Weapon: Tap to Pick", function(btn)
	local list = getWeapons()
	if #list == 0 then
		Settings.SelectedWeapon = "None"
		btn.Text = "  Weapon: No Tools Found"
		return
	end
	weaponIdx = (weaponIdx % #list) + 1
	Settings.SelectedWeapon = list[weaponIdx]
	btn.Text = "  Weapon: " .. Settings.SelectedWeapon
end)

-- // 3. AIMBOT TAB // --
addToggle(AimTab, "Aimbot Lock", function(v) Settings.AimbotEnabled = v end)
addSlider(AimTab, "Smoothness (100 = Snap)", 5, 100, 100, function(v)
	Settings.Smoothness = v / 100
end)

-- // 4. OFFSETS TAB // --
addSlider(SettingsTab, "TP Distance", 0, 500, Settings.TPDistance, function(v) Settings.TPDistance = v end)
addSlider(SettingsTab, "Orbit Radius", 5, 200, Settings.Radius, function(v) Settings.Radius = v end)
addSlider(SettingsTab, "Orbit Speed", 1, 15, Settings.Speed, function(v) Settings.Speed = v end)
addSlider(SettingsTab, "Orbit Height", -50, 150, Settings.Height, function(v) Settings.Height = v end)

CircleBtn.MouseButton1Click:Connect(function()
	MainFrame.Visible = not MainFrame.Visible
end)
local angle = 0
local lastUtilityFire = 0
local lastCastFire = 0
local lastReadyFire = 0

RunService.Heartbeat:Connect(function(dt)
	local char = LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local _, targetRoot, _, targetAlive = getTargetData()
	local netReq = getNetworkRequest()

	-- 1. Orbit or TP Lock
	if Settings.OrbitEnabled and root and targetAlive then
		angle = angle + (Settings.Speed * dt)
		local offsetX = math.cos(angle) * Settings.Radius
		local offsetZ = math.sin(angle) * Settings.Radius
		local orbitPos = targetRoot.Position + Vector3.new(offsetX, Settings.Height, offsetZ)
		local lookTarget = Vector3.new(targetRoot.Position.X, orbitPos.Y, targetRoot.Position.Z)
		root.CFrame = CFrame.lookAt(orbitPos, lookTarget)
		root.AssemblyLinearVelocity = Vector3.zero
	elseif Settings.TPEnabled and root and targetAlive then
		local goalCFrame = getTPOffsetCFrame(targetRoot)
		root.CFrame = CFrame.lookAt(goalCFrame.Position, targetRoot.Position)
		root.AssemblyLinearVelocity = Vector3.zero
	end

	-- 2. Specific Weapon Auto-Equip + Auto-M1
	if Settings.AutoM1Enabled and char and hum and Settings.SelectedWeapon ~= "None" then
		local equippedTool = char:FindFirstChild(Settings.SelectedWeapon)
		if not equippedTool then
			local bp = LocalPlayer:FindFirstChild("Backpack")
			local bpTool = bp and bp:FindFirstChild(Settings.SelectedWeapon)
			if bpTool and bpTool:IsA("Tool") then
				hum:EquipTool(bpTool)
				equippedTool = bpTool
			end
		end
		if equippedTool and equippedTool:IsA("Tool") then
			equippedTool:Activate()
		end
	end

	local now = os.clock()

	-- 3. Auto Utility
	if Settings.AutoUtilityEnabled and netReq and (now - lastUtilityFire) >= Settings.UtilityCooldown then
		lastUtilityFire = now
		pcall(function() netReq:FireServer(26) end)
	end

	-- 4. AutoCast
	if Settings.AutoCastEnabled and netReq and (now - lastCastFire) >= Settings.CastCooldown then
		lastCastFire = now
		pcall(function() netReq:FireServer(7, "Melee", 2) end)
	end

	-- 5. Auto Ready
	if Settings.AutoReadyEnabled and (now - lastReadyFire) >= Settings.ReadyCooldown then
		lastReadyFire = now
		triggerRefightVote()
	end
end)

RunService.RenderStepped:Connect(function()
	if not Settings.AimbotEnabled then return end

	local target, aimPart, hum, alive = getTargetData()
	if target and target:IsA("Model") then
		aimPart = target:FindFirstChild(Settings.AimPart) or aimPart
	end

	if aimPart and alive and (hum == nil or hum.Health > 0) then
		local goalCFrame = CFrame.lookAt(Camera.CFrame.Position, aimPart.Position)
		Camera.CFrame = Camera.CFrame:Lerp(goalCFrame, Settings.Smoothness)
	end
end)
