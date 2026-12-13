local Config = {
	CustomTitle = "",
	FallbackTitle = "Executor",
	TextColor = Color3.fromRGB(240, 240, 245),
	DefaultHue = 0,
	DefaultSat = 0,
	DefaultVal = 0.06,
	WmAlpha = 0.18,
	MenuAlpha = 0.14,
	Categories = { "Main", "Combat", "Radio", "Visuals", "Player", "Settings" },
	ConfigFolder = "CleanWatermarkHUD_Configs",
	Songs = {}
}

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local CoreGui = game:GetService("CoreGui")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local ContentProvider = game:GetService("ContentProvider")
local MarketplaceService = game:GetService("MarketplaceService")
local Lighting = game:GetService("Lighting")
local LP = Players.LocalPlayer

local function getExecName()
	if Config.CustomTitle ~= "" then return Config.CustomTitle end
	for _, fn in ipairs({ identifyexecutor, getexecutorname }) do
		if type(fn) == "function" then
			local ok, n = pcall(fn)
			if ok and type(n) == "string" and n ~= "" then
				local s = n:match("^%s*(.-)%s*$")
				return s:lower():find("arceus", 1, true) and "Arceus" or s
			end
		end
	end
	return Config.FallbackTitle
end

local function getHudParent()
	if type(gethui) == "function" then
		local ok, ui = pcall(gethui)
		if ok and typeof(ui) == "Instance" then return ui end
	end
	local ok = pcall(function() local _ = CoreGui.Name end)
	return ok and CoreGui or LP:WaitForChild("PlayerGui")
end

local hudParent = getHudParent()
pcall(function() RunService:UnbindFromRenderStep("AspectRatio_HUD") end)
for _, p in ipairs({ hudParent, workspace }) do
	for _, n in ipairs({ "CleanWatermarkHUD", "CleanWatermarkRadioSound" }) do
		local o = p:FindFirstChild(n)
		if o then o:Destroy() end
	end
end

local conns = {}
local function bind(sig, fn)
	local c = sig:Connect(fn)
	table.insert(conns, c)
	return c
end

local function make(cls, props, par)
	local i = Instance.new(cls)
	for k, v in pairs(props) do i[k] = v end
	if par then i.Parent = par end
	return i
end

local function strokeCol(h, s, v)
	return Color3.fromHSV(h, s * math.min(1, v * 4), math.clamp(v + 0.18, 0.22, 1))
end

local initBg = Color3.fromHSV(Config.DefaultHue, Config.DefaultSat, Config.DefaultVal)
local initSt = strokeCol(Config.DefaultHue, Config.DefaultSat, Config.DefaultVal)

local ScreenGui = make("ScreenGui", {
	Name = "CleanWatermarkHUD",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling
}, hudParent)

-- 1. WATERMARK
local WmFrame = make("Frame", {
	Name = "Watermark",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -14, 0, 14),
	AutomaticSize = Enum.AutomaticSize.XY,
	BackgroundColor3 = initBg,
	BackgroundTransparency = Config.WmAlpha,
	BorderSizePixel = 0,
	Active = true,
	ZIndex = 20
}, ScreenGui)

make("UICorner", { CornerRadius = UDim.new(1, 0) }, WmFrame)
local WmStroke = make("UIStroke", { Color = initSt, Thickness = 1, Transparency = 0.35 }, WmFrame)
make("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }, WmFrame)
make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 10) }, WmFrame)

local function wmTxt(ord, txt, bold)
	return make("TextLabel", {
		LayoutOrder = ord,
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
		Text = txt,
		TextColor3 = Config.TextColor,
		Font = bold and Enum.Font.GothamBold or Enum.Font.GothamMedium,
		TextSize = 13,
		ZIndex = 21
	}, WmFrame)
end

wmTxt(1, getExecName(), true)
local TimeLbl = wmTxt(2, "00:00", false)
local FpsLbl = wmTxt(3, "60 fps", false)
local PingLbl = wmTxt(4, "0 ms", false)

-- AIMBOT FOV CIRCLE
local FovCircle = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(200, 200),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 1
}, ScreenGui)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, FovCircle)
local FovStroke = make("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 1.5, Transparency = 0.15 }, FovCircle)

-- RADIO DYNAMIC ISLAND
local IslandFrame = make("TextButton", {
	Name = "RadioIsland",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 8),
	Size = UDim2.fromOffset(36, 14),
	BackgroundColor3 = initBg,
	BackgroundTransparency = 0.08,
	BorderSizePixel = 0,
	Text = "",
	AutoButtonColor = false,
	ClipsDescendants = true,
	Visible = false,
	ZIndex = 22
}, ScreenGui)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, IslandFrame)
local IslandStroke = make("UIStroke", { Color = initSt, Thickness = 1, Transparency = 0.30 }, IslandFrame)

local islCoverWrap = make("Frame", {
	Position = UDim2.fromOffset(5, 5),
	Size = UDim2.fromOffset(24, 24),
	BackgroundColor3 = Color3.fromRGB(28, 28, 36),
	BorderSizePixel = 0,
	ZIndex = 23
}, IslandFrame)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, islCoverWrap)
make("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "♪", TextColor3 = Color3.fromRGB(165, 165, 185), Font = Enum.Font.GothamBold, TextSize = 12, ZIndex = 23 }, islCoverWrap)

local islCoverImg = make("ImageLabel", {
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Image = "",
	ScaleType = Enum.ScaleType.Crop,
	ZIndex = 24
}, islCoverWrap)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, islCoverImg)

local islTitleLbl = make("TextLabel", {
	Position = UDim2.fromOffset(35, 4),
	Size = UDim2.new(1, -67, 0, 14),
	BackgroundTransparency = 1,
	Text = "No Track",
	TextColor3 = Color3.new(1, 1, 1),
	Font = Enum.Font.GothamBold,
	TextSize = 10,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextTruncate = Enum.TextTruncate.AtEnd,
	ZIndex = 23
}, IslandFrame)

local islTimeLbl = make("TextLabel", {
	Position = UDim2.fromOffset(35, 18),
	Size = UDim2.new(1, -67, 0, 11),
	BackgroundTransparency = 1,
	Text = "0:00 / 0:00",
	TextColor3 = Color3.fromRGB(175, 175, 195),
	Font = Enum.Font.GothamMedium,
	TextSize = 9,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 23
}, IslandFrame)

local eqWrap = make("Frame", {
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -10, 0.5, 0),
	Size = UDim2.fromOffset(18, 16),
	BackgroundTransparency = 1,
	ZIndex = 23
}, IslandFrame)

local eqBars = {}
for i = 1, 4 do
	local bar = make("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, (i - 1) * 5, 0.5, 0),
		Size = UDim2.fromOffset(2.5, 4),
		BackgroundColor3 = Color3.fromRGB(235, 235, 245),
		BorderSizePixel = 0,
		ZIndex = 24
	}, eqWrap)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, bar)
	eqBars[i] = bar
end

-- 2. CLICKGUI MENU
local MenuContainer = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 10 }, ScreenGui)
local pW, pH, pGap = 142, 285, 8
local totalW = (#Config.Categories * pW) + ((#Config.Categories - 1) * pGap)

local MenuWrapper = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.5, 10),
	Size = UDim2.fromOffset(totalW, pH),
	BackgroundTransparency = 1,
	ZIndex = 10
}, MenuContainer)

local MenuScale = make("UIScale", { Scale = 1 }, MenuWrapper)
local function updateScale()
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	if vp.X <= 0 or vp.Y <= 0 then
		MenuScale.Scale = 1
	else
		MenuScale.Scale = math.clamp(math.min(1, (vp.X - 36) / totalW, (vp.Y - 96) / pH), 0.35, 1)
	end
end
updateScale()

local panels, strokes, dividers, tabs = {}, {}, {}, {}

for i, cat in ipairs(Config.Categories) do
	local p = make("Frame", {
		Name = cat .. "Panel",
		Size = UDim2.fromOffset(pW, pH),
		Position = UDim2.fromOffset((i - 1) * (pW + pGap), 0),
		BackgroundColor3 = initBg,
		BackgroundTransparency = Config.MenuAlpha,
		BorderSizePixel = 0,
		Active = true,
		ClipsDescendants = true,
		ZIndex = 11
	}, MenuWrapper)
	make("UICorner", { CornerRadius = UDim.new(0, 8) }, p)
	local st = make("UIStroke", { Color = initSt, Thickness = 1, Transparency = 0.35 }, p)

	local hdr = make("Frame", { Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, ZIndex = 12 }, p)
	make("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = cat, TextColor3 = Config.TextColor, Font = Enum.Font.GothamBold, TextSize = 13, ZIndex = 13 }, hdr)
	local div = make("Frame", { Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -1), BackgroundColor3 = initSt, BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 13 }, hdr)

	local cnt = make("ScrollingFrame", {
		Size = UDim2.new(1, 0, 1, -32),
		Position = UDim2.fromOffset(0, 32),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 2,
		ScrollBarImageColor3 = Color3.fromRGB(95, 95, 115),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ZIndex = 12
	}, p)
	make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 7), PaddingBottom = UDim.new(0, 8) }, cnt)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Vertical, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6) }, cnt)

	panels[i], strokes[i], dividers[i], tabs[cat] = p, st, div, cnt
end

