--[[
    ╔════════════════════════════════════════════╗
    ║            EVADE EVENT  •  v2.0            ║
    ║              Credit: ZKhang                ║
    ╚════════════════════════════════════════════╝

    Tính năng:
      • Thu thập vật phẩm (Collect Items)
      • Tránh Nextbot (Avoid Nextbot)
      • Chống AFK (Anti-AFK)
      • Tự động vào trận (Auto Play)
      • Tự động lưu / khôi phục cài đặt
]]

--========================================================
-- SERVICES
--========================================================

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local VirtualUser = game:GetService("VirtualUser")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

-- Phiên bản chạy hiện tại (chống chạy trùng khi load lại script)
local SESSION = os.clock() + math.random()
if type(getgenv) == "function" then
	pcall(function()
		getgenv().ZKhangEvadeSession = SESSION
	end)
end

local function isActiveSession()
	if type(getgenv) ~= "function" then
		return true
	end
	local ok, current = pcall(function()
		return getgenv().ZKhangEvadeSession
	end)
	if ok and current ~= nil then
		return current == SESSION
	end
	return true
end

--========================================================
-- CONFIG
--========================================================

local CONFIG_KEY = "ZKhangEvadeEvent"
local CONFIG_FILE = "ZKhang_EvadeEvent.txt"

local Defaults = {
	CollectItems = false,
	AvoidNextbot = false,
	AutoPlay = false,
	AntiAFK = true,
}

local Config = {}
for key, value in pairs(Defaults) do
	Config[key] = value
end

local function copyConfig()
	local out = {}
	for key, value in pairs(Config) do
		out[key] = value
	end
	return out
end

local function loadConfig()
	local loaded = false

	local ok, data = pcall(function()
		if type(isfile) == "function" and type(readfile) == "function" and isfile(CONFIG_FILE) then
			return readfile(CONFIG_FILE)
		end
		return nil
	end)

	if ok and type(data) == "string" and #data > 0 then
		for key, value in string.gmatch(data, "([%w_]+)=([^;]+)") do
			if Config[key] ~= nil then
				if value == "true" then
					Config[key] = true
				elseif value == "false" then
					Config[key] = false
				end
			end
		end
		loaded = true
	end

	if not loaded and type(getgenv) == "function" then
		pcall(function()
			local memory = getgenv()[CONFIG_KEY]
			if type(memory) == "table" then
				for key, value in pairs(Defaults) do
					if type(memory[key]) == "boolean" then
						Config[key] = memory[key]
					end
				end
				loaded = true
			end
		end)
	end

	return loaded
end

