local genv = (getgenv and getgenv()) or _G
local cloneref = cloneref or function(o) return o end
local function svc(name) return cloneref(game:GetService(name)) end

local Players = svc("Players")
local UIS = svc("UserInputService")
local TweenService = svc("TweenService")
local RunService = svc("RunService")
local StepSignal = RunService.Heartbeat
pcall(function()
	if RunService.PreSimulation then
		StepSignal = RunService.PreSimulation
	end
end)
local Debris = svc("Debris")
local SoundService = svc("SoundService")
local TextService = svc("TextService")
local HttpService = svc("HttpService")
local ContentProvider = svc("ContentProvider")
local CoreGui
pcall(function() CoreGui = svc("CoreGui") end)

local LocalPlayer = Players.LocalPlayer
while not LocalPlayer do
	task.wait()
	LocalPlayer = Players.LocalPlayer
end

if genv.sideDashUnload then
	pcall(genv.sideDashUnload)
end

local connections = {}
local function track(connection)
	table.insert(connections, connection)
	return connection
end

local function randomName()
	local chars = {}
	for i = 1, 12 do chars[i] = string.char(math.random(97, 122)) end
	return table.concat(chars)
end

local Theme = {
	Slate = Color3.fromRGB(12, 12, 12),
	Ink = Color3.fromRGB(6, 6, 6),
	Steel = Color3.fromRGB(44, 44, 44),
	Silver = Color3.fromRGB(245, 245, 245),
	Mist = Color3.fromRGB(150, 150, 150),
	Aura = Color3.fromRGB(255, 255, 255),
	Deep = Color3.fromRGB(105, 105, 105),
	Ember = Color3.fromRGB(200, 200, 200),
	Alarm = Color3.fromRGB(120, 120, 120),
	Lit = Color3.fromRGB(30, 30, 30),
	ToggleKey = Enum.KeyCode.RightShift,
	Author = "RXMBEST",
}

local function pickFont(name, fallback)
	local ok, value = pcall(function() return Enum.Font[name] end)
	return (ok and value) or fallback
end
local FONT_DISPLAY = pickFont("Michroma", Enum.Font.GothamBold)
local FONT_BODY = pickFont("BuilderSans", Enum.Font.Gotham)
local FONT_MEDIUM = pickFont("BuilderSansMedium", Enum.Font.GothamMedium)
local FONT_BOLD = pickFont("BuilderSansBold", Enum.Font.GothamBold)

local function mountGui(gui)
	pcall(function()
		if syn and syn.protect_gui then syn.protect_gui(gui) end
	end)
	local resolvers = {}
	if typeof(gethui) == "function" then
		table.insert(resolvers, function() return gethui() end)
	end
	if CoreGui then
		table.insert(resolvers, function() return CoreGui end)
	end
	table.insert(resolvers, function() return LocalPlayer:WaitForChild("PlayerGui") end)
	for _, resolve in ipairs(resolvers) do
		local ok = pcall(function() gui.Parent = resolve() end)
		if ok and gui.Parent then return end
	end
end

local function new(class, props, parent)
	local inst = Instance.new(class)
	for key, value in pairs(props) do inst[key] = value end
	if parent then inst.Parent = parent end
	return inst
end

local function round(parent, radius)
	return new("UICorner", {CornerRadius = radius}, parent)
end

local function outline(parent, color, thickness, transparency)
	return new("UIStroke", {
		Color = color,
		Thickness = thickness or 1,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, parent)
end

local function text(parent, props)
	local base = {
		BackgroundTransparency = 1,
		Font = FONT_BODY,
		TextSize = 13,
		TextColor3 = Theme.Silver,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}
	for key, value in pairs(props) do base[key] = value end
	return new("TextLabel", base, parent)
end

local function tween(object, duration, goal, style)
	local t = TweenService:Create(object, TweenInfo.new(duration, style or Enum.EasingStyle.Quint, Enum.EasingDirection.Out), goal)
	t:Play()
	return t
end

local function isPress(input)
	local t = input.UserInputType
	return t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch
end

local function isSamePointer(input, active)
	return input == active
		or (active.UserInputType == Enum.UserInputType.MouseButton1
			and input.UserInputType == Enum.UserInputType.MouseButton1)
end

local function pressFeedback(button, target, pressed, normal)
	button.InputBegan:Connect(function(input)
		if isPress(input) then tween(target, 0.08, {BackgroundTransparency = pressed}) end
	end)
	button.InputEnded:Connect(function(input)
		if isPress(input) then tween(target, 0.18, {BackgroundTransparency = normal}) end
	end)
end

local Fx = {}

function Fx.ripple(host, position, color, strength)
	if not host or not host.Parent then return end
	local abs, size = host.AbsolutePosition, host.AbsoluteSize
	local x = position and math.clamp(position.X - abs.X, 0, size.X) or size.X / 2
	local maxSize = math.max(size.X, size.Y) * 1.5
	local dot = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(x, size.Y / 2),
		Size = UDim2.fromOffset(4, 4),
		BackgroundColor3 = color or Theme.Aura,
		BackgroundTransparency = strength or 0.8,
		BorderSizePixel = 0,
	}, host)
	round(dot, UDim.new(1, 0))
	tween(dot, 0.5, {Size = UDim2.fromOffset(maxSize, maxSize), BackgroundTransparency = 1})
	Debris:AddItem(dot, 0.6)
end

function Fx.hover(button, target, over, out)
	button.MouseEnter:Connect(function() tween(target, 0.15, over) end)
	button.MouseLeave:Connect(function() tween(target, 0.22, out) end)
end

local drag = nil
local function beginDrag(input, move, onEnd)
	drag = {input = input, move = move, onEnd = onEnd}
end

track(UIS.InputChanged:Connect(function(input)
	if not drag then return end
	local t = input.UserInputType
	if t == Enum.UserInputType.MouseMovement or (t == Enum.UserInputType.Touch and input == drag.input) then
		drag.move(input.Position)
	end
end))

track(UIS.InputEnded:Connect(function(input)
	if not drag then return end
	local t = input.UserInputType
	local sameTouch = (t == Enum.UserInputType.Touch and input == drag.input)
	local mouseUp = (t == Enum.UserInputType.MouseButton1 and drag.input.UserInputType == Enum.UserInputType.MouseButton1)
	if sameTouch or mouseUp then
		local finished = drag
		drag = nil
		if finished.onEnd then finished.onEnd() end
	end
end))

local Vol = 1
local SFX = {
	Click = "rbxasset://sounds/button.wav",
	Switch = "rbxasset://sounds/switch.wav",
	Ping = "rbxasset://sounds/electronicpingshort.wav",
}

local function playSfx(id, opts)
	if not id or id == "" or Vol <= 0 then return end
	opts = opts or {}
	local sound = new("Sound", {
		SoundId = id,
		Volume = (opts.Volume or 1) * Vol,
		PlaybackSpeed = opts.Speed or 1,
	})
	sound.Parent = SoundService
	sound.Ended:Connect(function() sound:Destroy() end)
	Debris:AddItem(sound, 6)
	sound:Play()
	return sound
end

local function uiToggleSound(on)
	playSfx(SFX.Switch, {Volume = 0.55, Speed = on and 1.25 or 0.95})
end

local function uiTabSound()
	playSfx(SFX.Click, {Volume = 0.45, Speed = 1.1})
end

local Runtime = {enabled = false, cooldown = false, dashing = false}

local ICONS = {
	target = {{"ring", 12, 12, 17, 2}, {"dot", 12, 12, 6}},
	sliders = {
		{"line", 3, 6, 21, 6, 2}, {"line", 3, 12, 21, 12, 2}, {"line", 3, 18, 21, 18, 2},
		{"dot", 8, 6, 6}, {"dot", 16, 12, 6}, {"dot", 10, 18, 6},
	},
	power = {{"powerring", 12, 13, 16, 2}, {"line", 12, 3.5, 12, 11.5, 2.4}},
	path = {
		{"line", 4, 8, 20, 8, 2.2}, {"line", 20, 8, 15.5, 3.5, 2.2}, {"line", 20, 8, 15.5, 12.5, 2.2},
		{"line", 4, 16, 20, 16, 2.2}, {"line", 4, 16, 8.5, 11.5, 2.2}, {"line", 4, 16, 8.5, 20.5, 2.2},
	},
}

local ICON_IDS = {
	target = "7539983780",
	sliders = "72289477093608",
	power = "",
	path = "",
}

local function iconImage(entry)
	if type(entry) == "table" then
		return iconImage(entry.id), entry.offset, entry.size
	end
	if type(entry) == "number" then
		return "rbxassetid://" .. entry
	end
	if type(entry) == "string" and entry ~= "" then
		if entry:match("^%d+$") then
			return "rbxassetid://" .. entry
		end
		return entry
	end
	return nil
end

local ICON_READY = {}
do
	local pending = 0
	for kind in pairs(ICON_IDS) do
		local imageId, rectOffset, rectSize = iconImage(ICON_IDS[kind])
		if imageId then
			pending = pending + 1
			task.spawn(function()
				local probe = new("ImageLabel", {Size = UDim2.fromOffset(4, 4), BackgroundTransparency = 1})
				local lastStatus = "none"
				local function loadAs(candidate)
					probe.Image = candidate
					local success = false
					pcall(function()
						ContentProvider:PreloadAsync({probe}, function(_, status)
							lastStatus = tostring(status)
							if status == Enum.AssetFetchStatus.Success then
								success = true
							end
						end)
					end)
					if success then return true end
					local waited = 0
					while waited < 1 do
						if probe.IsLoaded then return true end
						waited = waited + 0.1
						task.wait(0.1)
					end
					return false
				end

				local ok = loadAs(imageId)
				local numeric = tonumber(string.match(imageId, "%d+"))
				if not ok and numeric then
					pcall(function()
						local objects = game:GetObjects("rbxassetid://" .. numeric)
						local object = objects and objects[1]
						if object then
							local texture = nil
							if object:IsA("Decal") or object:IsA("Texture") then
								texture = object.Texture
							end
							object:Destroy()
							if texture and texture ~= "" then
								ok = loadAs(texture)
							end
						end
					end)
				end
				if ok then
					ICON_READY[kind] = {id = probe.Image, offset = rectOffset, size = rectSize}
				else
					warn("[Side Dash] icon '" .. kind .. "' failed to load (" .. lastStatus .. "): " .. tostring(imageId))
				end
				probe:Destroy()
				pending = pending - 1
			end)
		end
	end
	local waited = 0
	while pending > 0 and waited < 12 do
		task.wait(0.1)
		waited = waited + 0.1
	end