-- 3. UI BUILDERS & CONFIG REGISTRY
local ctrls = {}
local hueKeys = {}
for i = 0, 6 do hueKeys[i + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6, 1, 1)) end
local rainbowSeq = ColorSequence.new(hueKeys)

local function addLabel(par, ord, title)
	local r = make("Frame", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, ZIndex = 13 }, par)
	make("TextLabel", { Size = UDim2.new(1, -22, 1, 0), BackgroundTransparency = 1, Text = title, TextColor3 = Color3.fromRGB(220, 220, 230), Font = Enum.Font.GothamBold, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 13 }, r)
	return r
end

local function addSep(par, ord)
	make("Frame", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Color3.fromRGB(65, 65, 80), BackgroundTransparency = 0.45, BorderSizePixel = 0, ZIndex = 13 }, par)
end

local function addSlider(par, ord, id, title, minV, maxV, defV, step, fmt, cb)
	local cur = defV
	local box = make("Frame", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, ZIndex = 13 }, par)
	local top = make("Frame", { Size = UDim2.new(1, 0, 0, 15), BackgroundTransparency = 1, ZIndex = 13 }, box)
	make("TextLabel", { Size = UDim2.new(1, -38, 1, 0), BackgroundTransparency = 1, Text = title, TextColor3 = Color3.fromRGB(220, 220, 230), Font = Enum.Font.GothamMedium, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 13 }, top)
	local vLbl = make("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 36, 1, 0), BackgroundTransparency = 1, Text = fmt and fmt(defV) or tostring(defV), TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 13 }, top)

	local trk = make("Frame", { Position = UDim2.fromOffset(0, 19), Size = UDim2.new(1, 0, 0, 8), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.86, BorderSizePixel = 0, Active = true, ZIndex = 14 }, box)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, trk)
	local a0 = math.clamp((defV - minV) / (maxV - minV), 0, 1)
	local fill = make("Frame", { Size = UDim2.fromScale(a0, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.25, BorderSizePixel = 0, ZIndex = 15 }, trk)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)
	local knob = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(a0, 0.5), Size = UDim2.fromOffset(11, 11), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 16 }, trk)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, knob)

	local function setV(v, fire)
		local c = math.clamp(v, minV, maxV)
		if step and step > 0 then c = math.floor(math.clamp(math.floor((c - minV) / step + 0.5) * step + minV, minV, maxV) * 100 + 0.5) / 100 end
		cur = c
		local sa = math.clamp((c - minV) / (maxV - minV), 0, 1)
		fill.Size, knob.Position, vLbl.Text = UDim2.fromScale(sa, 1), UDim2.fromScale(sa, 0.5), fmt and fmt(c) or tostring(c)
		if fire then cb(c) end
	end

	local sl, sInp
	local function fromX(x)
		if trk.AbsoluteSize.X > 0 then setV(minV + (maxV - minV) * math.clamp((x - trk.AbsolutePosition.X) / trk.AbsoluteSize.X, 0, 1), true) end
	end
	trk.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			sl, sInp, par.ScrollingEnabled = true, inp, false
			fromX(inp.Position.X)
		end
	end)
	bind(UIS.InputChanged, function(inp) if sl and inp == sInp then fromX(inp.Position.X) end end)
	bind(UIS.InputEnded, function(inp) if inp == sInp then sl, sInp, par.ScrollingEnabled = false, nil, true end end)
	if id then ctrls[id] = { get = function() return cur end, set = function(v) if type(v) == "number" then setV(v, true) end end } end
end