local function saveConfig()
	local parts = {}
	for key, value in pairs(Config) do
		parts[#parts + 1] = tostring(key) .. "=" .. tostring(value)
	end
	table.sort(parts)
	local data = table.concat(parts, ";")

	pcall(function()
		if type(writefile) == "function" then
			writefile(CONFIG_FILE, data)
		end
	end)

	if type(getgenv) == "function" then
		pcall(function()
			getgenv()[CONFIG_KEY] = copyConfig()
		end)
	end
end

--========================================================
-- COMMON HELPERS
--========================================================

local function getCharacter()
	local character = LocalPlayer.Character
	if not character then
		return nil
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid then
		return nil
	end
	return character, root, humanoid
end

local function getTicketsFolder()
	local container = Workspace:FindFirstChild("Game")
	if container then
		local effects = container:FindFirstChild("Effects")
		if effects then
			local tickets = effects:FindFirstChild("Tickets")
			if tickets then
				return tickets
			end
		end
	end

	local effects = Workspace:FindFirstChild("Effects")
	if effects then
		local tickets = effects:FindFirstChild("Tickets")
		if tickets then
			return tickets
		end
	end

	return Workspace:FindFirstChild("Tickets")
end

local function getBotsFolder()
	local container = Workspace:FindFirstChild("Game")
	if container then
		local folder = container:FindFirstChild("Players")
		if folder then
			return folder
		end
	end
	return Workspace:FindFirstChild("Players")
end

local function getPartOf(object)
	if not object then
		return nil
	end
	if object:IsA("BasePart") then
		return object
	end
	if object:IsA("Model") then
		return object.PrimaryPart or object:FindFirstChildWhichIsA("BasePart")
	end
	return nil
end

local function isNextbot(model)
	if not model or not model:IsA("Model") then
		return false
	end
	if Players:FindFirstChild(model.Name) then
		return false
	end

	local team = model:GetAttribute("Team")
	if team == "Nextbot" then
		return true
	end
	if team == "PlayerTeam" then
		return false
	end

	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return false
	end
	return true
end

--========================================================
-- ANTI-AFK
--========================================================

local function setupAntiAFK()
	pcall(function()
		LocalPlayer.Idled:Connect(function()
			if not Config.AntiAFK then
				return
			end
			VirtualUser:CaptureController()
			VirtualUser:ClickButton2(Vector2.new())
		end)
	end)

	task.spawn(function()
		while isActiveSession() do
			task.wait(14)
			if Config.AntiAFK then
				local _, _, humanoid = getCharacter()
				if humanoid then
					pcall(function()
						humanoid.Jump = true
					end)
				end
			end
		end
	end)
end

--========================================================
-- COLLECT ITEMS
--========================================================

local collectingBusy = false

local function collectOneRound()
	if collectingBusy or not Config.CollectItems then
		return
	end

	local folder = getTicketsFolder()
	if not folder then
		return
	end

	local _, root = getCharacter()
	if not root then
		return
	end

	collectingBusy = true

	local children = folder:GetChildren()
	for _, item in ipairs(children) do
		if not Config.CollectItems then
			break
		end
		if item.Parent == folder then
			local target = getPartOf(item)
			if target then
				local position = target.Position - Vector3.new(0, 6.5, 0)
				pcall(function()
					root.CFrame = CFrame.new(position)
				end)
				task.wait(0.08)
			end
		end
	end

	collectingBusy = false
end

local function startCollectLoop()
	task.spawn(function()
		while isActiveSession() do
			task.wait(0.12)
			if Config.CollectItems then
				pcall(collectOneRound)
			end
		end
	end)
end

--========================================================
-- AVOID NEXTBOT
--========================================================

local AVOID_DISTANCE = 60
local ESCAPE_HOLD = 4
local SAFE_POSITION = Vector3.new(0, 500, 0)

local escaping = false
local returnPosition = nil
local safePlatform = nil

local function ensureSafePlatform()
	if safePlatform and safePlatform.Parent then
		return
	end
	local part = Instance.new("Part")
	part.Name = "ZKhang_SafePlatform"
	part.Size = Vector3.new(80, 1, 80)
	part.Anchored = true
	part.CanCollide = true
	part.Transparency = 1
	part.CFrame = CFrame.new(SAFE_POSITION)
	part.Parent = Workspace
	safePlatform = part
end

local function findNearestNextbot()
	local folder = getBotsFolder()
	if not folder then
		return nil
	end

	local _, root = getCharacter()
	if not root then
		return nil
	end

	local nearest = nil
	local nearestDistance = math.huge

	for _, model in ipairs(folder:GetChildren()) do
		if isNextbot(model) then
			local part = getPartOf(model)
			if part then
				local distance = (part.Position - root.Position).Magnitude
				if distance < nearestDistance then
					nearestDistance = distance
					nearest = model
				end
			end
		end
	end

	return nearest, nearestDistance
end

local function escapeFromNextbot()
	if escaping then
		return
	end

	local _, root = getCharacter()
	if not root then
		return
	end

	escaping = true
	returnPosition = root.Position
	ensureSafePlatform()

	pcall(function()
		root.CFrame = CFrame.new(SAFE_POSITION + Vector3.new(0, 6, 0))
	end)

	task.delay(ESCAPE_HOLD, function()
		if Config.AvoidNextbot then
			local _, currentRoot = getCharacter()
			if currentRoot and returnPosition then
				pcall(function()
					currentRoot.CFrame = CFrame.new(returnPosition)
				end)
			end
		end
		escaping = false
	end)
end

local function startAvoidLoop()
	local timer = 0

	RunService.Heartbeat:Connect(function(delta)
		if not isActiveSession() then
			return
		end
		timer = timer + delta
		if timer < 0.25 then
			return
		end
		timer = 0

		if not Config.AvoidNextbot or escaping then
			return
		end

		local ok, nearest, distance = pcall(findNearestNextbot)
		if ok and nearest and distance and distance <= AVOID_DISTANCE then
			pcall(escapeFromNextbot)
		end
	end)
end

--========================================================
-- AUTO PLAY
--========================================================

local function findPlayButton()
	local gui = LocalPlayer:FindFirstChild("PlayerGui")
	if not gui then
		return nil
	end

	for _, object in ipairs(gui:GetDescendants()) do
		if object:IsA("GuiButton") then
			local text = (tostring(object.Name) .. " " .. tostring(object.Text or "")):lower()
			if text:find("play") or text:find("chơi") or text:find("join") then
				return object
			end
		end
	end

	return nil
end

local function fireGuiButton(button)
	if not button then
		return false
	end

	if type(firesignal) == "function" then
		local ok = pcall(function()
			firesignal(button.MouseButton1Click)
		end)
		if ok then
			return true
		end
	end

	if type(getconnections) == "function" then
		local ok = pcall(function()
			local connections = getconnections(button.MouseButton1Click)
			for _, connection in ipairs(connections) do
				local handler = connection.Function or connection.f
				if handler then
					pcall(handler)
				end
			end
		end)
		if ok then
			return true
		end
	end

	return false
end

local function requestPlayMode()
	local ok = pcall(function()
		local events = ReplicatedStorage:FindFirstChild("Events")
		local playerEvents = events and events:FindFirstChild("Player")
		local remote = playerEvents and playerEvents:FindFirstChild("ChangePlayerMode")
		if remote and remote:IsA("RemoteEvent") then
			remote:FireServer(true)
		end
	end)
	return ok
end

local function isPlayerAliveInRound()
	local character, _, humanoid = getCharacter()
	if not character or not humanoid then
		return false
	end
	if humanoid.Health <= 0 then
		return false
	end

	local downed = false
	pcall(function()
		downed = character:GetAttribute("Downed") == true or character:GetAttribute("downed") == true
	end)

	return not downed
end

local function startAutoPlayLoop()
	task.spawn(function()
		while isActiveSession() do
			task.wait(2)
			if Config.AutoPlay then
				local button = nil
				pcall(function()
					button = findPlayButton()
				end)

				local fired = false
				if button then
					fired = fireGuiButton(button)
				end

				if not fired then
					local ok, alive = pcall(isPlayerAliveInRound)
					if not (ok and alive) then
						requestPlayMode()
					end
				end
			end
		end
	end)
end

--========================================================
-- UI
--========================================================

local oldGui = PlayerGui:FindFirstChild("ZKhangEvadeUI")
if oldGui then
	oldGui:Destroy()
end

local ACCENT = Color3.fromRGB(124, 92, 255)
local ACCENT_2 = Color3.fromRGB(0, 196, 255)
local CARD_OFF = Color3.fromRGB(26, 26, 40)
local CARD_ON = Color3.fromRGB(34, 30, 62)
local SWITCH_OFF = Color3.fromRGB(48, 48, 66)
local TEXT_MAIN = Color3.fromRGB(240, 240, 250)
local TEXT_DIM = Color3.fromRGB(150, 150, 175)

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "ZKhangEvadeUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.DisplayOrder = 999999
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

pcall(function()
	if type(gethui) == "function" then
		ScreenGui.Parent = gethui()
	elseif type(syn) == "table" and type(syn.protect_gui) == "function" then
		ScreenGui.Parent = game:GetService("CoreGui")
		syn.protect_gui(ScreenGui)
	else
		ScreenGui.Parent = PlayerGui
	end
end)

if not ScreenGui.Parent then
	ScreenGui.Parent = PlayerGui
end

local function tween(object, properties, duration, style, direction)
	pcall(function()
		local info = TweenInfo.new(duration or 0.18, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out)
		local animation = TweenService:Create(object, info, properties)
		animation:Play()
	end)
end

--========================================================
-- MAIN WINDOW
--========================================================

local Main = Instance.new("Frame")
Main.Name = "Main"
Main.Size = UDim2.new(0, 380, 0, 470)
Main.Position = UDim2.new(0.5, -190, 0.5, -235)
Main.BackgroundColor3 = Color3.fromRGB(14, 14, 22)
Main.BackgroundTransparency = 0.04
Main.BorderSizePixel = 0
Main.ClipsDescendants = true

Main.Parent = ScreenGui

local MainCorner = Instance.new("UICorner")
MainCorner.CornerRadius = UDim.new(0, 18)
MainCorner.Parent = Main

local MainStroke = Instance.new("UIStroke")
MainStroke.Color = Color3.fromRGB(124, 92, 255)
MainStroke.Transparency = 0.55
MainStroke.Thickness = 1.4
MainStroke.Parent = Main

--========================================================
-- HEADER
--========================================================

local Header = Instance.new("Frame")
Header.Name = "Header"
Header.Size = UDim2.new(1, 0, 0, 68)
Header.BackgroundColor3 = Color3.fromRGB(19, 19, 30)
Header.BackgroundTransparency = 0.15
Header.BorderSizePixel = 0
Header.Parent = Main

local HeaderGradient = Instance.new("UIGradient")
HeaderGradient.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(124, 92, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(30, 30, 48)),
})
HeaderGradient.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.75),
	NumberSequenceKeypoint.new(1, 1),
})
HeaderGradient.Rotation = 0
HeaderGradient.Parent = Header