end

local function makeIcon(kind, parent, size, color)
	local group = new("CanvasGroup", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(size, size),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		GroupColor3 = color or Theme.Silver,
	}, parent)
	local ready = ICON_READY[kind]
	if ready then
		local image = new("ImageLabel", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Image = ready.id,
			ImageColor3 = Color3.new(1, 1, 1),
			ScaleType = Enum.ScaleType.Fit,
		}, group)
		if ready.offset and ready.size then
			image.ImageRectOffset = ready.offset
			image.ImageRectSize = ready.size
		end
		return group
	end
	local unit = size / 24
	local white = Color3.new(1, 1, 1)
	local function snap(v)
		return math.floor(v * unit + 0.5)
	end
	for _, part in ipairs(ICONS[kind] or ICONS.target) do
		local shape = part[1]
		if shape == "line" then
			local x1, y1, x2, y2, th = part[2], part[3], part[4], part[5], part[6] or 2
			local dx, dy = x2 - x1, y2 - y1
			local length = math.sqrt(dx * dx + dy * dy)
			local bar = new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset((x1 + x2) / 2 * unit, (y1 + y2) / 2 * unit),
				Size = UDim2.fromOffset(length * unit, th * unit),
				Rotation = math.deg(math.atan2(dy, dx)),
				BackgroundColor3 = white,
				BorderSizePixel = 0,
			}, group)
			round(bar, UDim.new(1, 0))
		elseif shape == "dot" then
			local d = part[4] * unit
			local dot = new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(part[2] * unit, part[3] * unit),
				Size = UDim2.fromOffset(d, d),
				BackgroundColor3 = white,
				BorderSizePixel = 0,
			}, group)
			round(dot, UDim.new(1, 0))
		elseif shape == "ring" or shape == "powerring" then
			local d = part[4] * unit
			local ring = new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(part[2] * unit, part[3] * unit),
				Size = UDim2.fromOffset(d, d),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
			}, group)
			round(ring, UDim.new(1, 0))
			local stroke = outline(ring, white, math.max(part[5] * unit, 1), 0)
			if shape == "powerring" then
				new("UIGradient", {
					Rotation = 90,
					Transparency = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 1),
						NumberSequenceKeypoint.new(0.14, 1),
						NumberSequenceKeypoint.new(0.1401, 0),
						NumberSequenceKeypoint.new(1, 0),
					}),
				}, stroke)
			end
		end
	end

	return group
end

local CFG_FILE = "SideDash_config.json"
local store = {}
local saveId = 0

pcall(function()
	if type(isfile) == "function" and type(readfile) == "function" and isfile(CFG_FILE) then
		local data = HttpService:JSONDecode(readfile(CFG_FILE))
		if type(data) == "table" then
			store = data
		end
	end
end)

local function saveNow()
	pcall(function()
		if type(writefile) == "function" then
			writefile(CFG_FILE, HttpService:JSONEncode(store))
		end
	end)
end

local function getSetting(key, default)
	if store[key] ~= nil then
		return store[key]
	end
	return default
end

local function setSetting(key, value)
	store[key] = value
	saveId = saveId + 1
	local token = saveId
	task.delay(0.4, function()
		if token == saveId then
			saveNow()
		end
	end)
end

local defs = {
	AutoDash = false,
	AutoSide = "ALTERNATE",
	AutoRange = 15,
	AutoDelay = 2,
	Range = 22,
	Gap = 4,
	Angle = 90,
	Duration = 0.28,
	Cooldown = 1,
	HitAtEnd = true,
	CamSmooth = true,
	CamSmoothDelay = 0,
	CamDuration = 1.5,
}

local limits = {
	AutoRange = {1, 100}, AutoDelay = {0.2, 60}, Range = {1, 100}, Gap = {1, 50},
	Angle = {10, 180}, Duration = {0.05, 3}, Cooldown = {0, 60}, CamSmoothDelay = {0, 10}, CamDuration = {0, 10},
}

local SIDE_MODES = {"ALTERNATE", "LEFT", "RIGHT", "RANDOM"}

local function fixVal(key, value)
	if type(value) ~= type(defs[key]) or value ~= value then
		return defs[key]
	end
	local lim = limits[key]
	if lim then
		return math.clamp(value, lim[1], lim[2])
	end
	if key == "AutoSide" and not table.find(SIDE_MODES, value) then
		return defs[key]
	end
	return value
end

local cfg = {}
for key, default in pairs(defs) do
	local saved = getSetting(key, default)
	cfg[key] = fixVal(key, saved)
end

local function makeBar(session)
	local screenGui = new("ScreenGui", {
		Name = randomName(),
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 997,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	mountGui(screenGui)
	session:onClose(function()
		screenGui:Destroy()
	end)

	local bar = new("Frame", {
		Name = "CooldownBar",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 56),
		Size = UDim2.fromOffset(150, 6),
		BackgroundColor3 = Theme.Ink,
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		Visible = false,
	}, screenGui)
	round(bar, UDim.new(1, 0))
	outline(bar, Theme.Steel, 1, 0.2)
	local fill = new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.Aura,
		BorderSizePixel = 0,
	}, bar)
	round(fill, UDim.new(1, 0))

	local overlay = {}
	function overlay.ShowCooldown(duration)
		bar.Visible = true
		fill.Size = UDim2.fromScale(1, 1)
		TweenService:Create(fill, TweenInfo.new(duration, Enum.EasingStyle.Linear), {Size = UDim2.fromScale(0, 1)}):Play()
	end
	function overlay.HideCooldown()
		bar.Visible = false
	end
	return overlay
end

local SIDE_ANIMS = { ["10480796021"] = 1, ["10480793962"] = -1 }
local SIDE_ANIM_ID = { [1] = "rbxassetid://10480796021", [-1] = "rbxassetid://10480793962" }
local STEP_NAME = "RXM_SideDash_Standalone"