local function addToggle(par, ord, id, title, def, cb)
	local st = def or false
	local btn = make("TextButton", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 23), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = st and 0.72 or 0.88, BorderSizePixel = 0, Text = "", AutoButtonColor = false, ZIndex = 14 }, par)
	make("UICorner", { CornerRadius = UDim.new(0, 5) }, btn)
	local lbl = make("TextLabel", { Size = UDim2.new(1, -34, 1, 0), Position = UDim2.fromOffset(7, 0), BackgroundTransparency = 1, Text = title, TextColor3 = st and Color3.new(1, 1, 1) or Color3.fromRGB(185, 185, 200), Font = Enum.Font.GothamMedium, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 15 }, btn)
	local pill = make("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(22, 12), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = st and 0.35 or 0.80, BorderSizePixel = 0, ZIndex = 15 }, btn)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, pill)
	local knob = make("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = st and UDim2.new(1, -10, 0.5, 0) or UDim2.new(0, 2, 0.5, 0), Size = UDim2.fromOffset(8, 8), BackgroundColor3 = st and Color3.new(1, 1, 1) or Color3.fromRGB(160, 160, 175), BorderSizePixel = 0, ZIndex = 16 }, pill)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, knob)

	local function setS(v, fire)
		st = v and true or false
		btn.BackgroundTransparency = st and 0.72 or 0.88
		lbl.TextColor3 = st and Color3.new(1, 1, 1) or Color3.fromRGB(185, 185, 200)
		pill.BackgroundTransparency = st and 0.35 or 0.80
		knob.Position = st and UDim2.new(1, -10, 0.5, 0) or UDim2.new(0, 2, 0.5, 0)
		knob.BackgroundColor3 = st and Color3.new(1, 1, 1) or Color3.fromRGB(160, 160, 175)
		if fire then cb(st) end
	end

	btn.Activated:Connect(function() setS(not st, true) end)
	if id then ctrls[id] = { get = function() return st end, set = function(v) setS(v, true) end } end
end

local function addPicker(par, ord, id, title, bH, dH, dS, dV, onCol)
	local cH, cS, cV = dH, dS, dV
	local hdr = addLabel(par, ord, title)
	local prev = make("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(14, 14), BackgroundColor3 = Color3.fromHSV(cH, cS, cV), BorderSizePixel = 0, ZIndex = 14 }, hdr)
	make("UICorner", { CornerRadius = UDim.new(0, 4) }, prev)
	make("UIStroke", { Color = Color3.fromRGB(130, 130, 150), Thickness = 1 }, prev)

	local box = make("Frame", { LayoutOrder = ord + 1, Size = UDim2.new(1, 0, 0, bH), BackgroundColor3 = Color3.fromHSV(cH, 1, 1), BorderSizePixel = 0, Active = true, ClipsDescendants = true, ZIndex = 14 }, par)
	make("UICorner", { CornerRadius = UDim.new(0, 5) }, box)
	local sL = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 15 }, box)
	make("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }) }, sL)
	local vL = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 16 }, box)
	make("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) }) }, vL)

	local dot = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(cS, 1 - cV), Size = UDim2.fromOffset(8, 8), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.2, BorderSizePixel = 0, ZIndex = 17 }, box)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, dot)
	make("UIStroke", { Color = Color3.fromRGB(15, 15, 20), Thickness = 1.5 }, dot)

	local bar = make("Frame", { LayoutOrder = ord + 2, Size = UDim2.new(1, 0, 0, 12), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Active = true, ZIndex = 14 }, par)
	make("UICorner", { CornerRadius = UDim.new(0, 4) }, bar)
	make("UIGradient", { Color = rainbowSeq }, bar)
	local knob = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(cH, 0.5), Size = UDim2.new(0, 4, 1, 2), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 15 }, bar)

	local function sync()
		local col = Color3.fromHSV(cH, cS, cV)
		box.BackgroundColor3 = Color3.fromHSV(cH, 1, 1)
		dot.Position = UDim2.fromScale(cS, 1 - cV)
		knob.Position = UDim2.fromScale(cH, 0.5)
		prev.BackgroundColor3 = col
		onCol(col, cH, cS, cV)
	end

	if id then
		ctrls[id] = {
			get = function() return { h = cH, s = cS, v = cV } end,
			set = function(t)
				if type(t) == "table" and type(t.h) == "number" and type(t.s) == "number" and type(t.v) == "number" then
					cH, cS, cV = math.clamp(t.h, 0, 1), math.clamp(t.s, 0, 1), math.clamp(t.v, 0, 1)
					sync()
				end
			end
		}
	end

	local dB, dH2, pI
	box.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			dB, pI, par.ScrollingEnabled = true, inp, false
			cS = math.clamp((inp.Position.X - box.AbsolutePosition.X) / box.AbsoluteSize.X, 0, 1)
			cV = 1 - math.clamp((inp.Position.Y - box.AbsolutePosition.Y) / box.AbsoluteSize.Y, 0, 1)
			sync()
		end
	end)
	bar.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			dH2, pI, par.ScrollingEnabled = true, inp, false
			cH = math.clamp((inp.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
			sync()
		end
	end)
	bind(UIS.InputChanged, function(inp)
		if inp == pI then
			if dB and box.AbsoluteSize.X > 0 then
				cS = math.clamp((inp.Position.X - box.AbsolutePosition.X) / box.AbsoluteSize.X, 0, 1)
				cV = 1 - math.clamp((inp.Position.Y - box.AbsolutePosition.Y) / box.AbsoluteSize.Y, 0, 1)
				sync()
			elseif dH2 and bar.AbsoluteSize.X > 0 then
				cH = math.clamp((inp.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
				sync()
			end
		end
	end)
	bind(UIS.InputEnded, function(inp)
		if inp == pI then dB, dH2, pI, par.ScrollingEnabled = false, false, nil, true end
	end)
end

-- SHARED FLY PHYSICS HELPERS
local pState = { ws = 16, jp = 50, fs = 50, fly = false, inf = false, noclip = false, antifling = false }
local fGyro, fVel

local function getRoot(char)
	return char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso"))
end

local function stopFly()
	if fGyro then fGyro:Destroy() fGyro = nil end
	if fVel then fVel:Destroy() fVel = nil end
	local h = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
	if h then h.PlatformStand = false end
end

local function startFly()
	stopFly()
	local c = LP.Character
	local r = getRoot(c)
	local h = c and c:FindFirstChildOfClass("Humanoid")
	if not r or not h then return end
	h.PlatformStand = true
	fGyro = make("BodyGyro", { P = 9e4, maxTorque = Vector3.new(9e9, 9e9, 9e9), cframe = r.CFrame }, r)
	fVel = make("BodyVelocity", { velocity = Vector3.zero, maxForce = Vector3.new(9e9, 9e9, 9e9) }, r)
end

-- 4. OVERLAY FLY GUI (MAX SPEED 50, NON-OVERLAPPING WITH MENU)
local flyGuiState = { active = false, level = 1, up = false, down = false, min = false, frame = nil }

local function destroyFlyGui()
	flyGuiState.active = false
	flyGuiState.up = false
	flyGuiState.down = false
	if flyGuiState.frame then
		flyGuiState.frame:Destroy()
		flyGuiState.frame = nil
	end
	if not pState.fly then stopFly() end
end

local function injectFlyGui()
	destroyFlyGui()
	flyGuiState.level = 1
	flyGuiState.min = false

	local fg = make("Frame", {
		Name = "InjectedFlyGui",
		Position = UDim2.new(1, -210, 0, 48),
		Size = UDim2.fromOffset(196, 96),
		BackgroundTransparency = 1,
		Active = true,
		Visible = not MenuContainer.Visible,
		ZIndex = 2
	}, ScreenGui)
	flyGuiState.frame = fg

	local dragInp, dragStart, startPos, wasDragged = nil, nil, nil, false
	local function beginDrag(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			dragInp = inp
			dragStart = inp.Position
			startPos = fg.Position
			wasDragged = false
		end
	end
	fg.InputBegan:Connect(beginDrag)

	bind(UIS.InputChanged, function(inp)
		if dragInp and inp == dragInp then
			local d = inp.Position - dragStart
			if d.Magnitude > 5 then wasDragged = true end
			if wasDragged then
				fg.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
			end
		end
	end)
	bind(UIS.InputEnded, function(inp)
		if inp == dragInp then dragInp = nil end
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			flyGuiState.up = false
			flyGuiState.down = false
		end
	end)

	local topHdr = make("Frame", {
		Position = UDim2.fromOffset(56, 0),
		Size = UDim2.fromOffset(140, 30),
		BackgroundColor3 = Color3.fromRGB(22, 22, 26),
		BackgroundTransparency = 0.06,
		BorderSizePixel = 0,
		Active = true,
		ZIndex = 3
	}, fg)
	make("UICorner", { CornerRadius = UDim.new(0, 8) }, topHdr)
	make("UIStroke", { Color = Color3.fromRGB(52, 52, 62), Thickness = 1, Transparency = 0.25 }, topHdr)
	topHdr.InputBegan:Connect(beginDrag)

	make("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "FLY GUI V4",
		TextColor3 = Color3.fromRGB(240, 240, 248),
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		ZIndex = 4
	}, topHdr)

	local body = make("Frame", {
		Position = UDim2.fromOffset(0, 32),
		Size = UDim2.fromOffset(196, 64),
		BackgroundColor3 = Color3.fromRGB(22, 22, 26),
		BackgroundTransparency = 0.06,
		BorderSizePixel = 0,
		Active = true,
		ZIndex = 3
	}, fg)
	make("UICorner", { CornerRadius = UDim.new(0, 8) }, body)
	make("UIStroke", { Color = Color3.fromRGB(52, 52, 62), Thickness = 1, Transparency = 0.25 }, body)
	body.InputBegan:Connect(beginDrag)

	local collapsibles = {}
	local function makeCell(x, y, w, h, text, txtCol, bgCol, textSz, keepOnMin)
		local btn = make("TextButton", {
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(w, h),
			BackgroundColor3 = bgCol or Color3.fromRGB(30, 30, 36),
			BackgroundTransparency = 0.12,
			BorderSizePixel = 0,
			Text = text,
			TextColor3 = txtCol or Color3.new(1, 1, 1),
			Font = Enum.Font.GothamBold,
			TextSize = textSz or 11,
			AutoButtonColor = false,
			ZIndex = 4
		}, body)
		make("UICorner", { CornerRadius = UDim.new(0, 6) }, btn)
		btn.InputBegan:Connect(beginDrag)
		if not keepOnMin then table.insert(collapsibles, btn) end
		return btn
	end

	local upBtn = makeCell(3, 3, 53, 27, "▲ UP", Color3.fromRGB(115, 220, 130), nil, 10, false)
	local plusBtn = makeCell(59, 3, 32, 27, "+", Color3.new(1, 1, 1), nil, 14, false)
	local closeBtn = makeCell(94, 3, 40, 27, "X", Color3.fromRGB(238, 65, 65), nil, 12, true)
	local minBtn = makeCell(137, 3, 56, 27, "_", Color3.new(1, 1, 1), nil, 13, true)

	local downBtn = makeCell(3, 33, 53, 28, "▼ DOWN", Color3.fromRGB(238, 175, 70), nil, 10, false)
	local minusBtn = makeCell(59, 33, 32, 28, "-", Color3.new(1, 1, 1), nil, 15, false)
	local spdLbl = makeCell(94, 33, 40, 28, "1", Color3.new(1, 1, 1), nil, 12, false)
	local flyBtn = makeCell(137, 33, 56, 28, "FLY", Color3.new(1, 1, 1), nil, 11, false)

	upBtn.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			flyGuiState.up = true
		end
	end)
	downBtn.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			flyGuiState.down = true
		end
	end)

	plusBtn.Activated:Connect(function()
		if wasDragged then return end
		flyGuiState.level = math.min(50, flyGuiState.level + 1)
		spdLbl.Text = tostring(flyGuiState.level)
	end)
	minusBtn.Activated:Connect(function()
		if wasDragged then return end
		flyGuiState.level = math.max(1, flyGuiState.level - 1)
		spdLbl.Text = tostring(flyGuiState.level)
	end)

	flyBtn.Activated:Connect(function()
		if wasDragged then return end
		flyGuiState.active = not flyGuiState.active
		if flyGuiState.active then
			if pState.fly and ctrls["Fly"] then ctrls["Fly"].set(false) end
			flyBtn.Text = "UNFLY"
			flyBtn.BackgroundColor3 = Color3.fromRGB(238, 58, 38)
			startFly()
		else
			flyBtn.Text = "FLY"
			flyBtn.BackgroundColor3 = Color3.fromRGB(30, 30, 36)
			if not pState.fly then stopFly() end
		end
	end)

	closeBtn.Activated:Connect(function()
		if wasDragged then return end
		destroyFlyGui()
	end)

	minBtn.Activated:Connect(function()
		if wasDragged then return end
		flyGuiState.min = not flyGuiState.min
		if flyGuiState.min then
			body.Position = UDim2.fromOffset(91, 32)
			body.Size = UDim2.fromOffset(105, 33)
			closeBtn.Position = UDim2.fromOffset(3, 3)
			minBtn.Position = UDim2.fromOffset(46, 3)
			fg.Size = UDim2.fromOffset(196, 65)
		else
			body.Position = UDim2.fromOffset(0, 32)
			body.Size = UDim2.fromOffset(196, 64)
			closeBtn.Position = UDim2.fromOffset(94, 3)
			minBtn.Position = UDim2.fromOffset(137, 3)
			fg.Size = UDim2.fromOffset(196, 96)
		end
		for _, cell in ipairs(collapsibles) do
			cell.Visible = not flyGuiState.min
		end
	end)
end

-- PING OPTIMIZATION & FPS BOOST (NO TEXTURE MODIFICATION)
local pingOptOn = false
local sLag, sPhys, sInterp, sSendRate

local function setPingOptimization(on)
	pingOptOn = on
	if on then
		pcall(function() sLag = settings().Network.IncomingReplicationLag settings().Network.IncomingReplicationLag = 0 end)
		pcall(function() sSendRate = settings().Network.SendRate settings().Network.SendRate = 120 end)
		pcall(function() sPhys = settings().Physics.PhysicsEnvironmentalThrottle settings().Physics.PhysicsEnvironmentalThrottle = Enum.EnviromentalPhysicsThrottle.Skip end)
		pcall(function() sInterp = workspace.InterpolationThrottling workspace.InterpolationThrottling = Enum.InterpolationThrottlingMode.Disabled end)
		pcall(function() if type(setfflag) == "function" then setfflag("DFIntTaskSchedulerTargetFps", "999") end end)
	else
		if sLag ~= nil then pcall(function() settings().Network.IncomingReplicationLag = sLag end) end
		if sSendRate ~= nil then pcall(function() settings().Network.SendRate = sSendRate end) end
		if sPhys ~= nil then pcall(function() settings().Physics.PhysicsEnvironmentalThrottle = sPhys end) end
		if sInterp ~= nil then pcall(function() workspace.InterpolationThrottling = sInterp end) end
	end
end

local fpsBoostOn, fpsSaved, fpsConn = false, {}, nil
local oShad, oFog, oQual, oTerrain = Lighting.GlobalShadows, Lighting.FogEnd, nil, nil

local function boostObjNoTextures(o)
	if o:IsA("Decal") or o:IsA("Texture") or o:IsA("SurfaceAppearance") or o:IsA("MaterialVariant") then
		return
	end
	if o:IsA("ParticleEmitter") or o:IsA("Trail") or o:IsA("Beam") or o:IsA("Fire") or o:IsA("Smoke") or o:IsA("Sparkles") or o:IsA("PostEffect") or o:IsA("PointLight") or o:IsA("SpotLight") or o:IsA("SurfaceLight") then
		if fpsSaved[o] == nil then fpsSaved[o] = o.Enabled end
		o.Enabled = false
	elseif o:IsA("Explosion") then
		if fpsSaved[o] == nil then fpsSaved[o] = o.Visible end
		o.Visible = false
	elseif o:IsA("BasePart") then
		if fpsSaved[o] == nil then fpsSaved[o] = o.CastShadow end
		o.CastShadow = false
		if o:IsA("MeshPart") then
			pcall(function()
				if fpsSaved[o .. "_rf"] == nil then fpsSaved[o .. "_rf"] = o.RenderFidelity end
				o.RenderFidelity = Enum.RenderFidelity.Performance
			end)
		end
	end
end

local function setFpsBoost(on)
	fpsBoostOn = on
	if on then
		oShad, oFog = Lighting.GlobalShadows, Lighting.FogEnd
		Lighting.GlobalShadows, Lighting.FogEnd = false, 9e9
		pcall(function()
			oQual = settings().Rendering.QualityLevel
			settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
		end)
		pcall(function()
			local t = workspace:FindFirstChildOfClass("Terrain")
			if t then
				oTerrain = { t.WaterWaveSize, t.WaterWaveSpeed, t.WaterReflectance, t.WaterTransparency }
				t.WaterWaveSize, t.WaterWaveSpeed, t.WaterReflectance, t.WaterTransparency = 0, 0, 0, 0
			end
		end)
		for _, o in ipairs(Lighting:GetDescendants()) do boostObjNoTextures(o) end
		for _, o in ipairs(workspace:GetDescendants()) do boostObjNoTextures(o) end
		if fpsConn then fpsConn:Disconnect() end
		fpsConn = workspace.DescendantAdded:Connect(function(o)
			if fpsBoostOn then boostObjNoTextures(o) end
		end)
	else
		if fpsConn then fpsConn:Disconnect() fpsConn = nil end
		Lighting.GlobalShadows, Lighting.FogEnd = oShad, oFog
		if oQual then pcall(function() settings().Rendering.QualityLevel = oQual end) end
		if oTerrain then
			pcall(function()
				local t = workspace:FindFirstChildOfClass("Terrain")
				if t then
					t.WaterWaveSize, t.WaterWaveSpeed, t.WaterReflectance, t.WaterTransparency = oTerrain[1], oTerrain[2], oTerrain[3], oTerrain[4]
				end
			end)
			oTerrain = nil
		end
		for o, v in pairs(fpsSaved) do
			if typeof(o) == "Instance" and o.Parent then
				pcall(function()
					if o:IsA("BasePart") then
						o.CastShadow = v
						if o:IsA("MeshPart") and fpsSaved[o .. "_rf"] ~= nil then
							o.RenderFidelity = fpsSaved[o .. "_rf"]
						end
					elseif o:IsA("Explosion") then
						o.Visible = v
					else
						o.Enabled = v
					end
				end)
			end
		end
		table.clear(fpsSaved)
	end
end

-- 5. MAIN TAB (STATS + PING OPTIMIZATION + FPS BOOST + INJECTORS)
local mainFpsLbl, mainPingLbl, mainSrvLbl, mainPlaceLbl
do
	local mTab = tabs["Main"]

	local function statCard(ord, title, initVal)
		local c = make("Frame", {
			LayoutOrder = ord,
			Size = UDim2.new(1, 0, 0, 33),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.90,
			BorderSizePixel = 0,
			ZIndex = 13
		}, mTab)
		make("UICorner", { CornerRadius = UDim.new(0, 5) }, c)
		make("TextLabel", {
			Position = UDim2.fromOffset(8, 3),
			Size = UDim2.new(1, -16, 0, 12),
			BackgroundTransparency = 1,
			Text = title,
			TextColor3 = Color3.fromRGB(165, 165, 180),
			Font = Enum.Font.GothamMedium,
			TextSize = 10,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 14
		}, c)
		return make("TextLabel", {
			Position = UDim2.fromOffset(8, 15),
			Size = UDim2.new(1, -16, 0, 15),
			BackgroundTransparency = 1,
			Text = initVal,
			TextColor3 = Color3.new(1, 1, 1),
			Font = Enum.Font.GothamBold,
			TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 14
		}, c)
	end

	mainFpsLbl = statCard(1, "My FPS", "60")
	mainPingLbl = statCard(2, "My Ping", "0")
	mainSrvLbl = statCard(3, "Server Info", #Players:GetPlayers() .. "/" .. Players.MaxPlayers)
	mainPlaceLbl = statCard(4, "Place Info (Online)", "...")

	task.spawn(function()
		while ScreenGui and ScreenGui.Parent do
			local updated = false
			if game.PlaceId > 0 then
				local ok, raw = pcall(function()
					return game:HttpGet("https://games.roblox.com/v1/games?universeIds=" .. tostring(game.GameId))
				end)
				if ok and type(raw) == "string" then
					local dOk, dec = pcall(function() return HttpService:JSONDecode(raw) end)
					if dOk and type(dec) == "table" and type(dec.data) == "table" and dec.data[1] and type(dec.data[1].playing) == "number" then
						mainPlaceLbl.Text = tostring(dec.data[1].playing)
						updated = true
					end
				end
			end
			if not updated and mainPlaceLbl.Text == "..." then
				mainPlaceLbl.Text = tostring(#Players:GetPlayers())
			end
			task.wait(10)
		end
	end)

	addSep(mTab, 5)
	addToggle(mTab, 6, "PingOptimization", "Ping Optimization", false, setPingOptimization)
	addToggle(mTab, 7, "FpsBoost", "Fps Boost", false, setFpsBoost)
	addSep(mTab, 8)

	local function makeActionBtn(ord, text, fn)
		local b = make("TextButton", {
			LayoutOrder = ord,
			Size = UDim2.new(1, 0, 0, 24),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.82,
			BorderSizePixel = 0,
			Text = text,
			TextColor3 = Color3.new(1, 1, 1),
			Font = Enum.Font.GothamBold,
			TextSize = 10,
			ZIndex = 14
		}, mTab)
		make("UICorner", { CornerRadius = UDim.new(0, 5) }, b)
		b.Activated:Connect(function() fn(b) end)
	end

	local function loadExternal(btn, baseText, urls)
		if btn.Text == "Loading..." then return end
		btn.Text = "Loading..."
		task.spawn(function()
			local okRun = false
			for _, u in ipairs(urls) do
				local ok, src = pcall(function() return game:HttpGet(u) end)
				if ok and type(src) == "string" and #src > 10 then
					local fn = loadstring(src)
					if type(fn) == "function" then
						task.spawn(fn)
						okRun = true
						break
					end
				end
			end
			btn.Text = okRun and "Injected!" or "Failed"
			task.wait(1.5)
			if btn and btn.Parent then btn.Text = baseText end
		end)
	end

	makeActionBtn(9, "Inject Fly Gui", function()
		injectFlyGui()
	end)

	makeActionBtn(10, "Inject Infinite Yield", function(b)
		loadExternal(b, "Inject Infinite Yield", {
			"https://raw.githubusercontent.com/EdgeIY/infiniteyield/master/source"
		})
	end)

	makeActionBtn(11, "Inject Dex", function(b)
		loadExternal(b, "Inject Dex", {
			"https://raw.githubusercontent.com/infyiff/backup/main/dex.lua",
			"https://raw.githubusercontent.com/Babyhamsta/RBLX_Scripts/main/Universal/BypassedDarkDexV3.lua"
		})
	end)
end

-- 6. COMBAT TAB (AIMBOT + AIMBOT CIRCLE + FILL + OPACITY + COLOR PALETTE)
local aimOn, showCircle, fillCircle = false, false, false
local circleRadius, fillStrength = 100, 0.25
local circleColor = Color3.new(1, 1, 1)
local lockedTarget, unmagnetUntil, flickInput = nil, 0, nil

local function updateFovStyle()
	FovCircle.Visible = showCircle
	FovCircle.Size = UDim2.fromOffset(circleRadius * 2, circleRadius * 2)
	FovCircle.BackgroundColor3 = circleColor
	FovStroke.Color = circleColor
	FovCircle.BackgroundTransparency = fillCircle and (1 - fillStrength) or 1
end

do
	local cTab = tabs["Combat"]
	addToggle(cTab, 1, "Aimbot", "Aimbot", false, function(on)
		aimOn = on
		if not on then lockedTarget = nil end
	end)
	addToggle(cTab, 2, "ShowAimbotCircle", "Show Aimbot Circle", false, function(on)
		showCircle = on
		updateFovStyle()
	end)
	addSlider(cTab, 3, "AimbotCircleSize", "Circle Size", 30, 300, 100, 1, nil, function(v)
		circleRadius = v
		updateFovStyle()
	end)
	addToggle(cTab, 4, "FillAimbotCircle", "Заливать Круг Аимбота", false, function(on)
		fillCircle = on
		updateFovStyle()
	end)
	addSlider(cTab, 5, "AimbotFillOpacity", "Сила Заливки Круга Аимбот", 0.05, 0.95, 0.25, 0.05, function(v)
		return math.floor(v * 100 + 0.5) .. "%"
	end, function(v)
		fillStrength = v
		updateFovStyle()
	end)
	addSep(cTab, 6)
	addColorPicker(cTab, 7, "AimbotCircleColor", "Aimbot Circle Color", 54, 0, 0, 1, function(col)
		circleColor = col
		updateFovStyle()
	end)
end

bind(UIS.InputChanged, function(inp)
	if aimOn and (inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseMovement) then
		if lockedTarget and inp.Delta.Magnitude >= 95 then
			lockedTarget, flickInput, unmagnetUntil = nil, inp, os.clock() + 0.22
		elseif inp == flickInput and inp.Delta.Magnitude >= 35 then
			unmagnetUntil = os.clock() + 0.12
		end
	end
end)
bind(UIS.InputEnded, function(inp) if inp == flickInput then flickInput = nil end end)

local rayP = RaycastParams.new()
rayP.FilterType = Enum.RaycastFilterType.Exclude
local function isVis(cam, char, part)
	local f = {}
	if LP.Character then table.insert(f, LP.Character) end
	rayP.FilterDescendantsInstances = f
	local hit = workspace:Raycast(cam.CFrame.Position, part.Position - cam.CFrame.Position, rayP)
	return hit == nil or hit.Instance:IsDescendantOf(char)
end

local function getAimTarget(cam)
	local ctr = cam.ViewportSize * 0.5
	if lockedTarget and lockedTarget.Parent then
		local ch = lockedTarget.Parent
		local hm = ch:FindFirstChildOfClass("Humanoid")
		if hm and hm.Health > 0 and not ch:FindFirstChildOfClass("ForceField") then
			local sp, on = cam:WorldToViewportPoint(lockedTarget.Position)
			if on and sp.Z > 0 and (Vector2.new(sp.X, sp.Y) - ctr).Magnitude <= circleRadius * 1.25 and isVis(cam, ch, lockedTarget) then
				return lockedTarget
			end
		end
	end
	local best, bestD = nil, circleRadius
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LP and p.Character then
			local hm = p.Character:FindFirstChildOfClass("Humanoid")
			local pt = p.Character:FindFirstChild("Head") or p.Character:FindFirstChild("HumanoidRootPart")
			if hm and pt and hm.Health > 0 and not p.Character:FindFirstChildOfClass("ForceField") then
				local sp, on = cam:WorldToViewportPoint(pt.Position)
				if on and sp.Z > 0 then
					local d = (Vector2.new(sp.X, sp.Y) - ctr).Magnitude
					if d <= bestD and isVis(cam, p.Character, pt) then bestD, best = d, pt end
				end
			end
		end
	end
	return best
end

-- 7. RADIO TAB & RADIO ISLAND
local radioSound = make("Sound", {
	Name = "CleanWatermarkRadioSound",
	Volume = 0.7,
	Looped = false
}, workspace)

local curSongIdx = 1
local autoPlayAgain = false
local radioIslandOn = false
local islandShown = false
local hasStartedSong = false
local shouldPlay = false
local isPaused = false
local isLoading = false
local loadFailed = false
local loadToken = 0
local seeking = false

local seekFill, seekKnob, timePosLbl, statusLbl

local function fmtTime(s)
	s = math.max(0, math.floor(s or 0))
	return string.format("%d:%02d", math.floor(s / 60), s % 60)
end

local function replayTrackNow()
	if radioSound.SoundId == "" or isLoading or loadFailed then return end
	hasStartedSong = true
	shouldPlay = true
	isPaused = false
	radioSound.TimePosition = 0
	radioSound:Play()
end

local function setIslandVisible(show)
	if show == islandShown then return end
	islandShown = show
	if show then
		IslandFrame.Visible = true
		TweenService:Create(IslandFrame, TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Size = UDim2.fromOffset(182, 34),
			Position = UDim2.new(0.5, 0, 0, 10)
		}):Play()
	else
		local tw = TweenService:Create(IslandFrame, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Size = UDim2.fromOffset(36, 14),
			Position = UDim2.new(0.5, 0, 0, 6)
		})
		tw:Play()
		tw.Completed:Connect(function()
			if not islandShown and IslandFrame then
				IslandFrame.Visible = false
			end
		end)
	end
end

IslandFrame.Activated:Connect(function()
	if not hasStartedSong or radioSound.SoundId == "" then return end
	if radioSound.IsPlaying then
		shouldPlay = false
		isPaused = true
		radioSound:Pause()
	else
		shouldPlay = true
		isPaused = false
		local len = radioSound.TimeLength
		if len > 0 and radioSound.TimePosition >= len - 0.1 then
			radioSound.TimePosition = 0
		end
		radioSound:Resume()
		if not radioSound.IsPlaying then
			radioSound:Play()
		end
	end
end)

do
	local rTab = tabs["Radio"]
	local firstSong = Config.Songs[1]

	local card = make("Frame", {
		LayoutOrder = 1,
		Size = UDim2.new(1, 0, 0, 96),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.90,
		BorderSizePixel = 0,
		ZIndex = 13
	}, rTab)
	make("UICorner", { CornerRadius = UDim.new(0, 6) }, card)

	local coverWrap = make("Frame", {
		Position = UDim2.fromOffset(6, 6),
		Size = UDim2.fromOffset(40, 40),
		BackgroundColor3 = Color3.fromRGB(28, 28, 36),
		BorderSizePixel = 0,
		ZIndex = 14
	}, card)
	make("UICorner", { CornerRadius = UDim.new(0, 5) }, coverWrap)
	make("UIStroke", { Color = Color3.fromRGB(80, 80, 95), Thickness = 1, Transparency = 0.4 }, coverWrap)

	make("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "♪",
		TextColor3 = Color3.fromRGB(160, 160, 180),
		Font = Enum.Font.GothamBold,
		TextSize = 18,
		ZIndex = 14
	}, coverWrap)

	local coverImg = make("ImageLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Image = firstSong and ("rbxthumb://type=Asset&id=" .. firstSong.id .. "&w=150&h=150") or "",
		ScaleType = Enum.ScaleType.Crop,
		ZIndex = 15
	}, coverWrap)
	make("UICorner", { CornerRadius = UDim.new(0, 5) }, coverImg)

	local songTitleLbl = make("TextLabel", {
		Position = UDim2.fromOffset(52, 7),
		Size = UDim2.new(1, -58, 0, 14),
		BackgroundTransparency = 1,
		Text = firstSong and firstSong.name or "No Track",
		TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 14
	}, card)

	statusLbl = make("TextLabel", {
		Position = UDim2.fromOffset(52, 22),
		Size = UDim2.new(1, -58, 0, 11),
		BackgroundTransparency = 1,
		Text = "Stopped",
		TextColor3 = Color3.fromRGB(165, 165, 180),
		Font = Enum.Font.GothamMedium,
		TextSize = 9,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 14
	}, card)

	timePosLbl = make("TextLabel", {
		Position = UDim2.fromOffset(52, 34),
		Size = UDim2.new(1, -58, 0, 11),
		BackgroundTransparency = 1,
		Text = "0:00 / 0:00",
		TextColor3 = Color3.fromRGB(195, 195, 210),
		Font = Enum.Font.GothamMedium,
		TextSize = 9,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 14
	}, card)

	local seekHit = make("Frame", {
		Position = UDim2.fromOffset(6, 51),
		Size = UDim2.new(1, -12, 0, 14),
		BackgroundTransparency = 1,
		Active = true,
		ZIndex = 14
	}, card)

	local seekTrk = make("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.new(1, 0, 0, 5),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.85,
		BorderSizePixel = 0,
		ZIndex = 14
	}, seekHit)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, seekTrk)

	seekFill = make("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		ZIndex = 15
	}, seekTrk)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, seekFill)

	seekKnob = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromOffset(9, 9),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = 16
	}, seekTrk)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, seekKnob)

	local seekInp
	local function seekFromX(x)
		if seekTrk.AbsoluteSize.X <= 0 then return end
		local a = math.clamp((x - seekTrk.AbsolutePosition.X) / seekTrk.AbsoluteSize.X, 0, 1)
		seekFill.Size = UDim2.fromScale(a, 1)
		seekKnob.Position = UDim2.fromScale(a, 0.5)
		if radioSound.TimeLength > 0 then
			radioSound.TimePosition = a * radioSound.TimeLength
		end
	end

	seekHit.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			seeking, seekInp, rTab.ScrollingEnabled = true, inp, false
			seekFromX(inp.Position.X)
		end
	end)
	bind(UIS.InputChanged, function(inp)
		if seeking and inp == seekInp then seekFromX(inp.Position.X) end
	end)
	bind(UIS.InputEnded, function(inp)
		if inp == seekInp then seeking, seekInp, rTab.ScrollingEnabled = false, nil, true end
	end)

	local btnRow = make("Frame", {
		Position = UDim2.fromOffset(6, 69),
		Size = UDim2.new(1, -12, 0, 21),
		BackgroundTransparency = 1,
		ZIndex = 14
	}, card)

	local function makeCtrlBtn(pos, label, fn)
		local b = make("TextButton", {
			Position = pos,
			Size = UDim2.fromScale(0.48, 1),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.82,
			BorderSizePixel = 0,
			Text = label,
			TextColor3 = Color3.new(1, 1, 1),
			Font = Enum.Font.GothamBold,
			TextSize = 10,
			ZIndex = 15
		}, btnRow)
		make("UICorner", { CornerRadius = UDim.new(0, 5) }, b)
		b.Activated:Connect(fn)
	end

	local idBox = make("TextBox", {
		LayoutOrder = 6,
		Size = UDim2.new(1, 0, 0, 21),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.88,
		BorderSizePixel = 0,
		Text = firstSong and firstSong.id or "",
		PlaceholderText = "Audio ID...",
		TextColor3 = Color3.new(1, 1, 1),
		PlaceholderColor3 = Color3.fromRGB(145, 145, 160),
		Font = Enum.Font.GothamMedium,
		TextSize = 10,
		ClearTextOnFocus = false,
		ZIndex = 14
	}, rTab)
	make("UICorner", { CornerRadius = UDim.new(0, 5) }, idBox)
	make("UIPadding", { PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7) }, idBox)

	local songBtns = {}
	local function playAssetId(rawId, displayName, autoStart)
		local cleanId = tostring(rawId):match("%d+")
		if not cleanId then return end

		loadToken += 1
		local tok = loadToken
		shouldPlay = false
		isPaused = false
		loadFailed = false
		isLoading = true

		local title = displayName or ("ID: " .. cleanId)
		local thumb = "rbxthumb://type=Asset&id=" .. cleanId .. "&w=150&h=150"
		songTitleLbl.Text = title
		islTitleLbl.Text = title
		coverImg.Image = thumb
		islCoverImg.Image = thumb
		idBox.Text = cleanId
		seekFill.Size = UDim2.fromScale(0, 1)
		seekKnob.Position = UDim2.fromScale(0, 0.5)

		radioSound:Stop()
		radioSound.SoundId = "rbxassetid://" .. cleanId
		radioSound.TimePosition = 0

		if not displayName then
			task.spawn(function()
				local ok, info = pcall(function()
					return MarketplaceService:GetProductInfo(tonumber(cleanId))
				end)
				if loadToken == tok and ok and type(info) == "table" and type(info.Name) == "string" and info.Name ~= "" then
					songTitleLbl.Text = info.Name
					islTitleLbl.Text = info.Name
				end
			end)
		end

		task.spawn(function()
			pcall(function()
				ContentProvider:PreloadAsync({ radioSound })
			end)
			if loadToken ~= tok then return end
			isLoading = false
			if radioSound.TimeLength <= 0 and not radioSound.IsLoaded then
				loadFailed = true
			elseif autoStart then
				hasStartedSong = true
				shouldPlay = true
				radioSound:Play()
			end
		end)
	end

	local function selectSong(idx, autoStart)
		local song = Config.Songs[idx]
		if not song then return end
		curSongIdx = idx
		for i, entry in ipairs(songBtns) do
			local act = (i == idx)
			entry.btn.BackgroundTransparency = act and 0.65 or 0.88
			entry.lbl.TextColor3 = act and Color3.new(1, 1, 1) or Color3.fromRGB(175, 175, 190)
			entry.dot.BackgroundTransparency = act and 0 or 0.75
		end
		playAssetId(song.id, song.name, autoStart)
	end

	idBox.FocusLost:Connect(function()
		local cleanId = idBox.Text:match("%d+")
		if cleanId then
			local matchedName = nil
			for _, s in ipairs(Config.Songs) do
				if s.id == cleanId then matchedName = s.name break end
			end
			playAssetId(cleanId, matchedName, true)
		end
	end)

	makeCtrlBtn(UDim2.fromScale(0, 0), "Stop", function()
		shouldPlay = false
		if radioSound.IsPlaying then
			radioSound:Pause()
			isPaused = true
		else
			radioSound:Stop()
			isPaused = false
		end
	end)

	makeCtrlBtn(UDim2.fromScale(0.52, 0), "Continue", function()
		if radioSound.SoundId == "" then
			local cleanId = idBox.Text:match("%d+")
			if cleanId then
				playAssetId(cleanId, nil, true)
			elseif Config.Songs[curSongIdx] then
				selectSong(curSongIdx, true)
			end
		elseif radioSound.TimeLength <= 0 and not radioSound.IsLoaded then
			playAssetId(idBox.Text, songTitleLbl.Text, true)
		else
			hasStartedSong = true
			shouldPlay = true
			isPaused = false
			local len = radioSound.TimeLength
			if len > 0 and radioSound.TimePosition >= len - 0.1 then
				radioSound.TimePosition = 0
			end
			radioSound:Resume()
			if not radioSound.IsPlaying then
				radioSound:Play()
			end
		end
	end)

	addSlider(rTab, 2, "RadioVolume", "Volume", 0, 100, 70, 1, function(v)
		return tostring(v) .. "%"
	end, function(v)
		radioSound.Volume = v / 100
	end)

	addToggle(rTab, 3, "AutoPlayAgain", "Auto Play Again", false, function(on)
		autoPlayAgain = on
	end)

	addToggle(rTab, 4, "RadioIsland", "Radio Island", false, function(on)
		radioIslandOn = on
		setIslandVisible(on and hasStartedSong)
	end)

	bind(radioSound.Ended, function()
		if autoPlayAgain and shouldPlay then
			task.defer(replayTrackNow)
		else
			shouldPlay = false
			isPaused = false
		end
	end)

	addSep(rTab, 5)
