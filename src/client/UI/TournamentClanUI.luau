--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AudioFX = require(Shared:WaitForChild("AudioFX"))
local CompetitiveConfig = require(Shared:WaitForChild("CompetitiveConfig"))
local Localization = require(Shared:WaitForChild("Localization"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local WeaponConfig = require(Shared:WaitForChild("WeaponConfig"))

local KeybindController = require(script.Parent.Parent.KeybindController)
local ReplayController = require(script.Parent.Parent.ReplayController)
local WeaponController = require(script.Parent.Parent.WeaponController)

type BracketMatchRow = {
	roundIndex: number,
	matchIndex: number,
	nameA: string,
	nameB: string,
	idA: string,
	idB: string,
	winnerId: string,
	status: string,
}

type ClanBoardRow = {
	tag: string,
	weeklyXp: number,
	level: number,
	memberCount: number,
}

local TournamentClanUI = {}

local LocalPlayer = Players.LocalPlayer
local Lang = "vi"
local ActiveTab: "Tourney" | "Clan" | "Bot" = "Tourney"
local SelectedBotDiff = "Contender"
local BestBotDiff = ""
local TournamentWins = 0

local TourneyActive = false
local TourneyInQueue = false
local TourneyInMatch = false
local TourneyQueueCount = 0
local TourneyCountdown = 0
local TourneyChampion = ""
local TourneyRoundKey = "tourney_round_qf"
local TourneyRounds: { { [string]: BracketMatchRow } } = {}

local MyClanTag = ""
local MyClanLevel = 1
local MyClanWeeklyXp = 0
local MyClanMembers = 0
local MyClanXpContributed = 0
local ClanNotice = ""
local ClanBoard: { ClanBoardRow } = {}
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
	violet = Color3.fromRGB(167, 139, 250),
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

local function styleText(inst: TextLabel | TextButton | TextBox, minSz: number, maxSz: number)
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

function TournamentClanUI.Init()
	-- Lifecycle hook for Controller Registry
end

function TournamentClanUI.Start()
	if Started then
		return
	end
	Started = true

	local gui = Instance.new("ScreenGui")
	gui.Name = "RISEVALS_TOURNEY_CLAN_UI"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 15
	gui.Parent = LocalPlayer:WaitForChild("PlayerGui")

	-- Compact Top-Left Hub Pill (positioned cleanly beneath ProSettingsUI, 0 overlap with TopScoreboard!)
	local openBtn = makeBtn(
		gui,
		`{Localization.T(Lang, "tc_btn")} (J)`,
		UDim2.fromScale(0.105, 0.044),
		UDim2.fromScale(0.205, 0.068),
		THEME.bg,
		THEME.violet,
		THEME.violet
	)
	local btnSz = Instance.new("UISizeConstraint")
	btnSz.MinSize = Vector2.new(96, 28)
	btnSz.MaxSize = Vector2.new(148, 40)
	btnSz.Parent = openBtn

	-- Crisp Killcam POV Overlay Banner (bottom-center broadcast bar)
	local killcamBar = Instance.new("Frame")
	killcamBar.Name = "KillcamOverlayBanner"
	killcamBar.AnchorPoint = Vector2.new(0.5, 1)
	killcamBar.Size = UDim2.fromScale(0.54, 0.068)
	killcamBar.Position = UDim2.fromScale(0.5, 0.90)
	killcamBar.BackgroundColor3 = THEME.bg
	killcamBar.BackgroundTransparency = 0.06
	killcamBar.BorderSizePixel = 0
	killcamBar.Visible = false
	local kcSz = Instance.new("UISizeConstraint")
	kcSz.MinSize = Vector2.new(320, 40)
	kcSz.MaxSize = Vector2.new(660, 62)
	kcSz.Parent = killcamBar
	styleBox(killcamBar, 10, THEME.coral)
	killcamBar.Parent = gui

	local killcamLabel = Instance.new("TextLabel")
	killcamLabel.Name = "KillcamLabel"
	killcamLabel.Size = UDim2.fromScale(0.96, 0.84)
	killcamLabel.Position = UDim2.fromScale(0.02, 0.08)
	killcamLabel.BackgroundTransparency = 1
	killcamLabel.Font = Enum.Font.GothamBlack
	killcamLabel.TextColor3 = THEME.coral
	killcamLabel.Text = Localization.T(Lang, "killcam_banner")
	styleText(killcamLabel, 10, 16)
	killcamLabel.Parent = killcamBar

	-- Main 3-Tab Hub Modal
	local modal = Instance.new("Frame")
	modal.Name = "TournamentClanModal"
	modal.AnchorPoint = Vector2.new(0.5, 0.5)
	modal.Size = UDim2.fromScale(0.62, 0.74)
	modal.Position = UDim2.fromScale(0.5, 0.5)
	modal.BackgroundColor3 = THEME.bg
	modal.BorderSizePixel = 0
	modal.Visible = false
	local ar = Instance.new("UIAspectRatioConstraint")
	ar.AspectRatio = 1.32
	ar.AspectType = Enum.AspectType.FitWithinMaxSize
	ar.Parent = modal
	local sz = Instance.new("UISizeConstraint")
	sz.MinSize = Vector2.new(360, 290)
	sz.MaxSize = Vector2.new(720, 560)
	sz.Parent = modal
	styleBox(modal, 12, THEME.violet)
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
		WeaponController.SetModalActive("TournamentClanModal", modal.Visible)
	end)

	local titleLbl = Instance.new("TextLabel")
	titleLbl.Size = UDim2.fromScale(0.80, 0.085)
	titleLbl.Position = UDim2.fromScale(0.04, 0.02)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Text = Localization.T(Lang, "tc_title")
	titleLbl.TextColor3 = THEME.accent
	titleLbl.Font = Enum.Font.GothamBlack
	titleLbl.TextXAlignment = Enum.TextXAlignment.Left
	styleText(titleLbl, 11, 17)
	titleLbl.Parent = modal

	local closeBtn = makeBtn(modal, "X", UDim2.fromScale(0.08, 0.075), UDim2.fromScale(0.89, 0.025), THEME.surface, THEME.fg, THEME.border)

	local tabTourneyBtn = makeBtn(modal, Localization.T(Lang, "tc_tab_tourney"), UDim2.fromScale(0.29, 0.075), UDim2.fromScale(0.04, 0.115), THEME.accent, THEME.bg, nil)
	local tabClanBtn = makeBtn(modal, Localization.T(Lang, "tc_tab_clan"), UDim2.fromScale(0.29, 0.075), UDim2.fromScale(0.355, 0.115), THEME.surface, THEME.fg, THEME.border)
	local tabBotBtn = makeBtn(modal, Localization.T(Lang, "tc_tab_bot"), UDim2.fromScale(0.29, 0.075), UDim2.fromScale(0.67, 0.115), THEME.surface, THEME.fg, THEME.border)

	local bodyScroll = Instance.new("ScrollingFrame")
	bodyScroll.Name = "HubBodyScroll"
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

	local function clearRows()
		for _, ch in bodyScroll:GetChildren() do
			if ch:IsA("Frame") or ch:IsA("TextButton") or ch:IsA("TextLabel") then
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

	local function addLabel(parent: Frame, text: string, size: UDim2, pos: UDim2, col: Color3, align: Enum.TextXAlignment?)
		local l = Instance.new("TextLabel")
		l.Size = size
		l.Position = pos
		l.BackgroundTransparency = 1
		l.Text = text
		l.TextColor3 = col
		l.Font = Enum.Font.GothamBold
		l.TextXAlignment = align or Enum.TextXAlignment.Left
		styleText(l, 9, 14)
		l.Parent = parent
	end

	local rebuild: () -> ()
	rebuild = function()
		clearRows()
		openBtn.Text = `{Localization.T(Lang, "tc_btn")} (J)`
		titleLbl.Text = Localization.T(Lang, "tc_title")
		tabTourneyBtn.Text = Localization.T(Lang, "tc_tab_tourney")
		tabClanBtn.Text = Localization.T(Lang, "tc_tab_clan")
		tabBotBtn.Text = Localization.T(Lang, "tc_tab_bot")

		tabTourneyBtn.BackgroundColor3 = if ActiveTab == "Tourney" then THEME.accent else THEME.surface
		tabTourneyBtn.TextColor3 = if ActiveTab == "Tourney" then THEME.bg else THEME.fg
		tabClanBtn.BackgroundColor3 = if ActiveTab == "Clan" then THEME.accent else THEME.surface
		tabClanBtn.TextColor3 = if ActiveTab == "Clan" then THEME.bg else THEME.fg
		tabBotBtn.BackgroundColor3 = if ActiveTab == "Bot" then THEME.accent else THEME.surface
		tabBotBtn.TextColor3 = if ActiveTab == "Bot" then THEME.bg else THEME.fg

		if ActiveTab == "Tourney" then
			-- Header + Join / Start Now / Leave Actions
			local head = makeRow(48, THEME.gold)
			addLabel(
				head,
				`{Localization.T(Lang, "tourney_rewards")} · Wins: {TournamentWins}`,
				UDim2.fromScale(0.94, 0.84),
				UDim2.fromScale(0.03, 0.08),
				THEME.gold,
				Enum.TextXAlignment.Left
			)

			local ctrlRow = makeRow(46, THEME.accent)
			local statusTxt = if TourneyActive
				then `{Localization.T(Lang, TourneyRoundKey)}`
				elseif TourneyInQueue then `Queue {TourneyQueueCount}/8 · {TourneyCountdown}s`
				else Localization.T(Lang, "tourney_waiting")
			addLabel(ctrlRow, statusTxt, UDim2.fromScale(0.50, 0.84), UDim2.fromScale(0.03, 0.08), THEME.fg, Enum.TextXAlignment.Left)

			if not TourneyActive then
				if not TourneyInQueue then
					local joinB = makeBtn(ctrlRow, Localization.T(Lang, "tourney_join"), UDim2.fromScale(0.42, 0.72), UDim2.fromScale(0.55, 0.14), THEME.ok, THEME.bg, nil)
					joinB.Activated:Connect(function()
						AudioFX.Play("UiClick")
						Remotes.Get("TournamentAction"):FireServer({ action = "Join" })
					end)
				else
					local startB = makeBtn(ctrlRow, Localization.T(Lang, "tourney_start_now"), UDim2.fromScale(0.24, 0.72), UDim2.fromScale(0.54, 0.14), THEME.gold, THEME.bg, nil)
					local leaveB = makeBtn(ctrlRow, Localization.T(Lang, "tourney_leave"), UDim2.fromScale(0.18, 0.72), UDim2.fromScale(0.80, 0.14), THEME.elevated, THEME.coral, THEME.coral)
					startB.Activated:Connect(function()
						AudioFX.Play("UiClick")
						Remotes.Get("TournamentAction"):FireServer({ action = "StartNow" })
					end)
					leaveB.Activated:Connect(function()
						AudioFX.Play("UiClick")
						Remotes.Get("TournamentAction"):FireServer({ action = "Leave" })
					end)
				end
			elseif TourneyInMatch then
				local leaveB = makeBtn(ctrlRow, Localization.T(Lang, "tourney_leave"), UDim2.fromScale(0.22, 0.72), UDim2.fromScale(0.75, 0.14), THEME.elevated, THEME.coral, THEME.coral)
				leaveB.Activated:Connect(function()
					AudioFX.Play("UiClick")
					Remotes.Get("TournamentAction"):FireServer({ action = "Leave" })
				end)
			end

			if TourneyChampion ~= "" then
				local champRow = makeRow(46, THEME.gold)
				addLabel(champRow, `{Localization.T(Lang, "tourney_champion")}: {TourneyChampion}`, UDim2.fromScale(0.94, 0.84), UDim2.fromScale(0.03, 0.08), THEME.gold, Enum.TextXAlignment.Center)
			end

			-- Live 8-Player Single-Elimination Bracket Tree (Quarterfinals -> Semifinals -> Finals)
			for rIdx = 1, 3 do
				local roundMap = TourneyRounds[rIdx]
				if roundMap ~= nil then
					local rHead = makeRow(30, THEME.violet)
					addLabel(rHead, Localization.T(Lang, CompetitiveConfig.GetRoundLabelKey(rIdx)), UDim2.fromScale(0.94, 0.84), UDim2.fromScale(0.03, 0.08), THEME.violet, Enum.TextXAlignment.Left)
					local matchCount = if rIdx == 1 then 4 elseif rIdx == 2 then 2 else 1
					for mIdx = 1, matchCount do
						local m = roundMap[tostring(mIdx)]
						if m ~= nil then
							local stroke = if m.status == "Active" then THEME.gold elseif m.status == "Done" then THEME.ok else THEME.border
							local mRow = makeRow(38, stroke)
							local aWin = m.winnerId ~= "" and m.winnerId == m.idA
							local bWin = m.winnerId ~= "" and m.winnerId == m.idB
							local prefixA = if aWin then "* " else ""
							local prefixB = if bWin then "* " else ""
							addLabel(mRow, `{prefixA}{m.nameA}  vs  {prefixB}{m.nameB}`, UDim2.fromScale(0.74, 0.84), UDim2.fromScale(0.03, 0.08), THEME.fg, Enum.TextXAlignment.Left)
							addLabel(
								mRow,
								string.upper(m.status),
								UDim2.fromScale(0.20, 0.84),
								UDim2.fromScale(0.78, 0.08),
								if m.status == "Active" then THEME.gold elseif m.status == "Done" then THEME.ok else THEME.muted,
								Enum.TextXAlignment.Right
							)
						end
					end
				end
			end
		elseif ActiveTab == "Clan" then
			-- My Clan Status Card
			local statusCard = makeRow(54, if MyClanTag ~= "" then THEME.accent else THEME.border)
			if MyClanTag ~= "" then
				addLabel(
					statusCard,
					`[{MyClanTag}] · {Localization.T(Lang, "clan_level")} {MyClanLevel} · {MyClanWeeklyXp} XP · {MyClanMembers} Members ({Localization.T(Lang, "clan_xp")}: {MyClanXpContributed})`,
					UDim2.fromScale(0.72, 0.84),
					UDim2.fromScale(0.03, 0.08),
					THEME.accent,
					Enum.TextXAlignment.Left
				)
				local leaveB = makeBtn(statusCard, Localization.T(Lang, "clan_leave"), UDim2.fromScale(0.20, 0.68), UDim2.fromScale(0.77, 0.16), THEME.elevated, THEME.coral, THEME.coral)
				leaveB.Activated:Connect(function()
					AudioFX.Play("UiClick")
					Remotes.Get("ClanAction"):FireServer({ action = "Leave" })
				end)
			else
				addLabel(statusCard, Localization.T(Lang, "clan_none"), UDim2.fromScale(0.94, 0.84), UDim2.fromScale(0.03, 0.08), THEME.muted, Enum.TextXAlignment.Left)
			end

			-- Create / Join [TAG] Input Bar
			local inputRow = makeRow(48, THEME.gold)
			local tagBox = Instance.new("TextBox")
			tagBox.Size = UDim2.fromScale(0.46, 0.72)
			tagBox.Position = UDim2.fromScale(0.03, 0.14)
			tagBox.BackgroundColor3 = THEME.elevated
			tagBox.PlaceholderText = Localization.T(Lang, "clan_header")
			tagBox.Text = ""
			tagBox.TextColor3 = THEME.fg
			tagBox.Font = Enum.Font.GothamBlack
			tagBox.ClearTextOnFocus = false
			tagBox.BorderSizePixel = 0
			styleText(tagBox, 10, 14)
			styleBox(tagBox, 6, THEME.border)
			tagBox.Parent = inputRow

			local createB = makeBtn(inputRow, Localization.T(Lang, "clan_create"), UDim2.fromScale(0.22, 0.72), UDim2.fromScale(0.51, 0.14), THEME.accent, THEME.bg, nil)
			local joinB = makeBtn(inputRow, Localization.T(Lang, "clan_join"), UDim2.fromScale(0.22, 0.72), UDim2.fromScale(0.75, 0.14), THEME.ok, THEME.bg, nil)
			createB.Activated:Connect(function()
				AudioFX.Play("UiClick")
				Remotes.Get("ClanAction"):FireServer({ action = "Create", tag = tagBox.Text })
			end)
			joinB.Activated:Connect(function()
				AudioFX.Play("UiClick")
				Remotes.Get("ClanAction"):FireServer({ action = "Join", tag = tagBox.Text })
			end)

			if ClanNotice ~= "" then
				local errRow = makeRow(34, THEME.coral)
				addLabel(errRow, Localization.T(Lang, "clan_err_invalid"), UDim2.fromScale(0.94, 0.84), UDim2.fromScale(0.03, 0.08), THEME.coral, Enum.TextXAlignment.Center)
			end

			-- Weekly Clan Leaderboard Table
			local lbHead = makeRow(34, THEME.gold)
			addLabel(lbHead, Localization.T(Lang, "clan_weekly_board"), UDim2.fromScale(0.94, 0.84), UDim2.fromScale(0.03, 0.08), THEME.gold, Enum.TextXAlignment.Left)

			for idx, row in ClanBoard do
				local r = makeRow(38, if row.tag == MyClanTag then THEME.accent else THEME.border)
				addLabel(r, `#{idx}  [{row.tag}]  Lv.{row.level}  ({row.memberCount})`, UDim2.fromScale(0.64, 0.84), UDim2.fromScale(0.03, 0.08), THEME.fg, Enum.TextXAlignment.Left)
				addLabel(r, `{row.weeklyXp} XP`, UDim2.fromScale(0.28, 0.84), UDim2.fromScale(0.69, 0.08), THEME.gold, Enum.TextXAlignment.Right)
			end
		else
			-- Smart Bot AI Difficulty Selector (Rookie / Contender / Onyx / Archnemesis)
			local bh = makeRow(44, THEME.accent)
			local bestStr = if BestBotDiff ~= "" then BestBotDiff else "-"
			addLabel(bh, `{Localization.T(Lang, "bot_header")} · {Localization.T(Lang, "bot_best")}: {bestStr}`, UDim2.fromScale(0.94, 0.84), UDim2.fromScale(0.03, 0.08), THEME.accent, Enum.TextXAlignment.Left)

			for _, diffId in CompetitiveConfig.DifficultyOrder do
				local def = CompetitiveConfig.GetDifficulty(diffId)
				local isSel = SelectedBotDiff == diffId
				local row = makeRow(54, if isSel then THEME.gold else THEME.border)
				local desc = `{Localization.T(Lang, def.nameKey)} · React {math.floor(def.reactionDelaySec * 1000)}ms · Cone {def.accuracyConeDeg}° · Slide {math.floor(def.slideJumpChance * 100)}%`
				addLabel(row, desc, UDim2.fromScale(0.72, 0.84), UDim2.fromScale(0.03, 0.08), if isSel then THEME.gold else THEME.fg, Enum.TextXAlignment.Left)
				local pickB = makeBtn(
					row,
					if isSel then Localization.T(Lang, "bot_selected") else diffId,
					UDim2.fromScale(0.22, 0.68),
					UDim2.fromScale(0.75, 0.16),
					if isSel then THEME.gold else THEME.elevated,
					if isSel then THEME.bg else THEME.accent,
					if isSel then nil else THEME.accent
				)
				pickB.Activated:Connect(function()
					AudioFX.Play("UiClick")
					SelectedBotDiff = diffId
					Remotes.Get("BotDifficultySet"):FireServer(diffId)
					rebuild()
				end)
			end
		end
	end

	openBtn.Activated:Connect(function()
		AudioFX.Play("UiClick")
		modal.Visible = not modal.Visible
		if modal.Visible then
			Remotes.Get("TournamentAction"):FireServer({ action = "Refresh" })
			Remotes.Get("ClanAction"):FireServer({ action = "Refresh" })
			rebuild()
		end
	end)

	closeBtn.Activated:Connect(function()
		AudioFX.Play("UiClick")
		modal.Visible = false
	end)

	tabTourneyBtn.Activated:Connect(function()
		AudioFX.Play("UiClick")
		ActiveTab = "Tourney"
		rebuild()
	end)
	tabClanBtn.Activated:Connect(function()
		AudioFX.Play("UiClick")
		ActiveTab = "Clan"
		rebuild()
	end)
	tabBotBtn.Activated:Connect(function()
		AudioFX.Play("UiClick")
		ActiveTab = "Bot"
		rebuild()
	end)

	UserInputService.InputBegan:Connect(function(input: InputObject, gp: boolean)
		if gp or KeybindController.IsCapturing() then
			return
		end
		if input.KeyCode == Enum.KeyCode.J then
			AudioFX.Play("UiClick")
			modal.Visible = not modal.Visible
			if modal.Visible then
				Remotes.Get("TournamentAction"):FireServer({ action = "Refresh" })
				Remotes.Get("ClanAction"):FireServer({ action = "Refresh" })
				rebuild()
			end
		end
	end)

	-- Bind Killcam POV Overlay Banner
	ReplayController.SetBannerListener(function(st: ReplayController.KillcamBannerState)
		killcamBar.Visible = st.active
		if st.active then
			local wdef = WeaponConfig.Get(st.weaponId)
			local wname = if wdef ~= nil then Localization.T(Lang, wdef.nameKey) else st.weaponId
			local hsTag = if st.headshot then " [HS]" else ""
			killcamLabel.Text = `KILLCAM · {st.killerDisplay} [{wname}{hsTag}] · {Localization.T(Lang, "killcam_banner")}`
		end
	end)

	Remotes.Get("TournamentUpdate").OnClientEvent:Connect(function(raw: unknown)
		if typeof(raw) ~= "table" then
			return
		end
		local data = raw :: { [string]: unknown }
		TourneyActive = data.active == true
		TourneyInQueue = data.inQueue == true
		TourneyInMatch = data.inTournament == true
		TourneyQueueCount = if typeof(data.queueCount) == "number" then data.queueCount else 0
		TourneyCountdown = if typeof(data.countdownLeft) == "number" then data.countdownLeft else 0
		if typeof(data.bracket) == "table" then
			local b = data.bracket :: { [string]: unknown }
			TourneyChampion = if typeof(b.championName) == "string" then b.championName else ""
			TourneyRoundKey = if typeof(b.roundLabelKey) == "string" then b.roundLabelKey else "tourney_round_qf"
			if typeof(b.rounds) == "table" then
				TourneyRounds = b.rounds :: { { [string]: BracketMatchRow } }
			end
		else
			TourneyChampion = ""
			TourneyRounds = {}
		end
		if modal.Visible and ActiveTab == "Tourney" then
			rebuild()
		end
	end)

	Remotes.Get("ClanUpdate").OnClientEvent:Connect(function(raw: unknown)
		if typeof(raw) ~= "table" then
			return
		end
		local data = raw :: { [string]: unknown }
		MyClanTag = if typeof(data.myTag) == "string" then data.myTag else ""
		MyClanLevel = if typeof(data.myLevel) == "number" then data.myLevel else 1
		MyClanWeeklyXp = if typeof(data.myWeeklyXp) == "number" then data.myWeeklyXp else 0
		MyClanMembers = if typeof(data.myMembers) == "number" then data.myMembers else 0
		MyClanXpContributed = if typeof(data.xpContributed) == "number" then data.xpContributed else 0
		ClanNotice = if typeof(data.notice) == "string" then data.notice else ""
		if typeof(data.leaderboard) == "table" then
			ClanBoard = data.leaderboard :: { ClanBoardRow }
		end
		if modal.Visible and ActiveTab == "Clan" then
			rebuild()
		end
	end)

	Remotes.Get("ProfileSync").OnClientEvent:Connect(function(raw: unknown)
		if typeof(raw) ~= "table" then
			return
		end
		local prof = raw :: { [string]: unknown }
		if typeof(prof.tournamentWins) == "number" then
			TournamentWins = prof.tournamentWins
		end
		if typeof(prof.botBestDifficulty) == "string" then
			BestBotDiff = prof.botBestDifficulty
		end
		if typeof(prof.clanTag) == "string" then
			MyClanTag = prof.clanTag
		end
		local s = prof.settings
		if typeof(s) == "table" then
			local langVal = (s :: { [string]: unknown }).language
			if langVal == "en" or langVal == "vi" then
				Lang = langVal
				openBtn.Text = `{Localization.T(Lang, "tc_btn")} (J)`
			end
		end
		if modal.Visible then
			rebuild()
		end
	end)
end

return TournamentClanUI
