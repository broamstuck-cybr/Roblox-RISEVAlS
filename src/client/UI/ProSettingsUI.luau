--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AudioFX = require(Shared:WaitForChild("AudioFX"))
local BallisticsConfig = require(Shared:WaitForChild("BallisticsConfig"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Localization = require(Shared:WaitForChild("Localization"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local KeybindController = require(script.Parent.Parent.KeybindController)
local ViewmodelController = require(script.Parent.Parent.ViewmodelController)
local WeaponController = require(script.Parent.Parent.WeaponController)

local ProSettingsUI = {}

local LocalPlayer = Players.LocalPlayer
local Lang = "vi"
local Settings: GameConfig.PlayerSettings = table.clone(GameConfig.defaultSettings)
local ActiveTab: "Aim" | "Keys" = "Aim"
local CapturingAction: string? = nil
local Started = false

local THEME = {
	bg = Color3.fromRGB(14, 18, 26),
	surface = Color3.fromRGB(22, 28, 40),
	elevated = Color3.fromRGB(30, 38, 54),
	border = Color3.fromRGB(52, 64, 86),
	fg = Color3.fromRGB(244, 247, 252),
	muted = Color3.fromRGB(154, 166, 188),
	accent = Color3.fromRGB(0, 229, 255),
	gold = Color3.fromRGB(255, 196, 36),
	ok = Color3.fromRGB(54, 242, 154),
	coral = Color3.fromRGB(255, 84, 68),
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

local function makeBtn(
	parent: Instance,
	text: string,
	size: UDim2,
	pos: UDim2,
	bg: Color3,
	fg: Color3,
	strokeCol: Color3?
): TextButton
	local b = Instance.new("TextButton")
	b.Size = size
	b.Position = pos
	b.BackgroundColor3 = bg
	b.Text = text
	b.TextColor3 = fg
	b.Font = Enum.Font.GothamBold
	b.BorderSizePixel = 0
	styleText(b, 9, 13)
	styleBox(b, 8, strokeCol or THEME.border)
	b.Parent = parent
	return b
end

local function cycleKillSound(current: string): string
	local list = BallisticsConfig.KillSounds
	for i, def in list do
		if def.id == current then
			return list[(i % #list) + 1].id
		end
	end
	return list[1].id
end

local function cyclePalette(current: string): string
	local list = BallisticsConfig.ColorblindPalettes
	for i, pal in list do
		if pal.id == current then
			return list[(i % #list) + 1].id
		end
	end
	return list[1].id
end

function ProSettingsUI.Init()
	-- Lifecycle hook for Controller Registry
end

function ProSettingsUI.Start()
	if Started then
		return
	end
	Started = true

	local gui = Instance.new("ScreenGui")
	gui.Name = "RISEVALS_PRO_SETTINGS"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 14
	gui.Parent = LocalPlayer:WaitForChild("PlayerGui")

	-- Compact Top-Left Pro/Keybinds Pill (placed cleanly right beside SocialQuickBar)
	local openBtn = makeBtn(
		gui,
		`{Localization.T(Lang, "pro_btn")} (K)`,
		UDim2.fromScale(0.092, 0.046),
		UDim2.fromScale(0.205, 0.015),
		THEME.bg,
		THEME.gold,
		THEME.gold
	)
	local btnSz = Instance.new("UISizeConstraint")
	btnSz.MinSize = Vector2.new(90, 30)
	btnSz.MaxSize = Vector2.new(136, 42)
	btnSz.Parent = openBtn

	-- Main Pro Settings & Keybinds Modal
	local modal = Instance.new("Frame")
	modal.Name = "ProSettingsModal"
	modal.AnchorPoint = Vector2.new(0.5, 0.5)
	modal.Size = UDim2.fromScale(0.56, 0.72)
	modal.Position = UDim2.fromScale(0.5, 0.5)
	modal.BackgroundColor3 = THEME.bg
	modal.BorderSizePixel = 0
	modal.Visible = false
	local ar = Instance.new("UIAspectRatioConstraint")
	ar.AspectRatio = 1.24
	ar.AspectType = Enum.AspectType.FitWithinMaxSize
	ar.Parent = modal
	local sz = Instance.new("UISizeConstraint")
	sz.MinSize = Vector2.new(340, 290)
	sz.MaxSize = Vector2.new(660, 540)
	sz.Parent = modal
	styleBox(modal, 12, THEME.accent)
	modal.Parent = gui

	local modalUnlock = Instance.new("TextButton")
	modalUnlock.Name = "ModalCursorUnlock"
	modalUnlock.Size = UDim2.fromScale(1, 1)
	modalUnlock.BackgroundTransparency = 1
	modalUnlock.Text = ""
	modalUnlock.AutoButtonColor = false
	modalUnlock.Modal = true
	modalUnlock.ZIndex = 0
	modalUnlock.Parent = modal
	modal:GetPropertyChangedSignal("Visible"):Connect(function()
		WeaponController.SetModalActive("ProSettingsModal", modal.Visible)
	end)

	local titleLbl = Instance.new("TextLabel")
	titleLbl.Size = UDim2.fromScale(0.76, 0.085)
	titleLbl.Position = UDim2.fromScale(0.04, 0.02)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Text = Localization.T(Lang, "pro_title")
	titleLbl.TextColor3 = THEME.accent
	titleLbl.Font = Enum.Font.GothamBlack
	titleLbl.TextXAlignment = Enum.TextXAlignment.Left
	styleText(titleLbl, 12, 18)
	titleLbl.Parent = modal

	local closeBtn = makeBtn(modal, "X", UDim2.fromScale(0.085, 0.075), UDim2.fromScale(0.885, 0.025), THEME.surface, THEME.fg, THEME.border)

	-- 2 Modular Tabs: Aim & Combat | Keybinds (15)
	local tabAimBtn = makeBtn(modal, Localization.T(Lang, "pro_tab_aim"), UDim2.fromScale(0.44, 0.075), UDim2.fromScale(0.04, 0.115), THEME.accent, THEME.bg, nil)
	local tabKeysBtn = makeBtn(modal, Localization.T(Lang, "pro_tab_keys"), UDim2.fromScale(0.44, 0.075), UDim2.fromScale(0.52, 0.115), THEME.surface, THEME.fg, THEME.border)

	local bodyScroll = Instance.new("ScrollingFrame")
	bodyScroll.Name = "ProBodyScroll"
	bodyScroll.Size = UDim2.fromScale(0.92, 0.76)
	bodyScroll.Position = UDim2.fromScale(0.04, 0.21)
	bodyScroll.BackgroundTransparency = 1
	bodyScroll.BorderSizePixel = 0
	bodyScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	bodyScroll.CanvasSize = UDim2.new()
	bodyScroll.ScrollBarThickness = 5
	bodyScroll.Parent = modal

	local listLayout = Instance.new("UIListLayout")
	listLayout.Padding = UDim.new(0, 7)
	listLayout.Parent = bodyScroll

	local function stopCapture()
		CapturingAction = nil
		KeybindController.SetCapturing(false)
	end

	local function sendSetting(key: string, value: unknown)
		Remotes.Get("SettingsUpdate"):FireServer(key, value)
	end

	local function clearRows()
		for _, ch in bodyScroll:GetChildren() do
			if ch:IsA("Frame") or ch:IsA("TextButton") then
				ch:Destroy()
			end
		end
	end

	local function makeRow(height: number, strokeCol: Color3?): Frame
		local r = Instance.new("Frame")
		r.Size = UDim2.new(1, -8, 0, height)
		r.BackgroundColor3 = THEME.surface
		r.BorderSizePixel = 0
		styleBox(r, 8, strokeCol or THEME.border)
		r.Parent = bodyScroll
		return r
	end

	local function addRowLabel(parent: Frame, text: string, widthScale: number, col: Color3?)
		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.fromScale(widthScale, 0.86)
		lbl.Position = UDim2.fromScale(0.03, 0.07)
		lbl.BackgroundTransparency = 1
		lbl.Text = text
		lbl.TextColor3 = col or THEME.fg
		lbl.Font = Enum.Font.GothamBold
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		styleText(lbl, 10, 14)
		lbl.Parent = parent
	end

	local rebuildBody: () -> ()
	rebuildBody = function()
		clearRows()
		openBtn.Text = `{Localization.T(Lang, "pro_btn")} (K)`
		titleLbl.Text = Localization.T(Lang, "pro_title")
		tabAimBtn.Text = Localization.T(Lang, "pro_tab_aim")
		tabKeysBtn.Text = Localization.T(Lang, "pro_tab_keys")

		tabAimBtn.BackgroundColor3 = if ActiveTab == "Aim" then THEME.accent else THEME.surface
		tabAimBtn.TextColor3 = if ActiveTab == "Aim" then THEME.bg else THEME.fg
		tabKeysBtn.BackgroundColor3 = if ActiveTab == "Keys" then THEME.accent else THEME.surface
		tabKeysBtn.TextColor3 = if ActiveTab == "Keys" then THEME.bg else THEME.fg

		local onStr = Localization.T(Lang, "state_on")
		local offStr = Localization.T(Lang, "state_off")

		if ActiveTab == "Aim" then
			-- 1. Aim Assist Strength Slider (0-100%, auto-halved in Ranked)
			local aaRow = makeRow(46, THEME.accent)
			local aaVal = Settings.aimAssistStrength or 50
			addRowLabel(aaRow, `{Localization.T(Lang, "pro_aim_assist")}: {aaVal}% {Localization.T(Lang, "pro_aim_assist_ranked_note")}`, 0.64, THEME.accent)
			local minusBtn = makeBtn(aaRow, "-10%", UDim2.fromScale(0.14, 0.72), UDim2.fromScale(0.68, 0.14), THEME.elevated, THEME.fg, THEME.border)
			local plusBtn = makeBtn(aaRow, "+10%", UDim2.fromScale(0.14, 0.72), UDim2.fromScale(0.84, 0.14), THEME.elevated, THEME.accent, THEME.accent)
			minusBtn.Activated:Connect(function()
				AudioFX.Play("UiClick")
				Settings.aimAssistStrength = math.clamp(aaVal - 10, 0, 100)
				sendSetting("aimAssistStrength", Settings.aimAssistStrength)
				rebuildBody()
			end)
			plusBtn.Activated:Connect(function()
				AudioFX.Play("UiClick")
				Settings.aimAssistStrength = math.clamp(aaVal + 10, 0, 100)
				sendSetting("aimAssistStrength", Settings.aimAssistStrength)
				rebuildBody()
			end)

			-- 2. Mobile Auto-Shoot Toggle
			local asRow = makeRow(42, nil)
			addRowLabel(asRow, Localization.T(Lang, "pro_mobile_autoshoot"), 0.66, THEME.fg)
			local asBtn = makeBtn(
				asRow,
				if Settings.mobileAutoShoot then onStr else offStr,
				UDim2.fromScale(0.26, 0.72),
				UDim2.fromScale(0.71, 0.14),
				if Settings.mobileAutoShoot then THEME.ok else THEME.elevated,
				if Settings.mobileAutoShoot then THEME.bg else THEME.fg,
				nil
			)
			asBtn.Activated:Connect(function()
				AudioFX.Play("UiClick")
				Settings.mobileAutoShoot = not Settings.mobileAutoShoot
				sendSetting("mobileAutoShoot", Settings.mobileAutoShoot)
				rebuildBody()
			end)

			-- 3. ADS Mode (Hold / Toggle)
			local adsRow = makeRow(42, nil)
			addRowLabel(adsRow, Localization.T(Lang, "pro_ads_mode"), 0.66, THEME.fg)
			local adsText = if Settings.adsMode == "Toggle" then Localization.T(Lang, "pro_ads_toggle") else Localization.T(Lang, "pro_ads_hold")
			local adsBtn = makeBtn(adsRow, adsText, UDim2.fromScale(0.26, 0.72), UDim2.fromScale(0.71, 0.14), THEME.elevated, THEME.accent, THEME.accent)
			adsBtn.Activated:Connect(function()
				AudioFX.Play("UiClick")
				Settings.adsMode = if Settings.adsMode == "Hold" then "Toggle" else "Hold"
				sendSetting("adsMode", Settings.adsMode)
				rebuildBody()
			end)

			-- 4. Invert Y-Axis
			local invRow = makeRow(42, nil)
			addRowLabel(invRow, Localization.T(Lang, "pro_invert_y"), 0.66, THEME.fg)
			local invBtn = makeBtn(
				invRow,
				if Settings.invertY then onStr else offStr,
				UDim2.fromScale(0.26, 0.72),
				UDim2.fromScale(0.71, 0.14),
				if Settings.invertY then THEME.gold else THEME.elevated,
				if Settings.invertY then THEME.bg else THEME.fg,
				nil
			)
			invBtn.Activated:Connect(function()
				AudioFX.Play("UiClick")
				Settings.invertY = not Settings.invertY
				ViewmodelController.SetInvertY(Settings.invertY)
				sendSetting("invertY", Settings.invertY)
				rebuildBody()
			end)

			-- 5. Auto-Reload Toggle
			local arRow = makeRow(42, nil)
			addRowLabel(arRow, Localization.T(Lang, "pro_auto_reload"), 0.66, THEME.fg)
			local arBtn = makeBtn(
				arRow,
				if Settings.autoReload then onStr else offStr,
				UDim2.fromScale(0.26, 0.72),
				UDim2.fromScale(0.71, 0.14),
				if Settings.autoReload then THEME.ok else THEME.elevated,
				if Settings.autoReload then THEME.bg else THEME.fg,
				nil
			)
			arBtn.Activated:Connect(function()
				AudioFX.Play("UiClick")
				Settings.autoReload = not Settings.autoReload
				sendSetting("autoReload", Settings.autoReload)
				rebuildBody()
			end)

			-- 6. Damage Number Style (Pop vs Stack)
			local dmgRow = makeRow(42, nil)
			addRowLabel(dmgRow, Localization.T(Lang, "pro_dmg_style"), 0.66, THEME.fg)
			local dmgTxt = if Settings.damageNumberStyle == "Stack" then Localization.T(Lang, "pro_dmg_stack") else Localization.T(Lang, "pro_dmg_pop")
			local dmgBtn = makeBtn(dmgRow, dmgTxt, UDim2.fromScale(0.26, 0.72), UDim2.fromScale(0.71, 0.14), THEME.elevated, THEME.gold, THEME.gold)
			dmgBtn.Activated:Connect(function()
				AudioFX.Play("UiClick")
				Settings.damageNumberStyle = if Settings.damageNumberStyle == "Pop" then "Stack" else "Pop"
				ViewmodelController.SetDamageNumberStyle(Settings.damageNumberStyle)
				sendSetting("damageNumberStyle", Settings.damageNumberStyle)
				rebuildBody()
			end)

			-- 7. Kill Sound Selector (6 Options with Instant Audio Preview!)
			local ksRow = makeRow(44, THEME.gold)
			local ksDef = BallisticsConfig.GetKillSound(Settings.killSound)
			addRowLabel(ksRow, Localization.T(Lang, "pro_kill_sound"), 0.56, THEME.gold)
			local ksBtn = makeBtn(ksRow, Localization.T(Lang, ksDef.nameKey), UDim2.fromScale(0.36, 0.72), UDim2.fromScale(0.61, 0.14), THEME.elevated, THEME.gold, THEME.gold)
			ksBtn.Activated:Connect(function()
				local nxt = cycleKillSound(Settings.killSound)
				Settings.killSound = nxt
				ViewmodelController.SetKillSound(nxt)
				AudioFX.PlayKillSound(nxt, 0.75)
				sendSetting("killSound", nxt)
				rebuildBody()
			end)

			-- 8. Colorblind Team Palette Selector (4 Palettes with Live Color Swatch)
			local cbRow = makeRow(44, nil)
			local pal = BallisticsConfig.GetPalette(Settings.colorblindMode)
			addRowLabel(cbRow, Localization.T(Lang, "pro_colorblind"), 0.46, THEME.fg)
			local swAlly = Instance.new("Frame")
			swAlly.Size = UDim2.fromScale(0.045, 0.55)
			swAlly.Position = UDim2.fromScale(0.50, 0.225)
			swAlly.BackgroundColor3 = Color3.fromRGB(pal.allyRgb[1], pal.allyRgb[2], pal.allyRgb[3])
			swAlly.BorderSizePixel = 0
			styleBox(swAlly, 4, nil)
			swAlly.Parent = cbRow
			local swEnemy = Instance.new("Frame")
			swEnemy.Size = UDim2.fromScale(0.045, 0.55)
			swEnemy.Position = UDim2.fromScale(0.555, 0.225)
			swEnemy.BackgroundColor3 = Color3.fromRGB(pal.enemyRgb[1], pal.enemyRgb[2], pal.enemyRgb[3])
			swEnemy.BorderSizePixel = 0
			styleBox(swEnemy, 4, nil)
			swEnemy.Parent = cbRow
			local cbBtn = makeBtn(cbRow, Localization.T(Lang, pal.nameKey), UDim2.fromScale(0.35, 0.72), UDim2.fromScale(0.62, 0.14), THEME.elevated, THEME.fg, THEME.border)
			cbBtn.Activated:Connect(function()
				AudioFX.Play("UiClick")
				local nxt = cyclePalette(Settings.colorblindMode)
				Settings.colorblindMode = nxt
				ViewmodelController.SetColorblindMode(nxt)
				sendSetting("colorblindMode", nxt)
				rebuildBody()
			end)

			-- 9. Third-Person Quick Toggle (disabled in Ranked)
			local tpRow = makeRow(42, nil)
			addRowLabel(tpRow, `{Localization.T(Lang, "pro_third_person")} ({KeybindController.GetKeyName("ToggleThirdPerson")})`, 0.66, THEME.fg)
			local tpBtn = makeBtn(
				tpRow,
				if ViewmodelController.IsThirdPerson() then onStr else offStr,
				UDim2.fromScale(0.26, 0.72),
				UDim2.fromScale(0.71, 0.14),
				if ViewmodelController.IsThirdPerson() then THEME.accent else THEME.elevated,
				if ViewmodelController.IsThirdPerson() then THEME.bg else THEME.fg,
				nil
			)
			tpBtn.Activated:Connect(function()
				ViewmodelController.ToggleThirdPerson()
				rebuildBody()
			end)

			-- 10. Killcam Replay Toggle
			local kcRow = makeRow(42, nil)
			addRowLabel(kcRow, Localization.T(Lang, "pro_killcam"), 0.66, THEME.fg)
			local kcOn = Settings.killcamEnabled ~= false
			local kcBtn = makeBtn(
				kcRow,
				if kcOn then onStr else offStr,
				UDim2.fromScale(0.26, 0.72),
				UDim2.fromScale(0.71, 0.14),
				if kcOn then THEME.ok else THEME.elevated,
				if kcOn then THEME.bg else THEME.fg,
				nil
			)
			kcBtn.Activated:Connect(function()
				AudioFX.Play("UiClick")
				Settings.killcamEnabled = not kcOn
				sendSetting("killcamEnabled", Settings.killcamEnabled)
				rebuildBody()
			end)

			-- 11. Reduced Motion Toggle (also disables Killcam camera cuts)
			local rmRow = makeRow(42, nil)
			addRowLabel(rmRow, Localization.T(Lang, "pro_reduced_motion"), 0.66, THEME.fg)
			local rmOn = Settings.reducedMotion == true
			local rmBtn = makeBtn(
				rmRow,
				if rmOn then onStr else offStr,
				UDim2.fromScale(0.26, 0.72),
				UDim2.fromScale(0.71, 0.14),
				if rmOn then THEME.gold else THEME.elevated,
				if rmOn then THEME.bg else THEME.fg,
				nil
			)
			rmBtn.Activated:Connect(function()
				AudioFX.Play("UiClick")
				Settings.reducedMotion = not rmOn
				sendSetting("reducedMotion", Settings.reducedMotion)
				rebuildBody()
			end)

			-- 12. Dark Flashbang Accessibility Toggle (#0B0F19 instead of bright white)
			local dfRow = makeRow(42, nil)
			addRowLabel(dfRow, Localization.T(Lang, "pro_dark_flash"), 0.66, THEME.fg)
			local dfOn = Settings.darkFlash == true
			local dfBtn = makeBtn(
				dfRow,
				if dfOn then onStr else offStr,
				UDim2.fromScale(0.26, 0.72),
				UDim2.fromScale(0.71, 0.14),
				if dfOn then THEME.accent else THEME.elevated,
				if dfOn then THEME.bg else THEME.fg,
				nil
			)
			dfBtn.Activated:Connect(function()
				AudioFX.Play("UiClick")
				Settings.darkFlash = not dfOn
				sendSetting("darkFlash", Settings.darkFlash)
				rebuildBody()
			end)
		else
			-- Custom Keybinds (All 16 Actions + Conflict Swap + Reset Defaults)
			local resetBtn = makeBtn(bodyScroll, Localization.T(Lang, "pro_reset_keys"), UDim2.new(1, -8, 0, 38), UDim2.new(), THEME.elevated, THEME.coral, THEME.coral)
			resetBtn.Activated:Connect(function()
				AudioFX.Play("UiClick")
				stopCapture()
				KeybindController.RequestResetDefaults()
				rebuildBody()
			end)

			for _, action in BallisticsConfig.KeybindActions do
				local isListening = CapturingAction == action
				local row = makeRow(40, if isListening then THEME.gold else THEME.border)
				addRowLabel(row, Localization.T(Lang, `key_{action}`), 0.62, if isListening then THEME.gold else THEME.fg)
				local keyLabel = if isListening then Localization.T(Lang, "pro_press_key") else KeybindController.GetKeyName(action)
				local kbBtn = makeBtn(
					row,
					keyLabel,
					UDim2.fromScale(0.32, 0.72),
					UDim2.fromScale(0.65, 0.14),
					if isListening then THEME.gold else THEME.elevated,
					if isListening then THEME.bg else THEME.accent,
					if isListening then nil else THEME.accent
				)
				kbBtn.Activated:Connect(function()
					AudioFX.Play("UiClick")
					if CapturingAction == action then
						stopCapture()
					else
						CapturingAction = action
						KeybindController.SetCapturing(true)
					end
					rebuildBody()
				end)
			end
		end
	end

	openBtn.Activated:Connect(function()
		AudioFX.Play("UiClick")
		modal.Visible = not modal.Visible
		if not modal.Visible then
			stopCapture()
		else
			rebuildBody()
		end
	end)

	closeBtn.Activated:Connect(function()
		AudioFX.Play("UiClick")
		stopCapture()
		modal.Visible = false
	end)

	tabAimBtn.Activated:Connect(function()
		AudioFX.Play("UiClick")
		stopCapture()
		ActiveTab = "Aim"
		rebuildBody()
	end)

	tabKeysBtn.Activated:Connect(function()
		AudioFX.Play("UiClick")
		stopCapture()
		ActiveTab = "Keys"
		rebuildBody()
	end)

	UserInputService.InputBegan:Connect(function(input: InputObject, gp: boolean)
		if CapturingAction ~= nil then
			if input.UserInputType == Enum.UserInputType.Keyboard then
				if input.KeyCode == Enum.KeyCode.Escape then
					stopCapture()
					rebuildBody()
					return
				end
				local keyName = KeybindController.GetKeyNameFromEnum(input.KeyCode)
				if keyName ~= nil then
					local act = CapturingAction
					stopCapture()
					KeybindController.RequestRebind(act, keyName)
					AudioFX.Play("UiClick")
					rebuildBody()
				end
			end
			return
		end
		if gp then
			return
		end
		if input.KeyCode == Enum.KeyCode.K then
			AudioFX.Play("UiClick")
			modal.Visible = not modal.Visible
			if modal.Visible then
				rebuildBody()
			end
		end
	end)

	KeybindController.OnChanged(function()
		if modal.Visible then
			rebuildBody()
		end
	end)

	Remotes.Get("ProfileSync").OnClientEvent:Connect(function(raw: unknown)
		if typeof(raw) ~= "table" then
			return
		end
		local prof = raw :: { [string]: unknown }
		local s = prof.settings
		if typeof(s) == "table" then
			local st = s :: GameConfig.PlayerSettings
			Settings = table.clone(st)
			if st.language == "en" or st.language == "vi" then
				Lang = st.language
			end
			openBtn.Text = `{Localization.T(Lang, "pro_btn")} (K)`
			if modal.Visible then
				rebuildBody()
			end
		end
	end)
end

return ProSettingsUI