end

-- 8. VISUALS TAB (ASPECT RATIO + NO SHADOWS + FULLBRIGHT)
local aspectVal = 1
local noShadowsOn = false
local fullbrightOn = false
local savedCastShadows = {}
local shadowConn = nil
local origLighting = {
	Brightness = Lighting.Brightness,
	ClockTime = Lighting.ClockTime,
	FogEnd = Lighting.FogEnd,
	GlobalShadows = Lighting.GlobalShadows,
	Ambient = Lighting.Ambient,
	OutdoorAmbient = Lighting.OutdoorAmbient
}
local addedFullbrightEffect = nil

local function applyNoShadowPart(o)
	if o:IsA("BasePart") and savedCastShadows[o] == nil then
		savedCastShadows[o] = o.CastShadow
		o.CastShadow = false
	end
end

local function setNoShadows(on)
	noShadowsOn = on
	if on then
		Lighting.GlobalShadows = false
		for _, o in ipairs(workspace:GetDescendants()) do
			applyNoShadowPart(o)
		end
		if shadowConn then shadowConn:Disconnect() end
		shadowConn = workspace.DescendantAdded:Connect(function(o)
			if noShadowsOn then applyNoShadowPart(o) end
		end)
	else
		if shadowConn then shadowConn:Disconnect() shadowConn = nil end
		for pt, prev in pairs(savedCastShadows) do
			if pt and pt.Parent then
				pcall(function() pt.CastShadow = prev end)
			end
		end
		table.clear(savedCastShadows)
		if not fullbrightOn then
			Lighting.GlobalShadows = origLighting.GlobalShadows
		end
	end