local LogoBadge = Instance.new("Frame")
LogoBadge.Name = "LogoBadge"
LogoBadge.Size = UDim2.new(0, 38, 0, 38)
LogoBadge.Position = UDim2.new(0, 16, 0, 15)
LogoBadge.BackgroundColor3 = ACCENT
LogoBadge.BorderSizePixel = 0
LogoBadge.Parent = Header

local LogoCorner = Instance.new("UICorner")
LogoCorner.CornerRadius = UDim.new(0, 11)
LogoCorner.Parent = LogoBadge

local LogoText = Instance.new("TextLabel")
LogoText.Size = UDim2.new(1, 0, 1, 0)
LogoText.BackgroundTransparency = 1
LogoText.Text = "ZK"
LogoText.TextColor3 = Color3.fromRGB(255, 255, 255)
LogoText.TextSize = 17
LogoText.Font = Enum.Font.GothamBlack
LogoText.Parent = LogoBadge

local TitleLabel = Instance.new("TextLabel")
TitleLabel.Name = "Title"
TitleLabel.Size = UDim2.new(0, 220, 0, 24)
TitleLabel.Position = UDim2.new(0, 66, 0, 13)
TitleLabel.BackgroundTransparency = 1
TitleLabel.Text = "EVADE EVENT"
TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
TitleLabel.TextColor3 = TEXT_MAIN
TitleLabel.TextSize = 18
TitleLabel.Font = Enum.Font.GothamBold
TitleLabel.Parent = Header