local function startDash(session)
	local overlay = makeBar(session)
	local active = nil
	local lastDash, lastAuto, ignoreUntil = 0, 0, 0
	local nextSide, cdToken = 1, 0

	local function body(model)
		local root = model and model:FindFirstChild("HumanoidRootPart")
		local hum = model and model:FindFirstChildOfClass("Humanoid")
		if root and hum and hum.Health > 0 then
			return root, hum
		end
	end

	local function down(hum)
		local s = hum:GetState()
		return s == Enum.HumanoidStateType.Ragdoll or s == Enum.HumanoidStateType.Physics
	end

	local function findTarget(root, range)
		local look = workspace.CurrentCamera.CFrame.LookVector
		local live = workspace:FindFirstChild("Live")
		local list = live and live:GetChildren() or {}
		if not live then
			for _, p in ipairs(Players:GetPlayers()) do
				list[#list + 1] = p.Character
			end
		end
		local best, bestScore = nil, math.huge
		for _, model in ipairs(list) do
			local part = model ~= LocalPlayer.Character and body(model)
			if part then
				local d = part.Position - root.Position
				local dist = d.Magnitude
				if dist > 0.5 and dist <= range then
					local off = math.acos(math.clamp(look:Dot(d.Unit), -1, 1))
					local score = off * 10 + dist * 0.4
					if off < 1.9 and score < bestScore then
						best, bestScore = part, score
					end
				end
			end
		end
		return best
	end

	local function click(char)
		local remote = char:FindFirstChild("Communicate")
		if not remote then return end
		pcall(function()
			remote:FireServer({ Goal = "LeftClick", Mobile = true })
		end)
		task.delay(0.05, function()
			pcall(function()
				remote:FireServer({ Goal = "LeftClickRelease", Mobile = true })
			end)
		end)
	end

	local function showCooldown(duration)
		cdToken = cdToken + 1
		local token = cdToken
		if duration <= 0 then return end
		Runtime.cooldown = true
		overlay.ShowCooldown(duration)
		task.delay(duration, function()
			if token == cdToken and session.active then
				Runtime.cooldown = false
				overlay.HideCooldown()
			end
		end)
	end

	local isExecuting = false
	local dashStartTime = 0
	local camSmoothConn = nil
	local _wasAttachedByScript = false
	local _prevCamSubject = nil

	local function restoreCam()
		if not _wasAttachedByScript then return end
		_wasAttachedByScript = false
		pcall(function()
			local cam = workspace.CurrentCamera
			local char = LocalPlayer.Character
			local subject = _prevCamSubject
			if not subject or not subject.Parent or subject:IsA("Humanoid") then
				subject = (char and char:FindFirstChildOfClass("Humanoid")) or subject
			end
			cam.CameraType = Enum.CameraType.Custom
			if subject and subject.Parent then cam.CameraSubject = subject end
		end)
	end

	local function updateCamSmooth(isEnabled)
		if camSmoothConn then
			camSmoothConn:Disconnect()
			camSmoothConn = nil
		end
		if not isEnabled then
			restoreCam()
			return
		end

		camSmoothConn = RunService.RenderStepped:Connect(function()
			local char = LocalPlayer.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local cam = workspace.CurrentCamera
			if not root or not hum or not cam then return end

			local elapsed = os.clock() - dashStartTime
			local finish = cfg.CamSmoothDelay + cfg.CamDuration
			if elapsed > finish or down(hum) then isExecuting = false end

			local inSmoothWindow = cfg.CamSmooth and isExecuting and cfg.CamDuration > 0
				and elapsed >= cfg.CamSmoothDelay

			if not inSmoothWindow then
				restoreCam()
				return
			end

			if cam.CameraType == Enum.CameraType.Scriptable then
				_wasAttachedByScript = false
				return
			end

			if not _wasAttachedByScript then
				_prevCamSubject = cam.CameraSubject
				_wasAttachedByScript = true
			end
			pcall(function()
				cam.CameraType = Enum.CameraType.Attach
				cam.CameraSubject = root
			end)
		end)
	end

	local function onDashStart()
		isExecuting = true
		dashStartTime = os.clock()
		updateCamSmooth(cfg.CamSmooth)
	end

	local function onDashEnd()
		isExecuting = false
		updateCamSmooth(cfg.CamSmooth)
	end

	local function stop(arrived)
		local a = active
		if not a then return end
		active = nil
		Runtime.dashing = false
		RunService:UnbindFromRenderStep(STEP_NAME)
		if not arrived then onDashEnd() end
		if a.hum.Parent then
			a.hum.AutoRotate = a.autoRotate
		end
		if arrived and cfg.HitAtEnd then
			click(a.char)
		end
	end

	local function step(dt)
		local a = active
		if not a then return end
		local root, target = a.root, a.target
		if not (root.Parent and target.Parent) or a.hum.Health <= 0 or down(a.hum) then
			return stop(false)
		end
		a.t = math.min(a.t + dt / a.duration, 1)
		local e = 1 - (1 - a.t) ^ 3
		local center = target.Position
		local angle = a.angle + a.sweep * e
		local radius = a.radius + (cfg.Gap - a.radius) * e
		local pos = Vector3.new(center.X + math.sin(angle) * radius,
			a.y + (center.Y - a.y) * e, center.Z + math.cos(angle) * radius)

		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { a.char, target.Parent, workspace:FindFirstChild("Live") }
		local hit = workspace:Raycast(root.Position, pos - root.Position, params)
		if hit and hit.Instance.CanCollide then
			return stop(false)
		end

		root.CFrame = CFrame.lookAt(pos, Vector3.new(center.X, pos.Y, center.Z))
		root.AssemblyLinearVelocity = Vector3.zero

		if a.t >= 1 then
			stop(true)
		end
	end

	local function start(dir, range)
		if not session.active or active or os.clock() - lastDash < cfg.Cooldown then return false end
		local char = LocalPlayer.Character
		local root, hum = body(char)
		if not root or down(hum) then return false end
		local target = findTarget(root, range)
		if not target then return false end
		local offset = root.Position - target.Position
		lastDash = os.clock()
		active = {
			char = char, root = root, hum = hum, target = target, t = 0,
			duration = cfg.Duration,
			angle = math.atan2(offset.X, offset.Z),
			sweep = dir * math.rad(cfg.Angle),
			radius = Vector3.new(offset.X, 0, offset.Z).Magnitude,
			y = root.Position.Y,
			autoRotate = hum.AutoRotate,
		}
		hum.AutoRotate = false
		Runtime.dashing = true
		onDashStart()
		showCooldown(cfg.Cooldown)
		RunService:BindToRenderStep(STEP_NAME, Enum.RenderPriority.Last.Value, step)
		return true
	end

	local function pickSide()
		if cfg.AutoSide == "LEFT" then
			return -1
		elseif cfg.AutoSide == "RIGHT" then
			return 1
		elseif cfg.AutoSide == "RANDOM" then
			return math.random() < 0.5 and -1 or 1
		end
		return nextSide
	end

	local function performSide(char, dir)
		local remote = char:FindFirstChild("Communicate")
		if remote then
			pcall(function()
				remote:FireServer({
					Dash = dir > 0 and Enum.KeyCode.D or Enum.KeyCode.A,
					Key = Enum.KeyCode.Q,
					Goal = "KeyPress",
				})
			end)
		end
		pcall(function()
			local animator = char:FindFirstChildOfClass("Humanoid"):FindFirstChildOfClass("Animator")
			local animation = Instance.new("Animation")
			animation.AnimationId = SIDE_ANIM_ID[dir]
			local animTrack = animator:LoadAnimation(animation)
			animTrack.Priority = Enum.AnimationPriority.Action
			animTrack:Play()
		end)
	end

	session:connect(RunService.Heartbeat, function()
		if not cfg.AutoDash or active or os.clock() - lastAuto < cfg.AutoDelay then return end
		local char = LocalPlayer.Character
		if not char or char:FindFirstChild("Freeze") or char:FindFirstChild("Ragdoll") then return end
		local dir = pickSide()
		ignoreUntil = os.clock() + 0.6
		if start(dir, cfg.AutoRange) then
			lastAuto = os.clock()
			nextSide = -dir
			performSide(char, dir)
		else
			ignoreUntil = 0
		end
	end)

	local function hookChar(char)
		local hum = char:WaitForChild("Humanoid", 10)
		local animator = hum and hum:WaitForChild("Animator", 10)
		if not (animator and session.active) then return end
		session:connect(animator.AnimationPlayed, function(animTrack)
			local anim = animTrack.Animation
			local id = anim and string.match(tostring(anim.AnimationId), "%d+")
			if id and SIDE_ANIMS[id] and os.clock() >= ignoreUntil then
				start(SIDE_ANIMS[id], cfg.Range)
			end
		end)
	end

	session:connect(LocalPlayer.CharacterAdded, function(char)
		stop(false)
		updateCamSmooth(false)
		task.spawn(hookChar, char)
	end)
	if LocalPlayer.Character then
		task.spawn(hookChar, LocalPlayer.Character)
	end

	session:onClose(function()
		stop(false)
		updateCamSmooth(false)
	end)
end

Vol = (getSetting("UiSound", true) == false) and 0 or 1

local WIN_W, HEADER_H, TABS_H, BODY_H, FOOTER_H = 296, 42, 38, 214, 26
local FULL_H = HEADER_H + TABS_H + BODY_H + FOOTER_H

local ConfirmText = "Are you sure you want to delete the script?"
local ConfirmHint = "Press again to confirm."
local ConfirmTimeout = 2

local session

local function setDash(on)
	if on then
		if session then return end
		local s = {active = true, conns = {}, closers = {}}
		function s:connect(signal, fn)
			table.insert(self.conns, signal:Connect(fn))
		end
		function s:onClose(fn)
			table.insert(self.closers, fn)
		end
		session = s
		task.spawn(startDash, s)
	elseif session then
		local s = session
		session = nil
		s.active = false
		for _, fn in ipairs(s.closers) do pcall(fn) end
		for _, conn in ipairs(s.conns) do conn:Disconnect() end
	end
end

local function persist(key, value)
	cfg[key] = value
	setSetting(key, value)
end

local function buildUI()

local Gui = new("ScreenGui", {
	Name = randomName(),
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 999,
})
mountGui(Gui)

local curTab = "Main"
local minimized = false
local uiTime = 0
local selectTab
local unload

local Window = new("Frame", {
	Name = "Window",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 48),
	Size = UDim2.fromOffset(WIN_W, FULL_H),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0,
	ClipsDescendants = true,
	Active = true,
	ZIndex = 5,
}, Gui)
round(Window, UDim.new(0, 14))
local WinGrad = new("UIGradient", {
	Rotation = 90,
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(24, 24, 24)),
		ColorSequenceKeypoint.new(0.55, Color3.fromRGB(10, 10, 10)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(30, 30, 30)),
	}),
}, Window)
local WinStroke = outline(Window, Color3.new(1, 1, 1), 1.5, 0)
local WinStrokeGrad = new("UIGradient", {
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(50, 50, 50)),
		ColorSequenceKeypoint.new(0.5, Theme.Aura),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(50, 50, 50)),
	}),
}, WinStroke)
local WinScale = new("UIScale", {Scale = 0.86}, Window)

local embers = {}
do
	local EmberLayer = new("Frame", {
		Name = "EmberLayer", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
	}, Window)
	for i = 1, 14 do
		local size = math.random(2, 4)
		local x, y = math.random(0, WIN_W), math.random(0, FULL_H)
		local dot = new("Frame", {
			Size = UDim2.fromOffset(size, size),
			Position = UDim2.fromOffset(x, y),
			BackgroundColor3 = (i % 3 == 0) and Theme.Ember or Theme.Aura,
			BackgroundTransparency = 0.55 + math.random() * 0.35,
			BorderSizePixel = 0,
		}, EmberLayer)
		round(dot, UDim.new(1, 0))
		embers[i] = {frame = dot, x = x, y = y, speed = math.random(10, 28), sway = math.random() * 6.28, amp = math.random(3, 10)}
	end
end

local Header = new("Frame", {
	Name = "Header",
	Size = UDim2.new(1, 0, 0, HEADER_H),
	BackgroundTransparency = 1,
	Active = true,
}, Window)

local DragArea = new("Frame", {
	Name = "DragArea",
	Size = UDim2.new(1, -84, 1, 0),
	BackgroundTransparency = 1,
	Active = true,
}, Header)

local hdrLine = new("Frame", {
	Name = "HeaderLine",
	Position = UDim2.new(0, 14, 1, -1), Size = UDim2.new(1, -28, 0, 1),
	BackgroundTransparency = 1, BorderSizePixel = 0,
}, Header)
new("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Theme.Steel, BorderSizePixel = 0,
}, hdrLine)
local ScanLine = new("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Theme.Aura, BorderSizePixel = 0,
}, hdrLine)
local ScanGrad = new("UIGradient", {
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1),
	}),
}, ScanLine)

local LogoStroke, LogoFrame
do
	local Logo = new("Frame", {
		Name = "Logo",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 26, 0.5, 0),
		Size = UDim2.fromOffset(18, 18),
		Rotation = 45,
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
	}, Header)
	round(Logo, UDim.new(0, 4))
	LogoFrame = Logo
	new("UIGradient", {Rotation = 90, Color = ColorSequence.new(Theme.Aura, Theme.Deep)}, Logo)
	LogoStroke = outline(Logo, Theme.Aura, 2, 0.7)
	local LogoCore = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(6, 6),
		BackgroundColor3 = Theme.Ink,
		BorderSizePixel = 0,
	}, Logo)
	round(LogoCore, UDim.new(1, 0))
end