end

local function setFullbright(on)
	fullbrightOn = on
	if on then
		Lighting.Brightness = 2
		Lighting.ClockTime = 14
		Lighting.FogEnd = 1e5
		Lighting.GlobalShadows = false
		Lighting.Ambient = Color3.new(1, 1, 1)
		Lighting.OutdoorAmbient = Color3.new(1, 1, 1)
		if not addedFullbrightEffect or not addedFullbrightEffect.Parent then
			addedFullbrightEffect = make("ColorCorrectionEffect", {
				Name = "CleanWatermarkFullbright",
				Brightness = 0.08,
				Contrast = 0.05
			}, Lighting)
		end
	else
		if addedFullbrightEffect then
			addedFullbrightEffect:Destroy()
			addedFullbrightEffect = nil
		end
		Lighting.Brightness = origLighting.Brightness
		Lighting.ClockTime = origLighting.ClockTime
		Lighting.FogEnd = origLighting.FogEnd
		Lighting.Ambient = origLighting.Ambient
		Lighting.OutdoorAmbient = origLighting.OutdoorAmbient
		Lighting.GlobalShadows = noShadowsOn and false or origLighting.GlobalShadows
	end
end

do
	local vTab = tabs["Visuals"]
	addSlider(vTab, 1, "AspectRatio", "Aspect Ratio", 0.5, 1.5, 1, 0.05, function(v)
		return string.format("%.2f", v)
	end, function(v)
		aspectVal = v
	end)
	addToggle(vTab, 2, "NoShadows", "No Shadows", false, setNoShadows)
	addToggle(vTab, 3, "Fullbright", "Fullbright", false, setFullbright)