local SubTitle = Instance.new("TextLabel")
SubTitle.Name = "SubTitle"
SubTitle.Size = UDim2.new(0, 220, 0, 18)
SubTitle.Position = UDim2.new(0, 66, 0, 36)
SubTitle.BackgroundTransparency = 1
SubTitle.Text = "v2.0  •  Credit: ZKhang"
SubTitle.TextXAlignment = Enum.TextXAlignment.Left
SubTitle.TextColor3 = TEXT_DIM
SubTitle.TextSize = 12
SubTitle.Font = Enum.Font.GothamMedium
SubTitle.Parent = Header

local MinimizeBtn = Instance.new("TextButton")
MinimizeBtn.Name = "Minimize"
MinimizeBtn.Size = UDim2.new(0, 28, 0, 28)
MinimizeBtn.Position = UDim2.new(1, -38, 0, 20)
MinimizeBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 58)
MinimizeBtn.BorderSizePixel = 0
MinimizeBtn.Text = "−"
MinimizeBtn.TextColor3 = TEXT_MAIN
MinimizeBtn.TextSize = 18
MinimizeBtn.Font = Enum.Font.GothamBold
MinimizeBtn.Parent = Header

local MinimizeCorner = Instance.new("UICorner")
MinimizeCorner.CornerRadius = UDim.new(0, 8)
MinimizeCorner.Parent = MinimizeBtn