local TitleGrad
local MIN_W = WIN_W
do
	local function measure(str, size, font)
		local ok, bounds = pcall(function()
			return TextService:GetTextSize(str, size, font, Vector2.new(1000, 100))
		end)
		if ok and bounds then return bounds.X end
		return #str * size * 0.7
	end
	local titleText, subText = "SIDE DASH", "BY " .. string.upper(Theme.Author)
	local titleW = measure(titleText, 11, FONT_DISPLAY)
	local subW = measure(subText, 9, FONT_MEDIUM)
	local titleLabel = text(Header, {
		Text = titleText, Font = FONT_DISPLAY, TextSize = 11,
		Position = UDim2.new(0, 46, 0, 7), Size = UDim2.fromOffset(math.ceil(titleW) + 8, 15),
	})
	TitleGrad = new("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Theme.Mist),
			ColorSequenceKeypoint.new(0.5, Theme.Aura),
			ColorSequenceKeypoint.new(1, Theme.Mist),
		}),
	}, titleLabel)
	text(Header, {
		Text = subText, Font = FONT_MEDIUM, TextSize = 9, TextColor3 = Theme.Mist,
		Position = UDim2.new(0, 46, 0, 23), Size = UDim2.fromOffset(math.ceil(subW) + 8, 12),
	})
	MIN_W = math.clamp(math.ceil(46 + math.max(titleW, subW) + 12 + 72), 160, WIN_W)
end

local function headerButton(xOffset, hoverColor)
	local button = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, xOffset, 0.5, 0),
		Size = UDim2.fromOffset(28, 28),
		BackgroundColor3 = hoverColor,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
	}, Header)
	round(button, UDim.new(0, 8))
	pressFeedback(button, button, 0.1, 1)
	button.MouseEnter:Connect(function() tween(button, 0.15, {BackgroundTransparency = 0.55}) end)
	button.MouseLeave:Connect(function() tween(button, 0.2, {BackgroundTransparency = 1}) end)
	return button
end

local function bar(parent, w, h, rotation)
	local frame = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(w, h),
		Rotation = rotation or 0,
		BackgroundColor3 = Theme.Silver,
		BorderSizePixel = 0,
	}, parent)
	round(frame, UDim.new(1, 0))
	return frame
end

local MinBtn = headerButton(-44, Theme.Steel)
local CloseBtn = headerButton(-12, Theme.Alarm)
bar(MinBtn, 12, 2)
local MinBarV = bar(MinBtn, 2, 12)
MinBarV.BackgroundTransparency = 1
bar(CloseBtn, 13, 2, 45)
bar(CloseBtn, 13, 2, -45)
CloseBtn.MouseEnter:Connect(function() tween(CloseBtn, 0.28, {Rotation = 90}, Enum.EasingStyle.Back) end)
CloseBtn.MouseLeave:Connect(function() tween(CloseBtn, 0.22, {Rotation = 0}) end)

local function makeSegmented(parent, position, size, labels, textSize, onSelect)
	local count = #labels
	local trk = new("Frame", {
		Position = position,
		Size = size,
		BackgroundColor3 = Theme.Ink,
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, parent)
	round(trk, UDim.new(0, 9))
	outline(trk, Theme.Steel, 1, 0.4)
	local pillSh = new("Frame", {
		Position = UDim2.new(0, 3, 0, 4),
		Size = UDim2.new(1 / count, -6, 1, -6),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.55,
		BorderSizePixel = 0,
	}, trk)
	round(pillSh, UDim.new(0, 7))
	local pill = new("Frame", {
		Position = UDim2.new(0, 3, 0, 3),
		Size = UDim2.new(1 / count, -6, 1, -6),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
	}, trk)
	round(pill, UDim.new(0, 7))
	outline(pill, Theme.Aura, 1, 0.6)
	new("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(200, 200, 200)),
	}, pill)
	local buttons = {}
	local current = 1
	local moveToken = 0
	local function select(index, instant)
		current = index
		moveToken = moveToken + 1
		local token = moveToken
		local goalPosition = UDim2.new((index - 1) / count, 3, 0, 3)
		local baseSize = UDim2.new(1 / count, -6, 1, -6)
		local shadowGoal = UDim2.new((index - 1) / count, 3, 0, 4)
		if instant then
			pill.Position = goalPosition
			pill.Size = baseSize
			pillSh.Position = shadowGoal
			pillSh.Size = baseSize
		else
			tween(pill, 0.12, {
				Position = UDim2.new((index - 1) / count, -4, 0, 3),
				Size = UDim2.new(1 / count, 8, 1, -6),
			})
			tween(pillSh, 0.12, {
				Position = UDim2.new((index - 1) / count, -4, 0, 4),
				Size = UDim2.new(1 / count, 8, 1, -6),
			})
			task.delay(0.12, function()
				if token ~= moveToken or not pill.Parent then return end
				tween(pill, 0.26, {Position = goalPosition, Size = baseSize}, Enum.EasingStyle.Back)
				tween(pillSh, 0.26, {Position = shadowGoal, Size = baseSize}, Enum.EasingStyle.Back)
			end)
		end
		for i, button in ipairs(buttons) do
			local color = (i == index) and Theme.Ink or Theme.Mist
			if instant then
				button.TextColor3 = color
			else
				tween(button, 0.2, {TextColor3 = color})
			end
		end
	end
	for i, label in ipairs(labels) do
		local button = new("TextButton", {
			Position = UDim2.new((i - 1) / count, 0, 0, 0),
			Size = UDim2.new(1 / count, 0, 1, 0),
			BackgroundTransparency = 1,
			Text = label,
			TextColor3 = Theme.Mist,
			Font = FONT_BOLD,
			TextSize = textSize,
			AutoButtonColor = false,
		}, trk)
		buttons[i] = button
		button.MouseEnter:Connect(function()
			if i ~= current then tween(button, 0.15, {TextColor3 = Theme.Silver}) end
		end)
		button.MouseLeave:Connect(function()
			if i ~= current then tween(button, 0.2, {TextColor3 = Theme.Mist}) end
		end)
		button.InputBegan:Connect(function(input)
			if isPress(input) and i ~= current then
				Fx.ripple(trk, input.Position, Theme.Aura, 0.85)
			end
		end)
		button.Activated:Connect(function() onSelect(i) end)
	end
	return select, trk
end

local TabsArea = new("Frame", {
	Name = "TabsArea",
	Position = UDim2.new(0, 0, 0, HEADER_H),
	Size = UDim2.fromOffset(WIN_W, TABS_H),
	BackgroundTransparency = 1,
	Active = true,
}, Window)

local TABS = {"Main", "Config"}
local setTabVisual = makeSegmented(TabsArea, UDim2.new(0, 12, 0, 4), UDim2.new(1, -24, 0, 28), TABS, 11, function(index)
	selectTab(TABS[index])
end)

local Body = new("Frame", {
	Name = "Body",
	Position = UDim2.new(0, 0, 0, HEADER_H + TABS_H),
	Size = UDim2.fromOffset(WIN_W, BODY_H),
	BackgroundTransparency = 1,
	ClipsDescendants = true,
	Active = true,
}, Window)

local TabPages = {}
for index, name in ipairs(TABS) do
	local page = new("Frame", {
		Name = name .. "Content",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Active = true,
		Visible = index == 1,
	}, Body)
	new("UIPadding", {
		PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 4),
	}, page)
	TabPages[name] = page
end
local mainPage = TabPages.Main

local cfgPage = TabPages.Config

local function makeSwitch(parent, w, h, xOffset)
	local pad = 3
	local knobSize = h - pad * 2
	local trk = new("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, xOffset, 0.5, 0),
		Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = Theme.Steel,
		BorderSizePixel = 0,
	}, parent)
	round(trk, UDim.new(1, 0))
	local trackGrad = new("UIGradient", {
		Rotation = 90,
		Enabled = false,
		Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(205, 205, 205)),
	}, trk)
	local glow = outline(trk, Theme.Aura, 2, 1)
	local knob = new("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, pad, 0.5, 0),
		Size = UDim2.fromOffset(knobSize, knobSize),
		BackgroundColor3 = Theme.Mist,
		BorderSizePixel = 0,
	}, trk)
	round(knob, UDim.new(1, 0))

	local function set(state, instant)
		local trackGoal = {BackgroundColor3 = state and Theme.Aura or Theme.Steel}
		local knobGoal = {
			Position = UDim2.new(0, state and (w - knobSize - pad) or pad, 0.5, 0),
			BackgroundColor3 = state and Theme.Ink or Theme.Mist,
		}
		local glowGoal = {Transparency = state and 0.55 or 1}
		trackGrad.Enabled = state
		if instant then
			for property, value in pairs(trackGoal) do trk[property] = value end
			for property, value in pairs(knobGoal) do knob[property] = value end
			glow.Transparency = glowGoal.Transparency
		else
			tween(trk, 0.18, trackGoal)
			tween(knob, 0.2, knobGoal, Enum.EasingStyle.Back)
			tween(glow, 0.2, glowGoal)
			tween(knob, 0.1, {Size = UDim2.fromOffset(knobSize + 4, knobSize - 2)})
			task.delay(0.1, function()
				if knob.Parent then
					tween(knob, 0.22, {Size = UDim2.fromOffset(knobSize, knobSize)}, Enum.EasingStyle.Back)
				end
			end)
		end
	end
	return set
end

local function addDivider(row)
	new("Frame", {
		Position = UDim2.new(0, 6, 1, -1),
		Size = UDim2.new(1, -12, 0, 1),
		BackgroundColor3 = Theme.Steel,
		BorderSizePixel = 0,
	}, row)
end

local function makeCard(parent, y, h)
	local card = new("Frame", {
		Position = UDim2.new(0, 0, 0, y),
		Size = UDim2.new(1, 0, 0, h),
		BackgroundColor3 = Theme.Ink,
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		Active = true,
		ClipsDescendants = true,
	}, parent)
	round(card, UDim.new(0, 12))
	outline(card, Theme.Steel, 1, 0.2)
	local sheen = new("Frame", {
		Position = UDim2.new(0, 1, 0, 1),
		Size = UDim2.new(1, -2, 0, 1),
		BackgroundColor3 = Theme.Aura,
		BackgroundTransparency = 0.82,
		BorderSizePixel = 0,
	}, card)
	new("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.3), NumberSequenceKeypoint.new(1, 1),
		}),
	}, sheen)
	new("UIPadding", {
		PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4), PaddingTop = UDim.new(0, 2),
	}, card)
	return card