end

RunService:BindToRenderStep("AspectRatio_HUD", Enum.RenderPriority.Camera.Value + 1, function()
	if aspectVal ~= 1 then
		local cam = workspace.CurrentCamera
		if cam then
			cam.CFrame = cam.CFrame * CFrame.new(0, 0, 0, 1, 0, 0, 0, aspectVal, 0, 0, 0, 1)
		end
	end
end)

-- 9. PLAYER TAB
local function restoreCol(c)
	if not c then return end
	for _, pt in ipairs(c:GetDescendants()) do
		if pt:IsA("BasePart") and (pt.Name == "Torso" or pt.Name == "UpperTorso" or pt.Name == "LowerTorso" or pt.Name == "HumanoidRootPart" or pt.Name == "Head") then
			pt.CanCollide = true
		end
	end
end

do
	local pTab = tabs["Player"]
	addSlider(pTab, 1, "WalkSpeed", "WalkSpeed", 16, 50, 16, 1, nil, function(v)
		pState.ws = v
		local h = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
		if h then h.WalkSpeed = v end
	end)
	addSlider(pTab, 2, "JumpPower", "Jump Power", 50, 100, 50, 1, nil, function(v)
		pState.jp = v
		local h = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
		if h then
			h.UseJumpPower = true
			h.JumpPower = v
		end
	end)
	addSlider(pTab, 3, "FlySpeed", "FlySpeed", 50, 200, 50, 1, nil, function(v)
		pState.fs = v
	end)
	addSep(pTab, 4)
	addToggle(pTab, 5, "Fly", "Fly", false, function(on)
		pState.fly = on
		if on then
			if flyGuiState.active then destroyFlyGui() end
			startFly()
		elseif not flyGuiState.active then
			stopFly()
		end
	end)
	addToggle(pTab, 6, "InfinityJump", "Infinity Jump", false, function(on)
		pState.inf = on
	end)
	addToggle(pTab, 7, "Noclip", "Noclip", false, function(on)
		pState.noclip = on
		if not on then restoreCol(LP.Character) end
	end)
	addToggle(pTab, 8, "AntiFling", "Anti Fling", false, function(on)
		pState.antifling = on
		if not on then
			for _, p in ipairs(Players:GetPlayers()) do
				if p ~= LP then restoreCol(p.Character) end
			end
		end
	end)