--========================================================
-- OPTIONS LIST
--========================================================

local OptionsFrame = Instance.new("ScrollingFrame")
OptionsFrame.Name = "Options"
OptionsFrame.Size = UDim2.new(1, -24, 1, -142)
OptionsFrame.Position = UDim2.new(0, 12, 0, 76)
OptionsFrame.BackgroundTransparency = 1
OptionsFrame.BorderSizePixel = 0
OptionsFrame.ScrollBarThickness = 3
OptionsFrame.ScrollBarImageColor3 = ACCENT
OptionsFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
OptionsFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
OptionsFrame.Parent = Main

local OptionsLayout = Instance.new("UIListLayout")
OptionsLayout.FillDirection = Enum.FillDirection.Vertical
OptionsLayout.SortOrder = Enum.SortOrder.LayoutOrder
OptionsLayout.Padding = UDim.new(0, 10)
OptionsLayout.Parent = OptionsFrame

local OptionsPadding = Instance.new("UIPadding")
OptionsPadding.PaddingLeft = UDim.new(0, 2)
OptionsPadding.PaddingRight = UDim.new(0, 2)
OptionsPadding.PaddingTop = UDim.new(0, 2)
OptionsPadding.PaddingBottom = UDim.new(0, 8)
OptionsPadding.Parent = OptionsFrame

local ToggleWidgets = {}
local StatusLabel

local function updateStatus()
	local enabled = 0
	local total = 0
	for _, key in ipairs({ "CollectItems", "AvoidNextbot", "AutoPlay", "AntiAFK" }) do
		total = total + 1
		if Config[key] then
			enabled = enabled + 1
		end
	end
	if StatusLabel then
		StatusLabel.Text = string.format("Đang bật: %d/%d tính năng", enabled, total)
	end
end