end

local function makeScroller(parent, canvasHeight)
	local scroller = new("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Active = true,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = Theme.Mist,
		CanvasSize = UDim2.fromOffset(0, canvasHeight or 0),
		AutomaticCanvasSize = canvasHeight and Enum.AutomaticSize.None or Enum.AutomaticSize.Y,
	}, parent)
	return scroller
end

local function makeToggleRow(parent, y, title, desc, divider)
	local row = new("Frame", {
		Position = UDim2.new(0, 0, 0, y),
		Size = UDim2.new(1, 0, 0, 44),
		BackgroundColor3 = Theme.Steel,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	}, parent)
	round(row, UDim.new(0, 8))
	text(row, {
		Text = title, Font = FONT_MEDIUM, TextSize = 13,
		Position = UDim2.new(0, 6, 0, 5), Size = UDim2.new(1, -70, 0, 18),
	})
	text(row, {
		Text = desc, TextSize = 11, TextColor3 = Theme.Mist,
		Position = UDim2.new(0, 6, 0, 23), Size = UDim2.new(1, -70, 0, 14),
	})
	local setSwitch = makeSwitch(row, 40, 22, -6)
	if divider then addDivider(row) end
	local hit = new("TextButton", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
	}, row)
	pressFeedback(hit, row, 0.8, 1)
	row.ClipsDescendants = true
	Fx.hover(hit, row, {BackgroundTransparency = 0.92}, {BackgroundTransparency = 1})
	hit.InputBegan:Connect(function(input)
		if isPress(input) then Fx.ripple(row, input.Position, Theme.Aura, 0.86) end
	end)
	return hit, setSwitch
end

local function makeInputRow(parent, y, title, startValue, divider, onChange, hint)
	local row = new("Frame", {
		Position = UDim2.new(0, 0, 0, y),
		Size = UDim2.new(1, 0, 0, 44),
		BackgroundColor3 = Theme.Steel,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, parent)
	round(row, UDim.new(0, 8))
	text(row, {
		Text = title, Font = FONT_MEDIUM, TextSize = 13,
		Position = UDim2.new(0, 6, 0, 5), Size = UDim2.new(1, -110, 0, 18),
	})
	text(row, {
		Text = hint or "Type any value", TextSize = 11, TextColor3 = Theme.Mist,
		Position = UDim2.new(0, 6, 0, 23), Size = UDim2.new(1, -110, 0, 14),
	})
	if divider then addDivider(row) end

	local hit = new("TextButton", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
	}, row)
	pressFeedback(hit, row, 0.85, 1)
	Fx.hover(hit, row, {BackgroundTransparency = 0.92}, {BackgroundTransparency = 1})
	hit.InputBegan:Connect(function(input)
		if isPress(input) then Fx.ripple(row, input.Position, Theme.Aura, 0.86) end
	end)

	local box = new("TextBox", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -6, 0.5, 0),
		Size = UDim2.fromOffset(104, 28),
		BackgroundColor3 = Theme.Ink,
		BorderSizePixel = 0,
		ClearTextOnFocus = false,
		Text = "",
		PlaceholderText = "0",
		PlaceholderColor3 = Theme.Mist,
		TextColor3 = Theme.Aura,
		Font = FONT_BOLD,
		TextSize = 13,
		TextScaled = true,
		ClipsDescendants = true,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, row)
	round(box, UDim.new(0, 7))
	new("UITextSizeConstraint", {MaxTextSize = 13, MinTextSize = 6}, box)
	local boxStroke = outline(box, Theme.Steel, 1, 0)
	hit.Activated:Connect(function() box:CaptureFocus() end)

	local MAX_ABS = 1e30
	local value = startValue
	local function show(v)
		if v == 0 then
			box.Text = "0"
		elseif v == math.floor(v) then
			box.Text = string.format("%.0f", v)
		else
			local s = string.format("%.15g", v)
			if s:find("e") then
				s = (string.format("%.15f", v):gsub("0+$", ""):gsub("%.$", ""))
			end
			box.Text = s
		end
	end
	local function commit(v, silent)
		value = v
		show(v)
		if not silent then onChange(v) end
	end

	local sanitizing = false
	box:GetPropertyChangedSignal("Text"):Connect(function()
		if sanitizing then return end
		local clean = box.Text:gsub(",", "."):gsub("[^%d%.%-]", "")
		if clean ~= box.Text then
			sanitizing = true
			box.Text = clean
			sanitizing = false
		end
	end)

	box.Focused:Connect(function()
		tween(boxStroke, 0.15, {Color = Theme.Silver})
	end)
	box.FocusLost:Connect(function()
		local typed = tonumber(box.Text)
		if typed and typed == typed and math.abs(typed) <= MAX_ABS then
			commit(typed)
			tween(boxStroke, 0.08, {Color = Theme.Aura})
			task.delay(0.12, function()
				if boxStroke.Parent then tween(boxStroke, 0.3, {Color = Theme.Steel}) end
			end)
			Fx.ripple(row, nil, Theme.Aura, 0.84)
		else
			show(value)
			tween(boxStroke, 0.2, {Color = Theme.Steel})
			local base = box.Position
			task.spawn(function()
				for _, dx in ipairs({5, -5, 3, -3, 0}) do
					tween(box, 0.04, {Position = UDim2.new(base.X.Scale, base.X.Offset + dx, base.Y.Scale, base.Y.Offset)})
					task.wait(0.04)
				end
			end)
		end
	end)

	commit(startValue, true)
	return function(v) commit(v, true) end
end

local function makeActionButton(parent, y, label, onClick)
	local halo = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 6, 0, y + 16),
		Size = UDim2.new(1, -4, 0, 40),
		BackgroundColor3 = Theme.Aura,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	}, parent)
	round(halo, UDim.new(0, 12))
	local button = new("TextButton", {
		Position = UDim2.new(0, 6, 0, y),
		Size = UDim2.new(1, -12, 0, 32),
		BackgroundColor3 = Theme.Steel,
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = label,
		TextColor3 = Theme.Silver,
		Font = FONT_BOLD,
		TextSize = 11,
		ClipsDescendants = true,
	}, parent)
	round(button, UDim.new(0, 8))
	local stroke = outline(button, Theme.Steel, 1, 0.2)
	new("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(Color3.fromRGB(70, 70, 70), Color3.fromRGB(20, 20, 20)),
	}, button)
	local sheen = new("Frame", {
		Position = UDim2.new(0, 1, 0, 1),
		Size = UDim2.new(1, -2, 0, 1),
		BackgroundColor3 = Theme.Aura,
		BackgroundTransparency = 0.75,
		BorderSizePixel = 0,
	}, button)
	pressFeedback(button, button, 0.1, 0.45)
	button.MouseEnter:Connect(function()
		tween(button, 0.15, {BackgroundTransparency = 0.2})
		tween(stroke, 0.15, {Color = Theme.Silver, Thickness = 1.4})
		tween(halo, 0.15, {BackgroundTransparency = 0.82})
	end)
	button.MouseLeave:Connect(function()
		tween(button, 0.2, {BackgroundTransparency = 0.45})
		tween(stroke, 0.2, {Color = Theme.Steel, Thickness = 1})
		tween(halo, 0.2, {BackgroundTransparency = 1})
	end)
	button.InputBegan:Connect(function(input)
		if isPress(input) then Fx.ripple(button, input.Position, Theme.Aura, 0.75) end
	end)
	button.Activated:Connect(onClick)
	return button
end

local DESC_OFF = "Off. Tap to enable side dash"
local DESC_ON = "Running. Tap to stop"

local Hero = new("Frame", {
	Name = "Hero",
	Size = UDim2.new(1, 0, 0, 68),
	BackgroundColor3 = Theme.Ink,
	BorderSizePixel = 0,
}, mainPage)
round(Hero, UDim.new(0, 12))
local HeroStroke = outline(Hero, Theme.Steel, 1, 0)
local HeroGradient = new("UIGradient", {
	Enabled = false,
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Theme.Aura),
		ColorSequenceKeypoint.new(0.5, Theme.Deep),
		ColorSequenceKeypoint.new(1, Theme.Aura),
	}),
}, HeroStroke)

local HeroArcStroke, HeroArcGrad, HeroDot
do
	local HeroRing = new("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 16, 0.5, 0),
		Size = UDim2.fromOffset(34, 34),
		BackgroundTransparency = 1,
	}, Hero)
	round(HeroRing, UDim.new(1, 0))
	outline(HeroRing, Theme.Steel, 3, 0)
	local HeroArc = new("Frame", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
	}, HeroRing)
	round(HeroArc, UDim.new(1, 0))
	HeroArcStroke = outline(HeroArc, Theme.Aura, 3, 1)
	HeroArcGrad = new("UIGradient", {
		Enabled = false,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.55, 0.85), NumberSequenceKeypoint.new(1, 1),
		}),
	}, HeroArcStroke)
	HeroDot = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(10, 10),
		BackgroundColor3 = Theme.Mist,
		BorderSizePixel = 0,
	}, HeroRing)
	round(HeroDot, UDim.new(1, 0))
end

local heroTxt = text(Hero, {
	Text = "DISABLE", Font = FONT_BOLD, TextSize = 14,
	Position = UDim2.new(0, 62, 0, 11), Size = UDim2.new(1, -130, 0, 18),
})
local HeroDesc = text(Hero, {
	Text = DESC_OFF,
	TextSize = 11, TextColor3 = Theme.Mist, TextWrapped = true, TextTruncate = Enum.TextTruncate.None,
	TextYAlignment = Enum.TextYAlignment.Top,
	Position = UDim2.new(0, 62, 0, 30), Size = UDim2.new(1, -130, 0, 28),
})
local setHeroSwitch = makeSwitch(Hero, 44, 24, -14)
local HeroHit = new("TextButton", {
	Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
}, Hero)
pressFeedback(HeroHit, Hero, 0.4, 0)
Hero.ClipsDescendants = true
local HeroGlow = new("Frame", {
	Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
}, Hero)
round(HeroGlow, UDim.new(0, 12))
local HeroGlowStroke = outline(HeroGlow, Theme.Aura, 2, 1)
local HeroPulses = {}
for i = 1, 2 do
	local ring = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 33, 0.5, 0),
		Size = UDim2.fromOffset(34, 34),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	}, Hero)
	round(ring, UDim.new(1, 0))
	HeroPulses[i] = {frame = ring, stroke = outline(ring, Theme.Aura, 1.5, 1)}