end

bind(UIS.JumpRequest, function()
	if pState.inf and not pState.fly and not flyGuiState.active then
		local h = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
		if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
	end
end)

bind(RunService.Stepped, function()
	if pState.noclip and LP.Character then
		for _, pt in ipairs(LP.Character:GetDescendants()) do
			if pt:IsA("BasePart") then pt.CanCollide = false end
		end
	end
	if pState.antifling then
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LP and p.Character then
				for _, pt in ipairs(p.Character:GetDescendants()) do
					if pt:IsA("BasePart") then
						pt.CanCollide = false
						if pt.AssemblyAngularVelocity.Magnitude > 50 then pt.AssemblyAngularVelocity = Vector3.zero end
						if pt.AssemblyLinearVelocity.Magnitude > 120 then pt.AssemblyLinearVelocity = Vector3.zero end
					end
				end
			end
		end
	end
end)

bind(LP.CharacterAdded, function(c)
	local h = c:WaitForChild("Humanoid", 5)
	if h then
		h.WalkSpeed = pState.ws
		h.UseJumpPower = true
		h.JumpPower = pState.jp
	end
	if pState.fly or flyGuiState.active then
		task.wait(0.1)
		startFly()
	end
end)

-- 10. SETTINGS (COLOR PALETTE & DYNAMIC CONFIGS)
local memCfg = {}
local hasW = type(writefile) == "function"
local hasR = type(readfile) == "function"
local hasIf = type(isfile) == "function"
local hasDel = type(delfile) == "function"
local hasLs = type(listfiles) == "function"

local function ensureDir()
	if type(makefolder) == "function" and type(isfolder) == "function" then
		pcall(function()
			if not isfolder(Config.ConfigFolder) then makefolder(Config.ConfigFolder) end
		end)
	end
end
ensureDir()

local function cleanName(s)
	return type(s) == "string" and (s:gsub('[\\/:*?"<>|%.]', ""):match("^%s*(.-)%s*$") or "") or ""
end

local function saveJson(fn, tbl)
	local ok, enc = pcall(function() return HttpService:JSONEncode(tbl) end)
	if not ok then return false end
	memCfg[fn] = enc
	if hasW then
		ensureDir()
		pcall(function() writefile(Config.ConfigFolder .. "/" .. fn .. ".json", enc) end)
	end
	return true
end

local function loadJson(fn)
	local raw = memCfg[fn]
	if not raw and hasR and hasIf then
		local p = Config.ConfigFolder .. "/" .. fn .. ".json"
		local ok, ex = pcall(isfile, p)
		if ok and ex then
			local rOk, txt = pcall(readfile, p)
			if rOk then raw, memCfg[fn] = txt, txt end
		end
	end
	if not raw then return nil end
	local ok, dec = pcall(function() return HttpService:JSONDecode(raw) end)
	return (ok and type(dec) == "table") and dec or nil
end

local function getCfgList()
	local out, seen = {}, {}
	local function add(n)
		local s = cleanName(n)
		if s ~= "" and not seen[s] then
			seen[s] = true
			table.insert(out, s)
		end
	end
	if hasLs then
		ensureDir()
		local ok, fs = pcall(listfiles, Config.ConfigFolder)
		if ok and type(fs) == "table" then
			for _, f in ipairs(fs) do
				local b = tostring(f):match("([^/\\]+)%.json$")
				if b and b:sub(1, 4) == "cfg_" then add(b:sub(5)) end
			end
		end
	end
	for k in pairs(memCfg) do
		if k:sub(1, 4) == "cfg_" then add(k:sub(5)) end
	end
	table.sort(out)
	return out
end