local function addToggle(key, title, description)
	local Card = Instance.new("Frame")
	Card.Name = key
	Card.Size = UDim2.new(1, -6, 0, 64)
	Card.BackgroundColor3 = CARD_OFF
	Card.BorderSizePixel = 0
	Card.Parent = OptionsFrame

	local CardCorner = Instance.new("UICorner")
	CardCorner.CornerRadius = UDim.new(0, 12)
	CardCorner.Parent = Card

	local CardStroke = Instance.new("UIStroke")
	CardStroke.Color = Color3.fromRGB(60, 60, 90)
	CardStroke.Transparency = 0.7
	CardStroke.Thickness = 1
	CardStroke.Parent = Card

	local CardButton = Instance.new("TextButton")
	CardButton.Size = UDim2.new(1, 0, 1, 0)
	CardButton.BackgroundTransparency = 1
	CardButton.Text = ""
	CardButton.Parent = Card

	local Label = Instance.new("TextLabel")
	Label.Size = UDim2.new(1, -80, 0, 22)
	Label.Position = UDim2.new(0, 16, 0, 11)
	Label.BackgroundTransparency = 1
	Label.Text = title
	Label.TextXAlignment = Enum.TextXAlignment.Left
	Label.TextColor3 = TEXT_MAIN
	Label.TextSize = 14
	Label.Font = Enum.Font.GothamBold
	Label.Parent = Card

	local Desc = Instance.new("TextLabel")
	Desc.Size = UDim2.new(1, -80, 0, 16)
	Desc.Position = UDim2.new(0, 16, 0, 34)
	Desc.BackgroundTransparency = 1
	Desc.Text = description
	Desc.TextXAlignment = Enum.TextXAlignment.Left
	Desc.TextColor3 = TEXT_DIM
	Desc.TextSize = 11
	Desc.Font = Enum.Font.GothamMedium
	Desc.Parent = Card

	local Track = Instance.new("Frame")
	Track.Name = "Track"
	Track.Size = UDim2.new(0, 44, 0, 24)
	Track.Position = UDim2.new(1, -60, 0.5, -12)
	Track.BackgroundColor3 = SWITCH_OFF
	Track.BorderSizePixel = 0
	Track.Parent = Card

	local TrackCorner = Instance.new("UICorner")
	TrackCorner.CornerRadius = UDim.new(1, 0)
	TrackCorner.Parent = Track

	local Knob = Instance.new("Frame")
	Knob.Name = "Knob"
	Knob.Size = UDim2.new(0, 18, 0, 18)
	Knob.Position = UDim2.new(0, 3, 0.5, -9)
	Knob.BackgroundColor3 = Color3.fromRGB(230, 230, 240)
	Knob.BorderSizePixel = 0
	Knob.Parent = Track

	local KnobCorner = Instance.new("UICorner")
	KnobCorner.CornerRadius = UDim.new(1, 0)
	KnobCorner.Parent = Knob

	local function render(state, animate)
		if animate then
			tween(Track, { BackgroundColor3 = state and ACCENT or SWITCH_OFF }, 0.2)
			tween(Knob, { Position = state and UDim2.new(1, -21, 0.5, -9) or UDim2.new(0, 3, 0.5, -9) }, 0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			tween(Card, { BackgroundColor3 = state and CARD_ON or CARD_OFF }, 0.2)
		else
			Track.BackgroundColor3 = state and ACCENT or SWITCH_OFF
			Knob.Position = state and UDim2.new(1, -21, 0.5, -9) or UDim2.new(0, 3, 0.5, -9)
			Card.BackgroundColor3 = state and CARD_ON or CARD_OFF
		end
		CardStroke.Transparency = state and 0.2 or 0.7
	end

	local function setState(state, silent)
		Config[key] = state
		render(state, true)
		if not silent then
			saveConfig()
		end
		updateStatus()
	end

	CardButton.MouseEnter:Connect(function()
		if not Config[key] then
			tween(Card, { BackgroundColor3 = Color3.fromRGB(33, 33, 52) }, 0.15)
		end
	end)

	CardButton.MouseLeave:Connect(function()
		if not Config[key] then
			tween(Card, { BackgroundColor3 = CARD_OFF }, 0.15)
		end
	end)

	CardButton.MouseButton1Click:Connect(function()
		setState(not Config[key])
	end)

	ToggleWidgets[key] = {
		card = Card,
		setState = setState,
		render = render,
	}

	render(Config[key], false)
	return Card
end

--========================================================
-- FOOTER
--========================================================

local Footer = Instance.new("Frame")
Footer.Name = "Footer"
Footer.Size = UDim2.new(1, 0, 0, 38)
Footer.Position = UDim2.new(0, 0, 1, -44)
Footer.BackgroundTransparency = 1
Footer.Parent = Main

local StatusDot = Instance.new("Frame")
StatusDot.Size = UDim2.new(0, 8, 0, 8)
StatusDot.Position = UDim2.new(0, 18, 0, 16)
StatusDot.BackgroundColor3 = ACCENT_2
StatusDot.BorderSizePixel = 0
StatusDot.Parent = Footer

local StatusDotCorner = Instance.new("UICorner")
StatusDotCorner.CornerRadius = UDim.new(1, 0)
StatusDotCorner.Parent = StatusDot

StatusLabel = Instance.new("TextLabel")
StatusLabel.Name = "Status"
StatusLabel.Size = UDim2.new(0, 220, 0, 18)
StatusLabel.Position = UDim2.new(0, 32, 0, 11)
StatusLabel.BackgroundTransparency = 1
StatusLabel.Text = "Đang bật: 0/4 tính năng"
StatusLabel.TextXAlignment = Enum.TextXAlignment.Left
StatusLabel.TextColor3 = TEXT_DIM
StatusLabel.TextSize = 12
StatusLabel.Font = Enum.Font.GothamMedium
StatusLabel.Parent = Footer

local KeyHint = Instance.new("TextLabel")
KeyHint.Size = UDim2.new(0, 80, 0, 18)
KeyHint.Position = UDim2.new(1, -90, 0, 11)
KeyHint.BackgroundTransparency = 1
KeyHint.Text = "RightShift"
KeyHint.TextXAlignment = Enum.TextXAlignment.Right
KeyHint.TextColor3 = TEXT_DIM
KeyHint.TextSize = 11
KeyHint.Font = Enum.Font.GothamMedium
KeyHint.Parent = Footer

--========================================================
-- DRAG & KEYBIND
--========================================================

local dragging = false
local dragStart = nil
local startPosition = nil

Header.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dragStart = input.Position
		startPosition = Main.Position

		input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				dragging = false
			end
		end)
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		local delta = input.Position - dragStart
		Main.Position = UDim2.new(
			startPosition.X.Scale,
			startPosition.X.Offset + delta.X,
			startPosition.Y.Scale,
			startPosition.Y.Offset + delta.Y
		)
	end