end
HeroHit.InputBegan:Connect(function(input)
	if isPress(input) then Fx.ripple(Hero, input.Position, Theme.Aura, 0.82) end
end)

local inputs, toggles = {}, {}

local function addInput(parent, y, title, key, hint, divider)
	local setUi
	setUi = makeInputRow(parent, y, title, cfg[key], divider, function(value)
		local clamped = fixVal(key, value)
		persist(key, clamped)
		if clamped ~= value then setUi(clamped) end
	end, hint)
	inputs[key] = setUi
end

local function addSavedToggle(parent, y, title, desc, key, divider)
	local hit, setSwitch = makeToggleRow(parent, y, title, desc, divider)
	setSwitch(cfg[key], true)
	toggles[key] = setSwitch
	hit.Activated:Connect(function()
		local value = not cfg[key]
		persist(key, value)
		setSwitch(value)
		uiToggleSound(value)
	end)
end

local function makeChip(parent, label, position, size)
	local chip = new("TextButton", {
		Position = position,
		Size = size,
		BackgroundColor3 = Theme.Steel,
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = label,
		TextColor3 = Theme.Silver,
		Font = FONT_BOLD,
		TextSize = 10,
		ClipsDescendants = true,
	}, parent)
	round(chip, UDim.new(0, 7))
	local chipStroke = outline(chip, Theme.Steel, 1, 0.2)
	local isOn = false
	local function rest()
		return isOn and 0 or 0.45
	end
	chip.MouseEnter:Connect(function()
		if not isOn then tween(chip, 0.15, {BackgroundTransparency = 0.2}) end
		tween(chipStroke, 0.15, {Color = Theme.Silver})
	end)
	chip.MouseLeave:Connect(function()
		tween(chip, 0.2, {BackgroundTransparency = rest()})
		tween(chipStroke, 0.2, {Color = Theme.Steel})
	end)
	chip.InputBegan:Connect(function(input)
		if isPress(input) then
			tween(chip, 0.08, {BackgroundTransparency = isOn and 0.2 or 0.1})
			Fx.ripple(chip, input.Position, Theme.Aura, 0.75)
		end
	end)
	chip.InputEnded:Connect(function(input)
		if isPress(input) then tween(chip, 0.18, {BackgroundTransparency = rest()}) end
	end)
	local function setOn(state)
		isOn = state == true
		tween(chip, 0.15, {
			BackgroundColor3 = isOn and Theme.Aura or Theme.Steel,
			BackgroundTransparency = rest(),
			TextColor3 = isOn and Theme.Ink or Theme.Silver,
		})
	end
	return chip, setOn
end

local function addChipIconOnly(chip, kind, color, hoverColor)
	chip.Text = ""
	local icon = makeIcon(kind, chip, 14, color)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	local pop = new("UIScale", {Scale = 1}, icon)
	chip.MouseEnter:Connect(function()
		tween(icon, 0.15, {GroupColor3 = hoverColor or Theme.Aura})
	end)
	chip.MouseLeave:Connect(function()
		tween(icon, 0.2, {GroupColor3 = color})
	end)
	chip.Activated:Connect(function()
		pop.Scale = 0.55
		tween(pop, 0.35, {Scale = 1}, Enum.EasingStyle.Back)
	end)
	return icon
end

local function makeButtonRow(parent, y, title, hint, buttonText, buttonWidth, onClick, divider, iconKind)
	local row = new("Frame", {
		Position = UDim2.new(0, 0, 0, y),
		Size = UDim2.new(1, 0, 0, 44),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, parent)
	text(row, {
		Text = title, Font = FONT_MEDIUM, TextSize = 13,
		Position = UDim2.new(0, 6, 0, 5), Size = UDim2.new(1, -(buttonWidth + 24), 0, 18),
	})
	local hintLabel = text(row, {
		Text = hint, TextSize = 11, TextColor3 = Theme.Mist,
		Position = UDim2.new(0, 6, 0, 23), Size = UDim2.new(1, -(buttonWidth + 24), 0, 14),
	})
	if divider then addDivider(row) end
	local button = makeChip(row, buttonText, UDim2.new(1, -(buttonWidth + 6), 0.5, -13), UDim2.fromOffset(buttonWidth, 26))
	button.Activated:Connect(onClick)
	if iconKind then
		addChipIconOnly(button, iconKind, Theme.Silver, Theme.Aura)
	end
	return hintLabel, button
end

local optCard = makeCard(mainPage, 74, 134)
addSavedToggle(optCard, 0, "Auto dash", "Dashes when enemy is close", "AutoDash", true)

local sideHint, sideButton
sideHint, sideButton = makeButtonRow(optCard, 44, "Auto side", "Direction of auto dash", cfg.AutoSide, 82, function()
	local index = table.find(SIDE_MODES, cfg.AutoSide) or 1
	persist("AutoSide", SIDE_MODES[index % #SIDE_MODES + 1])
	sideButton.Text = cfg.AutoSide
	uiTabSound()
end, true)

addSavedToggle(optCard, 88, "Cam smooth", "Camera moves with the dash", "CamSmooth", false)

local cCard = makeCard(cfgPage, 0, 206)
local cScroll = makeScroller(cCard, 500)
new("UIPadding", {PaddingRight = UDim.new(0, 6)}, cScroll)

local rowY = 0
local function nextY()
	local y = rowY
	rowY = rowY + 44
	return y
end
addSavedToggle(cScroll, nextY(), "Hit on arrival", "M1 once you reach the side", "HitAtEnd", true)
addInput(cScroll, nextY(), "Cam delay", "CamSmoothDelay", "Seconds after dash", true)
addInput(cScroll, nextY(), "Cam time", "CamDuration", "Seconds, 0 = off", true)
addInput(cScroll, nextY(), "Auto range", "AutoRange", "Studs to enemy", true)
addInput(cScroll, nextY(), "Auto delay", "AutoDelay", "Seconds between dashes", true)
addInput(cScroll, nextY(), "Target range", "Range", "Studs, manual dash", true)
addInput(cScroll, nextY(), "Side distance", "Gap", "Studs from enemy", true)
addInput(cScroll, nextY(), "Arc angle", "Angle", "Degrees, 10 - 180", true)
addInput(cScroll, nextY(), "Glide time", "Duration", "Seconds, low = fast", true)
addInput(cScroll, nextY(), "Cooldown", "Cooldown", "Seconds", true)
local SoundHit, setSoundSwitch = makeToggleRow(cScroll, nextY(), "UI sounds", "Click and switch sounds", false)
setSoundSwitch(Vol > 0, true)
SoundHit.Activated:Connect(function()
	Vol = (Vol > 0) and 0 or 1
	setSoundSwitch(Vol > 0)
	uiToggleSound(Vol > 0)
	setSetting("UiSound", Vol > 0)
end)

text(cScroll, {
	Text = "Restores every setting above to its default", TextSize = 10, TextColor3 = Theme.Mist,
	TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center,
	Position = UDim2.new(0, 6, 0, rowY + 8), Size = UDim2.new(1, -12, 0, 13),
})
local resetToken = 0
local ResetBtn
ResetBtn = makeActionButton(cScroll, rowY + 22, "RESET CONFIG", function()
	uiTabSound()
	for key, setUi in pairs(inputs) do
		persist(key, defs[key])
		setUi(defs[key])
	end
	for key, setSwitch in pairs(toggles) do
		persist(key, defs[key])
		setSwitch(defs[key])
	end
	persist("AutoSide", defs.AutoSide)
	sideButton.Text = cfg.AutoSide
	resetToken = resetToken + 1
	local token = resetToken
	ResetBtn.Text = "CONFIG RESET"
	task.delay(1.2, function()
		if token == resetToken and ResetBtn.Parent then ResetBtn.Text = "RESET CONFIG" end
	end)
end)
cScroll.CanvasSize = UDim2.fromOffset(0, rowY + 62)

local Footer = new("Frame", {
	Name = "Footer",
	Position = UDim2.new(0, 0, 0, HEADER_H + TABS_H + BODY_H),
	Size = UDim2.fromOffset(WIN_W, FOOTER_H),
	BackgroundTransparency = 1,
	Active = true,
}, Window)
new("Frame", {
	Position = UDim2.new(0, 12, 0, 0), Size = UDim2.new(1, -24, 0, 1),
	BackgroundColor3 = Theme.Steel, BorderSizePixel = 0,
}, Footer)
local statDot = new("Frame", {
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 16, 0.5, 1),
	Size = UDim2.fromOffset(7, 7),
	BackgroundColor3 = Theme.Mist,
	BorderSizePixel = 0,
}, Footer)
round(statDot, UDim.new(1, 0))
local statTxt = text(Footer, {
	Text = "Disabled", Font = FONT_MEDIUM, TextSize = 11, TextColor3 = Theme.Mist,
	Position = UDim2.new(0, 30, 0, 1), Size = UDim2.new(0.66, -30, 1, -1),
})
local timeTxt = text(Footer, {
	Text = "00:00", Font = FONT_MEDIUM, TextSize = 11, TextColor3 = Theme.Mist,
	TextXAlignment = Enum.TextXAlignment.Right,
	Position = UDim2.new(0.66, 0, 0, 1), Size = UDim2.new(0.34, -16, 1, -1),
})

local BootFlash = new("Frame", {
	Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Aura, BackgroundTransparency = 0.7,
	BorderSizePixel = 0, ZIndex = 20,
}, Window)
round(BootFlash, UDim.new(0, 14))

local Shine = new("Frame", {
	Name = "Shine",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Size = UDim2.fromOffset(54, FULL_H * 1.8),
	Position = UDim2.fromOffset(-120, FULL_H / 2),
	Rotation = 18,
	BackgroundColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 12,
}, Window)
new("UIGradient", {
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0.93),
		NumberSequenceKeypoint.new(1, 1),
	}),
}, Shine)