do
	local sTab = tabs["Settings"]

	addPicker(sTab, 1, "MenuColor", "Color Palette", 64, Config.DefaultHue, Config.DefaultSat, Config.DefaultVal, function(bg, h, s, v)
		local st = strokeCol(h, s, v)
		WmFrame.BackgroundColor3 = bg
		WmStroke.Color = st
		IslandFrame.BackgroundColor3 = bg
		IslandStroke.Color = st
		for _, p in ipairs(panels) do p.BackgroundColor3 = bg end
		for _, sk in ipairs(strokes) do sk.Color = st end
		for _, d in ipairs(dividers) do d.BackgroundColor3 = st end
	end)

	addSep(sTab, 4)
	addLabel(sTab, 5, "Configs")

	local meta = loadJson("_meta") or { auto = false, sel = "" }
	local selCfg = cleanName(meta.sel)
	local autoOn, loadedOnce = meta.auto == true, nil

	local nameBox = make("TextBox", {
		LayoutOrder = 6,
		Size = UDim2.new(1, 0, 0, 22),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.88,
		BorderSizePixel = 0,
		Text = selCfg,
		PlaceholderText = "Config name...",
		TextColor3 = Color3.new(1, 1, 1),
		PlaceholderColor3 = Color3.fromRGB(145, 145, 160),
		Font = Enum.Font.GothamMedium,
		TextSize = 11,
		ClearTextOnFocus = false,
		ZIndex = 14
	}, sTab)
	make("UICorner", { CornerRadius = UDim.new(0, 5) }, nameBox)
	make("UIPadding", { PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7) }, nameBox)

	local listFrm = make("ScrollingFrame", {
		LayoutOrder = 7,
		Size = UDim2.new(1, 0, 0, 0),
		Visible = false,
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.92,
		BorderSizePixel = 0,
		ScrollBarThickness = 2,
		ScrollBarImageColor3 = Color3.fromRGB(110, 110, 125),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ZIndex = 14
	}, sTab)
	make("UICorner", { CornerRadius = UDim.new(0, 5) }, listFrm)
	make("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) }, listFrm)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Vertical, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }, listFrm)

	local cfgSt = make("TextLabel", {
		LayoutOrder = 11,
		Size = UDim2.new(1, 0, 0, 14),
		BackgroundTransparency = 1,
		Text = "",
		TextColor3 = Color3.fromRGB(165, 165, 180),
		Font = Enum.Font.GothamMedium,
		TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 13
	}, sTab)

	local function saveMeta()
		saveJson("_meta", { auto = autoOn, sel = selCfg })
	end

	local refList
	local function loadCfg(nm, isA)
		local t = cleanName(nm)
		if t == "" then return end
		local d = loadJson("cfg_" .. t)
		if not d then
			if not isA then cfgSt.Text = "Empty: " .. t end
			return
		end
		for k, v in pairs(d) do
			if ctrls[k] then ctrls[k].set(v) end
		end
		selCfg, nameBox.Text, loadedOnce = t, t, t
		cfgSt.Text = (isA and "Auto: " or "Loaded: ") .. t
		saveMeta()
		refList()
	end

	local function tryAuto()
		if autoOn and selCfg ~= "" and loadedOnce ~= selCfg then
			loadCfg(selCfg, true)
		end
	end

	refList = function()
		for _, ch in ipairs(listFrm:GetChildren()) do
			if ch:IsA("TextButton") then ch:Destroy() end
		end
		local list = getCfgList()
		local count = #list
		if count == 0 then
			listFrm.Visible = false
			listFrm.Size = UDim2.new(1, 0, 0, 0)
			return
		end

		local visibleRows = math.min(count, 4)
		local exactHeight = 8 + (visibleRows * 17) + ((visibleRows - 1) * 2)
		listFrm.Size = UDim2.new(1, 0, 0, exactHeight)
		listFrm.Visible = true

		for idx, nm in ipairs(list) do
			local act = nm == selCfg
			local rb = make("TextButton", {
				LayoutOrder = idx,
				Size = UDim2.new(1, 0, 0, 17),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = act and 0.68 or 0.90,
				BorderSizePixel = 0,
				Text = nm,
				TextColor3 = act and Color3.new(1, 1, 1) or Color3.fromRGB(175, 175, 190),
				Font = act and Enum.Font.GothamBold or Enum.Font.GothamMedium,
				TextSize = 10,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 15
			}, listFrm)
			make("UICorner", { CornerRadius = UDim.new(0, 4) }, rb)
			make("UIPadding", { PaddingLeft = UDim.new(0, 6) }, rb)
			rb.Activated:Connect(function()
				selCfg, nameBox.Text, cfgSt.Text = nm, nm, nm
				saveMeta()
				refList()
				tryAuto()
			end)
		end
	end

	nameBox.FocusLost:Connect(function()
		local t = cleanName(nameBox.Text)
		selCfg = t
		nameBox.Text = t
		saveMeta()
		refList()
	end)

	local function actBtn(par, pos, label, fn)
		local b = make("TextButton", {
			Position = pos,
			Size = UDim2.fromScale(0.48, 1),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.84,
			BorderSizePixel = 0,
			Text = label,
			TextColor3 = Color3.new(1, 1, 1),
			Font = Enum.Font.GothamBold,
			TextSize = 10,
			ZIndex = 14
		}, par)
		make("UICorner", { CornerRadius = UDim.new(0, 5) }, b)
		b.Activated:Connect(fn)
	end

	local r1 = make("Frame", { LayoutOrder = 8, Size = UDim2.new(1, 0, 0, 21), BackgroundTransparency = 1, ZIndex = 13 }, sTab)
	actBtn(r1, UDim2.fromScale(0, 0), "Save", function()
		local t = cleanName(nameBox.Text)
		if t == "" then
			cfgSt.Text = "Enter config name"
			return
		end
		selCfg, nameBox.Text = t, t
		local snap = {}
		for k, c in pairs(ctrls) do snap[k] = c.get() end
		if saveJson("cfg_" .. t, snap) then
			cfgSt.Text = "Saved: " .. t
			saveMeta()
			refList()
		end
	end)
	actBtn(r1, UDim2.fromScale(0.52, 0), "Load", function()
		local t = cleanName(nameBox.Text)
		if t ~= "" then loadCfg(t, false) end
	end)

	local r2 = make("Frame", { LayoutOrder = 9, Size = UDim2.new(1, 0, 0, 21), BackgroundTransparency = 1, ZIndex = 13 }, sTab)
	actBtn(r2, UDim2.fromScale(0, 0), "Delete", function()
		local t = cleanName(nameBox.Text)
		if t == "" then return end
		memCfg["cfg_" .. t] = nil
		if hasDel and hasIf then
			pcall(function()
				local p = Config.ConfigFolder .. "/cfg_" .. t .. ".json"
				if isfile(p) then delfile(p) end
			end)
		end
		if loadedOnce == t then loadedOnce = nil end
		local nextCfg = getCfgList()[1] or ""
		selCfg, nameBox.Text, cfgSt.Text = nextCfg, nextCfg, "Deleted: " .. t
		saveMeta()
		refList()
	end)
	actBtn(r2, UDim2.fromScale(0.52, 0), "Refresh", function()
		refList()
		cfgSt.Text = "Refreshed"
	end)

	addToggle(sTab, 10, nil, "Auto Load Config", autoOn, function(on)
		autoOn = on
		saveMeta()
		if on then tryAuto() else cfgSt.Text = "Auto Load: Off" end
	end)

	refList()
	if autoOn and selCfg ~= "" then task.defer(tryAuto) end
end

-- 11. TOGGLE MENU ON WATERMARK TAP (HIDE FLY GUI OVERLAY WHILE MENU IS OPEN)
WmFrame.InputBegan:Connect(function(inp)
	if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
		updateScale()
		local nextOpen = not MenuContainer.Visible
		MenuContainer.Visible = nextOpen
		if flyGuiState.frame then
			flyGuiState.frame.Visible = not nextOpen
		end
	end
end)

-- 12. RUNTIME LOOP
local frames, el = 0, 0
bind(RunService.RenderStepped, function(dt)
	if not ScreenGui or not ScreenGui.Parent then
		stopFly()
		setNoShadows(false)
		setFullbright(false)
		setFpsBoost(false)
		setPingOptimization(false)
		pcall(function() RunService:UnbindFromRenderStep("AspectRatio_HUD") end)
		if radioSound then radioSound:Destroy() end
		for _, c in ipairs(conns) do
			if c.Connected then c:Disconnect() end
		end
		return
	end

	if fullbrightOn then
		if Lighting.ClockTime ~= 14 then Lighting.ClockTime = 14 end
		if Lighting.Brightness ~= 2 then Lighting.Brightness = 2 end
	end

	local cam = workspace.CurrentCamera

	-- Aimbot
	if aimOn and cam then
		if os.clock() > unmagnetUntil then
			local tgt = getAimTarget(cam)
			lockedTarget = tgt
			if tgt then
				cam.CFrame = cam.CFrame:Lerp(CFrame.lookAt(cam.CFrame.Position, tgt.Position), 1)
			end
		else
			lockedTarget = nil
		end
	end

	-- Radio playback loop & UI update
	local len = radioSound.TimeLength
	local pos = radioSound.TimePosition
	local playing = radioSound.IsPlaying

	if shouldPlay and not playing and not isLoading and not loadFailed and radioSound.SoundId ~= "" then
		if autoPlayAgain then
			replayTrackNow()
			playing = radioSound.IsPlaying
			pos = radioSound.TimePosition
		else
			shouldPlay = false
			isPaused = false
		end
	end

	local timeStr = fmtTime(pos) .. " / " .. fmtTime(len)
	if not seeking then
		local a = (len > 0) and math.clamp(pos / len, 0, 1) or 0
		seekFill.Size = UDim2.fromScale(a, 1)
		seekKnob.Position = UDim2.fromScale(a, 0.5)
	end
	timePosLbl.Text = timeStr
	islTimeLbl.Text = timeStr

	if isLoading then
		statusLbl.Text = "Loading..."
	elseif loadFailed and not playing then
		statusLbl.Text = "Blocked / Private ID"
	else
		statusLbl.Text = playing and "Playing" or (isPaused and "Paused" or "Stopped")
	end

	setIslandVisible(radioIslandOn and hasStartedSong)
	if islandShown then
		if playing then
			local t = os.clock() * 9
			for i, bar in ipairs(eqBars) do
				local h = 4 + math.abs(math.sin(t + i * 1.45)) * 10
				bar.Size = UDim2.fromOffset(2.5, h)
			end
		else
			for _, bar in ipairs(eqBars) do
				bar.Size = UDim2.fromOffset(2.5, 3)
			end
		end
	end

	-- Player Movement & Fly
	local c = LP.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	local r = getRoot(c)
	if h then
		if pState.ws ~= 16 and h.WalkSpeed ~= pState.ws then h.WalkSpeed = pState.ws end
		if pState.jp ~= 50 then
			h.UseJumpPower = true
			if h.JumpPower ~= pState.jp then h.JumpPower = pState.jp end
		end
	end
	local isFlying = pState.fly or flyGuiState.active
	if isFlying and h and r then
		if not fGyro or not fGyro.Parent or not fVel or not fVel.Parent then startFly() end
		if cam and fGyro and fVel then
			fGyro.cframe = cam.CFrame
			local fl = Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
			local fr = Vector3.new(cam.CFrame.RightVector.X, 0, cam.CFrame.RightVector.Z)
			fl = fl.Magnitude > 0.001 and fl.Unit or Vector3.zero
			fr = fr.Magnitude > 0.001 and fr.Unit or Vector3.zero

			local fwd = h.MoveDirection:Dot(fl)
			local right = h.MoveDirection:Dot(fr)
			local up = (flyGuiState.up and 1 or 0) - (flyGuiState.down and 1 or 0)
			if not UIS:GetFocusedTextBox() then
				if UIS:IsKeyDown(Enum.KeyCode.W) then fwd += 1 end
				if UIS:IsKeyDown(Enum.KeyCode.S) then fwd -= 1 end
				if UIS:IsKeyDown(Enum.KeyCode.D) then right += 1 end
				if UIS:IsKeyDown(Enum.KeyCode.A) then right -= 1 end
				if UIS:IsKeyDown(Enum.KeyCode.Space) or UIS:IsKeyDown(Enum.KeyCode.E) then up += 1 end
				if UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.LeftShift) or UIS:IsKeyDown(Enum.KeyCode.Q) then up -= 1 end
			end
			local spd = flyGuiState.active and (25 + flyGuiState.level * 10) or pState.fs
			local dir = (cam.CFrame.LookVector * fwd) + (cam.CFrame.RightVector * right) + Vector3.new(0, up, 0)
			fVel.velocity = (dir.Magnitude > 1 and dir.Unit or dir) * spd
		end
	end

	-- Watermark & Main Tab Stats
	frames += 1
	el += dt
	if el >= 0.5 then
		local fps = math.floor(frames / el + 0.5)
		local ok, pV = pcall(function() return math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue()) end)
		local ping = (ok and pV) or math.floor(LP:GetNetworkPing() * 1000)
		local srvStr = #Players:GetPlayers() .. "/" .. Players.MaxPlayers
		frames, el = 0, 0
		TimeLbl.Text = os.date("%H:%M")
		FpsLbl.Text = fps .. " fps"
		PingLbl.Text = ping .. " ms"
		mainFpsLbl.Text = tostring(fps)
		mainPingLbl.Text = tostring(ping)
		mainSrvLbl.Text = srvStr
	end
end)