end)

local minimized = false
MinimizeBtn.MouseButton1Click:Connect(function()
	minimized = not minimized
	if minimized then
		OptionsFrame.Visible = false
		Footer.Visible = false
		tween(Main, { Size = UDim2.new(0, 380, 0, 68) }, 0.22)
		MinimizeBtn.Text = "+"
	else
		tween(Main, { Size = UDim2.new(0, 380, 0, 470) }, 0.22)
		OptionsFrame.Visible = true
		Footer.Visible = true
		MinimizeBtn.Text = "−"
	end
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.RightShift then
		Main.Visible = not Main.Visible
	end
end)

--========================================================
-- INIT
--========================================================

local loaded = loadConfig()

addToggle("CollectItems", "Thu thập vật phẩm", "Tự động nhặt vật phẩm quanh bản đồ")
addToggle("AvoidNextbot", "Tránh Nextbot", "Dịch chuyển ra nơi an toàn khi Nextbot tới gần")
addToggle("AutoPlay", "Tự động vào trận", "Tự bấm Play để vào trận khi đang chờ")
addToggle("AntiAFK", "Chống AFK", "Không bị đá khi treo máy")

for key, widget in pairs(ToggleWidgets) do
	widget.setState(Config[key], true)
end
updateStatus()

task.spawn(function()
	while isActiveSession() do
		tween(StatusDot, { BackgroundTransparency = 0.55 }, 0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		task.wait(1)
		tween(StatusDot, { BackgroundTransparency = 0 }, 0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		task.wait(1)
	end
end)

setupAntiAFK()
startCollectLoop()
startAvoidLoop()
startAutoPlayLoop()

print("[Evade Event v2.0] Đã tải xong • Credit: ZKhang" .. (loaded and " • Đã khôi phục cài đặt" or ""))