local CloseVeil = new("Frame", {
	Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 1,
	BorderSizePixel = 0, ZIndex = 30, Visible = false,
}, Window)
round(CloseVeil, UDim.new(0, 14))

local childBase = {}
local function staggerIn(page, delay0)
	local i = 0
	for _, child in ipairs(page:GetChildren()) do
		if child:IsA("GuiObject") then
			i = i + 1
			local base = childBase[child]
			if not base then
				base = child.Position
				childBase[child] = base
			end
			child.Position = base + UDim2.fromOffset(0, 14)
			task.delay((delay0 or 0) + 0.045 * i, function()
				if child.Parent then
					tween(child, 0.34, {Position = base}, Enum.EasingStyle.Back)
				end
			end)
		end
	end
end

local function tabIndex(name)
	for i, tabName in ipairs(TABS) do
		if tabName == name then return i end
	end
	return 1
end

selectTab = function(name)
	if curTab == name or not TabPages[name] then return end
	local fromIndex, toIndex = tabIndex(curTab), tabIndex(name)
	local outgoing, incoming = TabPages[curTab], TabPages[name]
	curTab = name
	uiTabSound()
	outgoing.Visible = false
	incoming.Position = UDim2.new(0, toIndex > fromIndex and 16 or -16, 0, 0)
	incoming.Visible = true
	tween(incoming, 0.22, {Position = UDim2.new(0, 0, 0, 0)})
	staggerIn(incoming)
	setTabVisual(toIndex)
end

DragArea.InputBegan:Connect(function(input)
	if not isPress(input) then return end
	local startPos = Window.Position
	local startX, startY = input.Position.X, input.Position.Y
	beginDrag(input, function(position)
		local screen = Gui.AbsoluteSize
		local x = math.clamp(startPos.X.Offset + (position.X - startX), 48 - screen.X / 2, screen.X / 2 - 48)
		local y = math.clamp(startPos.Y.Offset + (position.Y - startY), 0, math.max(screen.Y - HEADER_H, 0))
		Window.Position = UDim2.new(0.5, x, 0, y)
	end, function()
		tween(WinScale, 0.2, {Scale = 1}, Enum.EasingStyle.Back)
		tween(WinStroke, 0.2, {Thickness = 1.5})
	end)
	tween(WinScale, 0.15, {Scale = 1.025})
	tween(WinStroke, 0.15, {Thickness = 2.5})
end)

local minimizeToken = 0
MinBtn.Activated:Connect(function()
	minimized = not minimized
	uiToggleSound(not minimized)
	minimizeToken = minimizeToken + 1
	local token = minimizeToken
	if minimized then
		hdrLine.Visible = false
		tween(Window, 0.28, {Size = UDim2.fromOffset(MIN_W, HEADER_H)})
		tween(MinBarV, 0.2, {BackgroundTransparency = 0})
		task.delay(0.3, function()
			if minimizeToken == token then
				TabsArea.Visible = false
				Body.Visible = false
				Footer.Visible = false
			end
		end)
	else
		hdrLine.Visible = true
		TabsArea.Visible = true
		Body.Visible = true
		Footer.Visible = true
		tween(Window, 0.32, {Size = UDim2.fromOffset(WIN_W, FULL_H)}, Enum.EasingStyle.Back)
		tween(MinBarV, 0.2, {BackgroundTransparency = 1})
	end
end)

local ToastShown = UDim2.new(0.5, 0, 1, -24)
local ToastHidden = UDim2.new(0.5, 0, 1, 90)
local Toast = new("Frame", {
	Name = "ConfirmToast",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = ToastHidden,
	Size = UDim2.fromOffset(0, 48),
	AutomaticSize = Enum.AutomaticSize.X,
	BackgroundColor3 = Theme.Ink,
	BackgroundTransparency = 0.08,
	BorderSizePixel = 0,
	ZIndex = 10,
}, Gui)
round(Toast, UDim.new(0, 10))
outline(Toast, Theme.Aura, 1, 0.45)
new("UIPadding", {
	PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16), PaddingTop = UDim.new(0, 8),
}, Toast)
new("UIListLayout", {
	Padding = UDim.new(0, 2),
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
	SortOrder = Enum.SortOrder.LayoutOrder,
}, Toast)
text(Toast, {
	Text = ConfirmText, Font = FONT_MEDIUM, TextSize = 13, TextTruncate = Enum.TextTruncate.None,
	Size = UDim2.fromOffset(0, 16), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 1, ZIndex = 10,
})
text(Toast, {
	Text = ConfirmHint, TextSize = 11, TextColor3 = Theme.Mist, TextTruncate = Enum.TextTruncate.None,
	Size = UDim2.fromOffset(0, 14), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2, ZIndex = 10,
})

local scrambleTokens = {}
local function scramble(label, final)
	scrambleTokens[label] = (scrambleTokens[label] or 0) + 1
	local token = scrambleTokens[label]
	task.spawn(function()
		local letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
		for step = 1, 6 do
			if token ~= scrambleTokens[label] or not label.Parent then return end
			local out = {}
			for i = 1, #final do
				local ch = final:sub(i, i)
				if ch:match("%a") and i > (step - 1) * #final / 6 then
					local r = math.random(1, 26)
					out[i] = letters:sub(r, r)
				else
					out[i] = ch
				end
			end
			label.Text = table.concat(out)
			task.wait(0.035)
		end
		if token == scrambleTokens[label] then
			label.Text = final
		end
	end)
end

local glitchLines = {}
for i = 1, 3 do
	local line = new("Frame", {
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = Theme.Aura,
		BackgroundTransparency = 0.8,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 14,
	}, Window)
	glitchLines[i] = {frame = line, life = 0}
end

local HeroIcon = makeIcon("power", HeroDot.Parent, 18, Theme.Mist)
HeroIcon.Position = UDim2.fromScale(0.5, 0.5)
HeroDot.BackgroundTransparency = 1

local tabIcons = {}
do
	local trk
	for _, child in ipairs(TabsArea:GetChildren()) do
		if child:IsA("Frame") then
			trk = child
		end
	end
	local buttons = {}
	if trk then
		for _, child in ipairs(trk:GetChildren()) do
			if child:IsA("TextButton") then
				buttons[#buttons + 1] = child
			end
		end
	end
	table.sort(buttons, function(a, b)
		return a.Position.X.Scale < b.Position.X.Scale
	end)
	local kinds = {"target", "sliders"}
	for i, button in ipairs(buttons) do
		button.Text = ""
		local icon = makeIcon(kinds[i] or "target", button, 16, Theme.Mist)
		icon.Position = UDim2.fromScale(0.5, 0.5)
		tabIcons[i] = {button = button, icon = icon, scale = new("UIScale", {Scale = 1}, icon)}
	end
end
local lastTab = curTab

local followStart = tick()

local function updateHero()
	local on = Runtime.enabled
	scramble(heroTxt, on and "ENABLE" or "DISABLE")
	HeroDesc.Text = on and DESC_ON or DESC_OFF
end

local function statusString()
	if not Runtime.enabled then return "Disabled" end
	if Runtime.dashing then return "Enabled | Dashing" end
	if Runtime.cooldown then return "Enabled | Cooldown" end
	return "Enabled | Ready"
end

local function setEnabled(state)
	state = state == true
	if Runtime.enabled == state then return end
	setDash(state)
	Runtime.enabled = state
	if not state then
		Runtime.cooldown = false
		Runtime.dashing = false
	end
	followStart = tick()
	timeTxt.Text = "00:00"
	setHeroSwitch(state)
	HeroGradient.Enabled = state
	HeroArcGrad.Enabled = state
	tween(HeroStroke, 0.25, {Thickness = state and 1.8 or 1, Color = state and Color3.new(1, 1, 1) or Theme.Steel})
	tween(Hero, 0.25, {BackgroundColor3 = state and Theme.Lit or Theme.Ink})
	tween(HeroArcStroke, 0.25, {Transparency = state and 0 or 1})
	tween(HeroDot, 0.25, {
		BackgroundColor3 = state and Theme.Aura or Theme.Mist,
		Size = state and UDim2.fromOffset(12, 12) or UDim2.fromOffset(10, 10),
	})
	tween(statTxt, 0.2, {TextColor3 = state and Theme.Silver or Theme.Mist})
	tween(statDot, 0.2, {BackgroundColor3 = state and Theme.Aura or Theme.Mist})
	tween(HeroIcon, 0.25, {GroupColor3 = state and Theme.Aura or Theme.Mist})
	HeroIcon.Rotation = -180
	tween(HeroIcon, 0.5, {Rotation = 0}, Enum.EasingStyle.Back)
	BootFlash.BackgroundTransparency = 0.8
	tween(BootFlash, 0.5, {BackgroundTransparency = 1})
	updateHero()
end

HeroHit.Activated:Connect(function()
	local state = not Runtime.enabled
	setEnabled(state)
	uiToggleSound(state)
	if state then playSfx(SFX.Ping, {Volume = 0.35, Speed = 1.2}) end
end)

setHeroSwitch(false, true)
setTabVisual(1, true)
HeroDesc.Text = DESC_OFF

local windowOpen = true
local Launcher = new("Frame", {
	Name = "Launcher",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0, 36, 0.5, 60),
	Size = UDim2.fromOffset(46, 46),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0,
	Active = true,
	ZIndex = 8,
}, Gui)
round(Launcher, UDim.new(1, 0))
new("UIGradient", {
	Rotation = 90,
	Color = ColorSequence.new(Color3.fromRGB(36, 36, 36), Color3.fromRGB(8, 8, 8)),
}, Launcher)
local LauncherStroke = outline(Launcher, Color3.new(1, 1, 1), 1.6, 0.1)
local LauncherGrad = new("UIGradient", {
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(60, 60, 60)),
		ColorSequenceKeypoint.new(0.5, Theme.Aura),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(60, 60, 60)),
	}),
}, LauncherStroke)
local LauncherScale = new("UIScale", {Scale = 1}, Launcher)
local LauncherPulses = {}
for i = 1, 2 do
	local ring = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(46, 46),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 7,
	}, Launcher)
	round(ring, UDim.new(1, 0))
	LauncherPulses[i] = {frame = ring, stroke = outline(ring, Theme.Aura, 1.2, 1)}
