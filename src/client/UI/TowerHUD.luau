--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AudioFX = require(Shared:WaitForChild("AudioFX"))
local Localization = require(Shared:WaitForChild("Localization"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local TowerHUD = {}

local LocalPlayer = Players.LocalPlayer
local Lang = "vi"
local LastPhase = ""
local Started = false

local THEME = {
	bg = Color3.fromRGB(14, 18, 26),
	surface = Color3.fromRGB(22, 28, 40),
	border = Color3.fromRGB(52, 64, 86),
	fg = Color3.fromRGB(244, 247, 252),
	muted = Color3.fromRGB(154, 166, 188),
	accent = Color3.fromRGB(0, 229, 255),
	violet = Color3.fromRGB(167, 139, 250),
	gold = Color3.fromRGB(255, 196, 36),
	ok = Color3.fromRGB(54, 242, 154),
	danger = Color3.fromRGB(255, 64, 52),
}

local function styleBox(inst: GuiObject, radius: number, strokeCol: Color3?)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = inst
	if strokeCol ~= nil then
		local s = Instance.new("UIStroke")
		s.Color = strokeCol
		s.Thickness = 1.5
		s.Parent = inst
	end
end

local function styleText(inst: TextLabel | TextButton, minSz: number, maxSz: number)
	(inst :: TextLabel).TextScaled = true
	local tc = Instance.new("UITextSizeConstraint")
	tc.MinTextSize = minSz
	tc.MaxTextSize = maxSz
	tc.Parent = inst
end

function TowerHUD.Init()
	-- Lifecycle hook for Controller Registry
end

function TowerHUD.Start()
	if Started then
		return
	end
	Started = true

	local gui = Instance.new("ScreenGui")
	gui.Name = "RISEVALS_TOWER_HUD"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 12
	gui.Parent = LocalPlayer:WaitForChild("PlayerGui")

	-- Root container (hidden when player is outside Holo-Tower)
	local root = Instance.new("Frame")
	root.Name = "TowerRoot"
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	root.Visible = false
	root.Parent = gui

	-- 1. Top Co-Op Wave & Enemies Pill + Leave Button
	local topBar = Instance.new("Frame")
	topBar.Name = "TowerTopBar"
	topBar.AnchorPoint = Vector2.new(0.5, 0)
	topBar.Size = UDim2.fromScale(0.46, 0.068)
	topBar.Position = UDim2.fromScale(0.5, 0.082)
	topBar.BackgroundColor3 = THEME.bg
	topBar.BackgroundTransparency = 0.08
	topBar.BorderSizePixel = 0
	local topAr = Instance.new("UIAspectRatioConstraint")
	topAr.AspectRatio = 8.4
	topAr.AspectType = Enum.AspectType.FitWithinMaxSize
	topAr.Parent = topBar
	local topSz = Instance.new("UISizeConstraint")
	topSz.MinSize = Vector2.new(300, 38)
	topSz.MaxSize = Vector2.new(580, 58)
	topSz.Parent = topBar
	styleBox(topBar, 10, THEME.violet)
	topBar.Parent = root

	local waveLabel = Instance.new("TextLabel")
	waveLabel.Name = "WaveLabel"
	waveLabel.Size = UDim2.fromScale(0.36, 0.82)
	waveLabel.Position = UDim2.fromScale(0.03, 0.09)
	waveLabel.BackgroundTransparency = 1
	waveLabel.Font = Enum.Font.GothamBlack
	waveLabel.Text = "HOLO-TOWER · 1/10"
	waveLabel.TextColor3 = THEME.accent
	waveLabel.TextXAlignment = Enum.TextXAlignment.Left
	styleText(waveLabel, 10, 16)
	waveLabel.Parent = topBar

	local botsLabel = Instance.new("TextLabel")
	botsLabel.Name = "BotsLabel"
	botsLabel.Size = UDim2.fromScale(0.32, 0.82)
	botsLabel.Position = UDim2.fromScale(0.40, 0.09)
	botsLabel.BackgroundTransparency = 1
	botsLabel.Font = Enum.Font.GothamBold
	botsLabel.Text = "Bots Left: 0"
	botsLabel.TextColor3 = THEME.fg
	styleText(botsLabel, 10, 15)
	botsLabel.Parent = topBar

	local leaveBtn = Instance.new("TextButton")
	leaveBtn.Name = "LeaveTowerBtn"
	leaveBtn.Size = UDim2.fromScale(0.23, 0.72)
	leaveBtn.Position = UDim2.fromScale(0.75, 0.14)
	leaveBtn.BackgroundColor3 = THEME.surface
	leaveBtn.Text = Localization.T(Lang, "tower_leave")
	leaveBtn.TextColor3 = THEME.danger
	leaveBtn.Font = Enum.Font.GothamBold
	leaveBtn.BorderSizePixel = 0
	styleText(leaveBtn, 9, 13)
	styleBox(leaveBtn, 8, THEME.danger)
	leaveBtn.Parent = topBar

	leaveBtn.Activated:Connect(function()
		AudioFX.Play("UiClick")
		Remotes.Get("TowerAction"):FireServer({ action = "Leave" })
	end)

	-- 2. Dedicated Boss Health Bar (Wave 5 Holo-Warden & Wave 10 Nexus Overlord)
	local bossFrame = Instance.new("Frame")
	bossFrame.Name = "BossHealthFrame"
	bossFrame.AnchorPoint = Vector2.new(0.5, 0)
	bossFrame.Size = UDim2.fromScale(0.44, 0.072)
	bossFrame.Position = UDim2.fromScale(0.5, 0.162)
	bossFrame.BackgroundColor3 = THEME.bg
	bossFrame.BackgroundTransparency = 0.08
	bossFrame.BorderSizePixel = 0
	bossFrame.Visible = false
	local bossSz = Instance.new("UISizeConstraint")
	bossSz.MinSize = Vector2.new(280, 44)
	bossSz.MaxSize = Vector2.new(560, 66)
	bossSz.Parent = bossFrame
	styleBox(bossFrame, 10, THEME.accent)
	bossFrame.Parent = root

	local bossNameLabel = Instance.new("TextLabel")
	bossNameLabel.Name = "BossName"
	bossNameLabel.Size = UDim2.fromScale(0.62, 0.44)
	bossNameLabel.Position = UDim2.fromScale(0.03, 0.06)
	bossNameLabel.BackgroundTransparency = 1
	bossNameLabel.Font = Enum.Font.GothamBlack
	bossNameLabel.Text = "NEXUS OVERLORD"
	bossNameLabel.TextColor3 = THEME.accent
	bossNameLabel.TextXAlignment = Enum.TextXAlignment.Left
	styleText(bossNameLabel, 10, 15)
	bossNameLabel.Parent = bossFrame

	local bossHpLabel = Instance.new("TextLabel")
	bossHpLabel.Name = "BossHp"
	bossHpLabel.Size = UDim2.fromScale(0.32, 0.44)
	bossHpLabel.Position = UDim2.fromScale(0.65, 0.06)
	bossHpLabel.BackgroundTransparency = 1
	bossHpLabel.Font = Enum.Font.GothamBold
	bossHpLabel.Text = "1500 / 1500"
	bossHpLabel.TextColor3 = THEME.fg
	bossHpLabel.TextXAlignment = Enum.TextXAlignment.Right
	styleText(bossHpLabel, 10, 14)
	bossHpLabel.Parent = bossFrame

	local bossTrack = Instance.new("Frame")
	bossTrack.Name = "BossBarTrack"
	bossTrack.Size = UDim2.fromScale(0.94, 0.28)
	bossTrack.Position = UDim2.fromScale(0.03, 0.60)
	bossTrack.BackgroundColor3 = THEME.surface
	bossTrack.BorderSizePixel = 0
	styleBox(bossTrack, 6, THEME.border)
	bossTrack.Parent = bossFrame

	local bossFill = Instance.new("Frame")
	bossFill.Name = "BossBarFill"
	bossFill.Size = UDim2.fromScale(1, 1)
	bossFill.BackgroundColor3 = THEME.accent
	bossFill.BorderSizePixel = 0
	styleBox(bossFill, 6, nil)
	bossFill.Parent = bossTrack

	-- 3. Boss Telegraph Warning Banner
	local warningBanner = Instance.new("TextLabel")
	warningBanner.Name = "BossTelegraphWarning"
	warningBanner.AnchorPoint = Vector2.new(0.5, 0)
	warningBanner.Size = UDim2.fromScale(0.40, 0.044)
	warningBanner.Position = UDim2.fromScale(0.5, 0.246)
	warningBanner.BackgroundColor3 = THEME.danger
	warningBanner.BackgroundTransparency = 0.14
	warningBanner.Font = Enum.Font.GothamBlack
	warningBanner.Text = Localization.T(Lang, "tower_boss_telegraph")
	warningBanner.TextColor3 = THEME.fg
	warningBanner.Visible = false
	local warnSz = Instance.new("UISizeConstraint")
	warnSz.MinSize = Vector2.new(260, 28)
	warnSz.MaxSize = Vector2.new(480, 40)
	warnSz.Parent = warningBanner
	styleText(warningBanner, 10, 15)
	styleBox(warningBanner, 8, THEME.gold)
	warningBanner.Parent = root

	-- 4. Phase Status Banner (Intermission / Victory / Defeat)
	local statusBanner = Instance.new("TextLabel")
	statusBanner.Name = "TowerStatusBanner"
	statusBanner.AnchorPoint = Vector2.new(0.5, 0)
	statusBanner.Size = UDim2.fromScale(0.46, 0.058)
	statusBanner.Position = UDim2.fromScale(0.5, 0.31)
	statusBanner.BackgroundColor3 = THEME.bg
	statusBanner.BackgroundTransparency = 0.08
	statusBanner.Font = Enum.Font.GothamBlack
	statusBanner.Text = ""
	statusBanner.TextColor3 = THEME.ok
	statusBanner.Visible = false
	local stSz = Instance.new("UISizeConstraint")
	stSz.MinSize = Vector2.new(280, 34)
	stSz.MaxSize = Vector2.new(540, 52)
	stSz.Parent = statusBanner
	styleText(statusBanner, 11, 18)
	styleBox(statusBanner, 10, THEME.ok)
	statusBanner.Parent = root

	-- 5. Co-Op Downed / Revive Progress Bar (bottom-center)
	local reviveFrame = Instance.new("Frame")
	reviveFrame.Name = "ReviveBarFrame"
	reviveFrame.AnchorPoint = Vector2.new(0.5, 1)
	reviveFrame.Size = UDim2.fromScale(0.38, 0.072)
	reviveFrame.Position = UDim2.fromScale(0.5, 0.81)
	reviveFrame.BackgroundColor3 = THEME.bg
	reviveFrame.BackgroundTransparency = 0.1
	reviveFrame.BorderSizePixel = 0
	reviveFrame.Visible = false
	local revSz = Instance.new("UISizeConstraint")
	revSz.MinSize = Vector2.new(260, 44)
	revSz.MaxSize = Vector2.new(460, 64)
	revSz.Parent = reviveFrame
	styleBox(reviveFrame, 10, THEME.gold)
	reviveFrame.Parent = root

	local reviveLabel = Instance.new("TextLabel")
	reviveLabel.Name = "ReviveLabel"
	reviveLabel.Size = UDim2.fromScale(0.94, 0.48)
	reviveLabel.Position = UDim2.fromScale(0.03, 0.06)
	reviveLabel.BackgroundTransparency = 1
	reviveLabel.Font = Enum.Font.GothamBold
	reviveLabel.Text = ""
	reviveLabel.TextColor3 = THEME.gold
	styleText(reviveLabel, 9, 13)
	reviveLabel.Parent = reviveFrame

	local reviveTrack = Instance.new("Frame")
	reviveTrack.Name = "ReviveTrack"
	reviveTrack.Size = UDim2.fromScale(0.94, 0.28)
	reviveTrack.Position = UDim2.fromScale(0.03, 0.60)
	reviveTrack.BackgroundColor3 = THEME.surface
	reviveTrack.BorderSizePixel = 0
	styleBox(reviveTrack, 6, THEME.border)
	reviveTrack.Parent = reviveFrame

	local reviveFill = Instance.new("Frame")
	reviveFill.Name = "ReviveFill"
	reviveFill.Size = UDim2.fromScale(0, 1)
	reviveFill.BackgroundColor3 = THEME.gold
	reviveFill.BorderSizePixel = 0
	styleBox(reviveFill, 6, nil)
	reviveFill.Parent = reviveTrack

	-- Sync player language preference cleanly
	Remotes.Get("ProfileSync").OnClientEvent:Connect(function(raw: unknown)
		if typeof(raw) ~= "table" then
			return
		end
		local data = raw :: { [string]: unknown }
		local settingsTbl = data.settings
		if typeof(settingsTbl) == "table" then
			local langVal = (settingsTbl :: { [string]: unknown }).language
			if langVal == "en" or langVal == "vi" then
				Lang = langVal
				leaveBtn.Text = Localization.T(Lang, "tower_leave")
				warningBanner.Text = Localization.T(Lang, "tower_boss_telegraph")
			end
		end
	end)

	-- Live Holo-Tower Co-Op HUD updates
	Remotes.Get("TowerUpdate").OnClientEvent:Connect(function(raw: unknown)
		if typeof(raw) ~= "table" then
			return
		end
		local data = raw :: { [string]: unknown }
		if data.active ~= true then
			root.Visible = false
			LastPhase = ""
			return
		end
		root.Visible = true

		local phase = if typeof(data.phase) == "string" then data.phase else "Wave"
		local wave = if typeof(data.wave) == "number" then data.wave else 1
		local maxWaves = if typeof(data.maxWaves) == "number" then data.maxWaves else 10
		local enemiesLeft = if typeof(data.enemiesLeft) == "number" then data.enemiesLeft else 0
		local bossHp = if typeof(data.bossHp) == "number" then data.bossHp else 0
		local bossMaxHp = if typeof(data.bossMaxHp) == "number" then data.bossMaxHp else 0
		local bossNameKey = if typeof(data.bossNameKey) == "string" then data.bossNameKey else nil
		local bossTelegraph = data.bossTelegraph == true
		local downedName = if typeof(data.downedName) == "string" then data.downedName else nil
		local reviveRatio = if typeof(data.reviveRatio) == "number" then math.clamp(data.reviveRatio, 0, 1) else 0
		local downedLeftSec = if typeof(data.downedLeftSec) == "number" then data.downedLeftSec else 0
		local isSelfDowned = data.isSelfDowned == true
		local intermissionLeft = if typeof(data.intermissionLeft) == "number" then data.intermissionLeft else 0

		waveLabel.Text = `{Localization.T(Lang, "tower_wave")} {wave} / {maxWaves}`
		botsLabel.Text = `{Localization.T(Lang, "tower_enemies")}: {enemiesLeft}`
		leaveBtn.Text = Localization.T(Lang, "tower_leave")

		if bossMaxHp > 0 and bossHp > 0 and bossNameKey ~= nil then
			bossFrame.Visible = true
			bossNameLabel.Text = string.upper(Localization.T(Lang, bossNameKey))
			bossHpLabel.Text = `{bossHp} / {bossMaxHp}`
			bossFill.Size = UDim2.fromScale(math.clamp(bossHp / bossMaxHp, 0, 1), 1)
			bossFill.BackgroundColor3 = if bossTelegraph then THEME.danger else THEME.accent
		else
			bossFrame.Visible = false
		end

		warningBanner.Visible = bossTelegraph and bossFrame.Visible
		warningBanner.Text = Localization.T(Lang, "tower_boss_telegraph")

		if phase == "Intermission" then
			statusBanner.Visible = true
			statusBanner.TextColor3 = THEME.ok
			statusBanner.Text = `{Localization.T(Lang, "tower_intermission")} ({intermissionLeft}s)`
		elseif phase == "Victory" then
			statusBanner.Visible = true
			statusBanner.TextColor3 = THEME.gold
			statusBanner.Text = Localization.T(Lang, "tower_victory")
		elseif phase == "Defeat" then
			statusBanner.Visible = true
			statusBanner.TextColor3 = THEME.danger
			statusBanner.Text = Localization.T(Lang, "tower_defeat")
		else
			statusBanner.Visible = false
		end

		if phase ~= LastPhase then
			LastPhase = phase
			if phase == "Victory" or phase == "Intermission" then
				AudioFX.Play("RoundWin")
			end
		end

		if downedName ~= nil or isSelfDowned then
			reviveFrame.Visible = true
			if isSelfDowned then
				reviveLabel.Text = `{Localization.T(Lang, "tower_downed")} ({downedLeftSec}s)`
			elseif downedName ~= nil then
				reviveLabel.Text = `{Localization.T(Lang, "tower_reviving")}: {downedName} ({downedLeftSec}s)`
			end
			reviveFill.Size = UDim2.fromScale(reviveRatio, 1)
		else
			reviveFrame.Visible = false
		end
	end)
end

return TowerHUD