end
local LauncherIcon = makeIcon("path", Launcher, 24, Theme.Silver)
LauncherIcon.Position = UDim2.fromScale(0.5, 0.5)
LauncherIcon.ZIndex = 9
local LauncherDot = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 15, 0.5, -15),
	Size = UDim2.fromOffset(8, 8),
	BackgroundColor3 = Theme.Steel,
	BorderSizePixel = 0,
	ZIndex = 10,
}, Launcher)
round(LauncherDot, UDim.new(1, 0))
outline(LauncherDot, Theme.Ink, 1.5, 0)
local LauncherHit = new("TextButton", {
	Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 12,
}, Launcher)

local function setWindowOpen(open)
	if windowOpen == open then return end
	windowOpen = open
	uiToggleSound(open)
	if open then
		Window.Visible = true
		WinScale.Scale = 0.82
		tween(WinScale, 0.4, {Scale = 1}, Enum.EasingStyle.Back)
		BootFlash.BackgroundTransparency = 0.8
		tween(BootFlash, 0.5, {BackgroundTransparency = 1})
	else
		tween(WinScale, 0.22, {Scale = 0.82})
		task.delay(0.22, function()
			if not windowOpen then Window.Visible = false end
		end)
	end
	LauncherIcon.Rotation = open and 180 or -180
	tween(LauncherIcon, 0.45, {Rotation = 0}, Enum.EasingStyle.Back)
end

LauncherHit.MouseEnter:Connect(function() tween(LauncherScale, 0.15, {Scale = 1.08}) end)
LauncherHit.MouseLeave:Connect(function() tween(LauncherScale, 0.2, {Scale = 1}) end)
LauncherHit.InputBegan:Connect(function(input)
	if not isPress(input) then return end
	local startPos = Launcher.Position
	local startX, startY = input.Position.X, input.Position.Y
	local moved = false
	tween(LauncherScale, 0.12, {Scale = 0.9})
	beginDrag(input, function(position)
		local dx, dy = position.X - startX, position.Y - startY
		if math.abs(dx) + math.abs(dy) > 8 then moved = true end
		if moved then
			local screen = Gui.AbsoluteSize
			local nx = startPos.X.Scale * screen.X + startPos.X.Offset + dx
			local ny = startPos.Y.Scale * screen.Y + startPos.Y.Offset + dy
			Launcher.Position = UDim2.fromOffset(math.clamp(nx, 24, math.max(screen.X - 24, 24)), math.clamp(ny, 24, math.max(screen.Y - 24, 24)))
		end
	end, function()
		tween(LauncherScale, 0.25, {Scale = 1}, Enum.EasingStyle.Back)
		if not moved then setWindowOpen(not windowOpen) end
	end)
end)

track(UIS.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Theme.ToggleKey then
		setWindowOpen(not windowOpen)
	end
end))

local confirming = false
local confirmToken = 0
local closing = false

local function setArmed(state)
	confirming = state
	tween(Toast, 0.25, {Position = state and ToastShown or ToastHidden})
end

CloseBtn.Activated:Connect(function()
	if closing then return end
	confirmToken = confirmToken + 1
	if confirming then
		closing = true
		setArmed(false)
		playSfx(SFX.Click, {Volume = 0.6, Speed = 0.6})
		CloseVeil.Visible = true
		tween(CloseVeil, 0.25, {BackgroundTransparency = 0})
		tween(WinScale, 0.3, {Scale = 0.8})
		task.delay(0.3, function()
			pcall(unload)
		end)
		return
	end
	setArmed(true)
	uiTabSound()
	local token = confirmToken
	task.delay(ConfirmTimeout, function()
		if token == confirmToken and confirming then setArmed(false) end
	end)
end)

unload = function()
	genv.sideDashUnload = nil
	saveNow()
	Runtime.enabled = false
	Runtime.cooldown = false
	Runtime.dashing = false
	for _, connection in ipairs(connections) do
		pcall(function() connection:Disconnect() end)
	end
	table.clear(connections)
	pcall(function() Gui:Destroy() end)
	pcall(setDash, false)
end
genv.sideDashUnload = unload

local lastStatus = nil
local logoSpeed, logoRot = 28, 0

track(RunService.Heartbeat:Connect(function(dt)
	uiTime = uiTime + dt
	local Active = Runtime.enabled

	local status = statusString()
	if status ~= lastStatus then
		lastStatus = status
		scramble(statTxt, status)
	end

	WinGrad.Rotation = 90 + math.sin(uiTime * 0.35) * 28

	for i, pulse in ipairs(LauncherPulses) do
		if Active then
			local phase = (uiTime * 0.8 + (i - 1) * 0.5) % 1
			local d = 46 + phase * 34
			pulse.frame.Size = UDim2.fromOffset(d, d)
			pulse.stroke.Transparency = 0.35 + 0.65 * phase
		else
			pulse.stroke.Transparency = 1
		end
	end
	LauncherGrad.Rotation = (uiTime * (Active and 160 or 50)) % 360
	LauncherIcon.Position = UDim2.new(0.5, 0, 0.5, math.sin(uiTime * 2) * 1.5)
	LauncherIcon.GroupColor3 = Active and Theme.Aura or Theme.Silver
	LauncherDot.BackgroundColor3 = Active and Theme.Aura or Theme.Steel
	for _, entry in ipairs(tabIcons) do
		entry.icon.GroupColor3 = entry.button.TextColor3
	end
	if curTab ~= lastTab then
		lastTab = curTab
		local entry = tabIcons[tabIndex(curTab)]
		if entry then
			entry.scale.Scale = 0.55
			tween(entry.scale, 0.35, {Scale = 1}, Enum.EasingStyle.Back)
		end
	end
	if Active then
		for _, g in ipairs(glitchLines) do
			if g.life > 0 then
				g.life = g.life - dt
				if g.life <= 0 then
					g.frame.Visible = false
				end
			elseif math.random() < 0.035 then
				g.life = 0.07
				g.frame.Position = UDim2.new(0, 0, math.random(), 0)
				g.frame.Visible = true
			end
		end
	else
		for _, g in ipairs(glitchLines) do
			g.life = 0
			g.frame.Visible = false
		end
	end

	WinStrokeGrad.Rotation = (uiTime * (Active and 150 or 45)) % 360
	ScanGrad.Offset = Vector2.new(((uiTime * 0.7) % 2) - 1, 0)
	if Active then
		HeroGradient.Rotation = (uiTime * 120) % 360
		HeroArcGrad.Rotation = (uiTime * 240) % 360
		local elapsed = math.floor(tick() - followStart)
		timeTxt.Text = string.format("%02d:%02d", math.floor(elapsed / 60) % 100, elapsed % 60)
	end

	LogoStroke.Transparency = Active and (0.25 + 0.3 * (0.5 + 0.5 * math.sin(uiTime * 6))) or 0.7

	logoSpeed = logoSpeed + ((Active and 240 or 28) - logoSpeed) * math.min(dt * 5, 1)
	logoRot = (logoRot + logoSpeed * dt) % 360
	LogoFrame.Rotation = 45 + logoRot
	if TitleGrad then
		TitleGrad.Offset = Vector2.new(((uiTime * (Active and 0.9 or 0.35)) % 2) - 1, 0)
	end

	if Active then
		local glow = 0.5 + 0.5 * math.sin(uiTime * 4)
		HeroGlowStroke.Transparency = 0.7 - 0.45 * glow
		statDot.Size = UDim2.fromOffset(7 + 2 * glow, 7 + 2 * glow)
		for i, pulse in ipairs(HeroPulses) do
			local phase = (uiTime * 0.9 + (i - 1) * 0.5) % 1
			local ringSize = 34 + phase * 28
			pulse.frame.Size = UDim2.fromOffset(ringSize, ringSize)
			pulse.stroke.Transparency = 1 - (1 - phase) * 0.7
		end
	else
		HeroGlowStroke.Transparency = 1
		statDot.Size = UDim2.fromOffset(7, 7)
		for _, pulse in ipairs(HeroPulses) do pulse.stroke.Transparency = 1 end
	end

	local shineLen = Active and 2.6 or 5
	local shineT = (uiTime % shineLen) / shineLen
	if shineT < 0.3 and not minimized then
		Shine.Visible = true
		Shine.Position = UDim2.fromOffset(-60 + (shineT / 0.3) * (WIN_W + 120), FULL_H / 2)
	else
		Shine.Visible = false
	end

	if minimized or not windowOpen then return end

	for _, e in ipairs(embers) do
		e.y = e.y - e.speed * dt * (Active and 2.2 or 1)
		if e.y < -6 then
			e.y = FULL_H + 6
			e.x = math.random(0, WIN_W)
		end
		e.frame.Position = UDim2.fromOffset(e.x + math.sin(uiTime * 1.3 + e.sway) * e.amp, e.y)
	end
end))

staggerIn(mainPage, 0.15)
TabsArea.Position = UDim2.new(0, 0, 0, HEADER_H - 12)
tween(TabsArea, 0.5, {Position = UDim2.new(0, 0, 0, HEADER_H)}, Enum.EasingStyle.Back)
Footer.Position = UDim2.new(0, 0, 0, HEADER_H + TABS_H + BODY_H + 14)
tween(Footer, 0.5, {Position = UDim2.new(0, 0, 0, HEADER_H + TABS_H + BODY_H)}, Enum.EasingStyle.Back)
tween(WinScale, 0.5, {Scale = 1}, Enum.EasingStyle.Back)
tween(BootFlash, 0.7, {BackgroundTransparency = 1})
task.delay(0.12, function() playSfx(SFX.Ping, {Volume = 0.4, Speed = 1.2}) end)

end
buildUI()
