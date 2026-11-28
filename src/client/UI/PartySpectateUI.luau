--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AudioFX = require(Shared:WaitForChild("AudioFX"))
local Localization = require(Shared:WaitForChild("Localization"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local SpectateController = require(script.Parent.Parent.SpectateController)
local WeaponController = require(script.Parent.Parent.WeaponController)

type PartyMemberRow = {
	userId: number,
	name: string,
	isLeader: boolean,
}

type PartySnapshot = {
	inParty: boolean,
	leaderUserId: number,
	members: { PartyMemberRow },
	pendingInvite: { fromUserId: number, fromName: string }?,
}

local PartySpectateUI = {}

local LocalPlayer = Players.LocalPlayer
local Lang = "vi"
local PartyState: PartySnapshot = { inParty = false, leaderUserId = 0, members = {}, pendingInvite = nil }
local RematchVoted = false
local GlobalBannerToken = 0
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

function PartySpectateUI.Init()
	-- Lifecycle hook for Controller Registry
end

function PartySpectateUI.Start()
	if Started then
		return
	end
	Started = true

	local gui = Instance.new("ScreenGui")
	gui.Name = "RISEVALS_SOCIAL_UI"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 10
	gui.Parent = LocalPlayer:WaitForChild("PlayerGui")

	-- 1. Top-Left Quick Social Pill (Party [U] & Spectate)
	local quickBar = Instance.new("Frame")
	quickBar.Name = "SocialQuickBar"
	quickBar.Size = UDim2.fromScale(0.18, 0.046)
	quickBar.Position = UDim2.fromScale(0.015, 0.015)
	quickBar.BackgroundTransparency = 1
	local qSize = Instance.new("UISizeConstraint")
	qSize.MinSize = Vector2.new(150, 30)
	qSize.MaxSize = Vector2.new(250, 42)
	qSize.Parent = quickBar
	quickBar.Parent = gui

	local partyToggleBtn = makeBtn(quickBar, Localization.T(Lang, "party_btn") .. " (U)", UDim2.fromScale(0.48, 1), UDim2.fromScale(0, 0), THEME.bg, THEME.accent, THEME.accent)
	local specToggleBtn = makeBtn(quickBar, Localization.T(Lang, "spectate_btn"), UDim2.fromScale(0.48, 1), UDim2.fromScale(0.52, 0), THEME.bg, THEME.fg, THEME.border)

	-- 2. Online Party / Squad Modal (Key U)
	local partyModal = Instance.new("Frame")
	partyModal.Name = "PartyModal"
	partyModal.AnchorPoint = Vector2.new(0.5, 0.5)
	partyModal.Size = UDim2.fromScale(0.44, 0.58)
	partyModal.Position = UDim2.fromScale(0.5, 0.5)
	partyModal.BackgroundColor3 = THEME.bg
	partyModal.BorderSizePixel = 0
	partyModal.Visible = false
	local pAr = Instance.new("UIAspectRatioConstraint")
	pAr.AspectRatio = 1.15
	pAr.AspectType = Enum.AspectType.FitWithinMaxSize
	pAr.Parent = partyModal
	local pSz = Instance.new("UISizeConstraint")
	pSz.MinSize = Vector2.new(300, 260)
	pSz.MaxSize = Vector2.new(500, 440)
	pSz.Parent = partyModal
	styleBox(partyModal, 12, THEME.accent)
	partyModal.Parent = gui

	local function bindModalUnlock(frame: Frame, modalId: string)
		local unlock = Instance.new("TextButton")
		unlock.Name = "ModalCursorUnlock"
		unlock.Size = UDim2.fromScale(1, 1)
		unlock.BackgroundTransparency = 1
		unlock.Text = ""
		unlock.AutoButtonColor = false
		unlock.Modal = true
		unlock.ZIndex = 0
		unlock.Parent = frame
		frame:GetPropertyChangedSignal("Visible"):Connect(function()
			WeaponController.SetModalActive(modalId, frame.Visible)
		end)
	end
	bindModalUnlock(partyModal, "PartyModal")

	local partyTitle = Instance.new("TextLabel")
	partyTitle.Size = UDim2.fromScale(0.80, 0.10)
	partyTitle.Position = UDim2.fromScale(0.04, 0.02)
	partyTitle.BackgroundTransparency = 1
	partyTitle.Text = Localization.T(Lang, "party_title")
	partyTitle.TextColor3 = THEME.accent
	partyTitle.Font = Enum.Font.GothamBlack
	partyTitle.TextXAlignment = Enum.TextXAlignment.Left
	styleText(partyTitle, 11, 16)
	partyTitle.Parent = partyModal

	local partyClose = makeBtn(partyModal, "X", UDim2.fromScale(0.10, 0.085), UDim2.fromScale(0.86, 0.025), THEME.surface, THEME.fg, THEME.border)
	partyClose.Activated:Connect(function()
		AudioFX.Play("UiClick")
		partyModal.Visible = false
	end)

	local partyScroll = Instance.new("ScrollingFrame")
	partyScroll.Size = UDim2.fromScale(0.92, 0.72)
	partyScroll.Position = UDim2.fromScale(0.04, 0.14)
	partyScroll.BackgroundTransparency = 1
	partyScroll.BorderSizePixel = 0
	partyScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	partyScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	partyScroll.ScrollBarThickness = 5
	partyScroll.Parent = partyModal
	local pList = Instance.new("UIListLayout")
	pList.Padding = UDim.new(0, 6)
	pList.Parent = partyScroll

	local partyActionBtn = makeBtn(partyModal, Localization.T(Lang, "party_create"), UDim2.fromScale(0.92, 0.10), UDim2.fromScale(0.04, 0.87), THEME.accent, THEME.bg, nil)
	partyActionBtn.Activated:Connect(function()
		AudioFX.Play("UiClick")
		if PartyState.inParty then
			Remotes.Get("PartyAction"):FireServer({ action = "Leave" })
		else
			Remotes.Get("PartyAction"):FireServer({ action = "Create" })
		end
	end)

	-- 3. Incoming Party Invite Toast
	local inviteToast = Instance.new("Frame")
	inviteToast.Name = "PartyInviteToast"
	inviteToast.AnchorPoint = Vector2.new(0.5, 0)
	inviteToast.Size = UDim2.fromScale(0.36, 0.08)
	inviteToast.Position = UDim2.fromScale(0.5, 0.17)
	inviteToast.BackgroundColor3 = THEME.bg
	inviteToast.BorderSizePixel = 0
	inviteToast.Visible = false
	local iSz = Instance.new("UISizeConstraint")
	iSz.MinSize = Vector2.new(260, 48)
	iSz.MaxSize = Vector2.new(440, 66)
	iSz.Parent = inviteToast
	styleBox(inviteToast, 10, THEME.ok)
	inviteToast.Parent = gui

	local inviteLbl = Instance.new("TextLabel")
	inviteLbl.Size = UDim2.fromScale(0.56, 1)
	inviteLbl.Position = UDim2.fromScale(0.03, 0)
	inviteLbl.BackgroundTransparency = 1
	inviteLbl.Text = ""
	inviteLbl.TextColor3 = THEME.fg
	inviteLbl.Font = Enum.Font.GothamBold
	inviteLbl.TextXAlignment = Enum.TextXAlignment.Left
	styleText(inviteLbl, 9, 13)
	inviteLbl.Parent = inviteToast

	local accBtn = makeBtn(inviteToast, Localization.T(Lang, "party_accept"), UDim2.fromScale(0.18, 0.68), UDim2.fromScale(0.61, 0.16), THEME.ok, THEME.bg, nil)
	local decBtn = makeBtn(inviteToast, Localization.T(Lang, "party_decline"), UDim2.fromScale(0.17, 0.68), UDim2.fromScale(0.81, 0.16), THEME.surface, THEME.coral, THEME.coral)
	accBtn.Activated:Connect(function()
		AudioFX.Play("UiClick")
		Remotes.Get("PartyAction"):FireServer({ action = "Accept" })
		inviteToast.Visible = false
	end)
	decBtn.Activated:Connect(function()
		AudioFX.Play("UiClick")
		Remotes.Get("PartyAction"):FireServer({ action = "Decline" })
		inviteToast.Visible = false
	end)

	-- 4. Instant Rematch Vote Banner
	local rematchCard = Instance.new("Frame")
	rematchCard.Name = "RematchBanner"
	rematchCard.AnchorPoint = Vector2.new(0.5, 0)
	rematchCard.Size = UDim2.fromScale(0.32, 0.085)
	rematchCard.Position = UDim2.fromScale(0.5, 0.22)
	rematchCard.BackgroundColor3 = THEME.bg
	rematchCard.BorderSizePixel = 0
	rematchCard.Visible = false
	local rSz = Instance.new("UISizeConstraint")
	rSz.MinSize = Vector2.new(250, 50)
	rSz.MaxSize = Vector2.new(400, 68)
	rSz.Parent = rematchCard
	styleBox(rematchCard, 10, THEME.gold)
	rematchCard.Parent = gui
	bindModalUnlock(rematchCard, "RematchBanner")

	local rematchLbl = Instance.new("TextLabel")
	rematchLbl.Size = UDim2.fromScale(0.54, 1)
	rematchLbl.Position = UDim2.fromScale(0.04, 0)
	rematchLbl.BackgroundTransparency = 1
	rematchLbl.Text = Localization.T(Lang, "rematch_prompt")
	rematchLbl.TextColor3 = THEME.gold
	rematchLbl.Font = Enum.Font.GothamBlack
	rematchLbl.TextXAlignment = Enum.TextXAlignment.Left
	styleText(rematchLbl, 10, 15)
	rematchLbl.Parent = rematchCard

	local rematchBtn = makeBtn(rematchCard, Localization.T(Lang, "rematch_btn"), UDim2.fromScale(0.38, 0.68), UDim2.fromScale(0.59, 0.16), THEME.gold, THEME.bg, nil)
	rematchBtn.Activated:Connect(function()
		if not RematchVoted then
			RematchVoted = true
			AudioFX.Play("UiClick")
			Remotes.Get("RematchVote"):FireServer()
			rematchBtn.Text = Localization.T(Lang, "rematch_waiting")
			rematchBtn.BackgroundColor3 = THEME.ok
		end
	end)

	-- 5. Live Spectate Overlay Bar
	local specBar = Instance.new("Frame")
	specBar.Name = "SpectateBar"
	specBar.AnchorPoint = Vector2.new(0.5, 1)
	specBar.Size = UDim2.fromScale(0.38, 0.068)
	specBar.Position = UDim2.fromScale(0.5, 0.80)
	specBar.BackgroundColor3 = THEME.bg
	specBar.BorderSizePixel = 0
	specBar.Visible = false
	local sSz = Instance.new("UISizeConstraint")
	sSz.MinSize = Vector2.new(280, 40)
	sSz.MaxSize = Vector2.new(460, 56)
	sSz.Parent = specBar
	styleBox(specBar, 10, THEME.accent)
	specBar.Parent = gui
	bindModalUnlock(specBar, "SpectateBar")

	local specPrevBtn = makeBtn(specBar, Localization.T(Lang, "spectate_prev"), UDim2.fromScale(0.16, 0.72), UDim2.fromScale(0.02, 0.14), THEME.surface, THEME.fg, THEME.border)
	local specNameLbl = Instance.new("TextLabel")
	specNameLbl.Size = UDim2.fromScale(0.44, 1)
	specNameLbl.Position = UDim2.fromScale(0.19, 0)
	specNameLbl.BackgroundTransparency = 1
	specNameLbl.Text = ""
	specNameLbl.TextColor3 = THEME.accent
	specNameLbl.Font = Enum.Font.GothamBlack
	styleText(specNameLbl, 10, 14)
	specNameLbl.Parent = specBar
	local specNextBtn = makeBtn(specBar, Localization.T(Lang, "spectate_next"), UDim2.fromScale(0.16, 0.72), UDim2.fromScale(0.64, 0.14), THEME.surface, THEME.fg, THEME.border)
	local specExitBtn = makeBtn(specBar, Localization.T(Lang, "spectate_stop"), UDim2.fromScale(0.17, 0.72), UDim2.fromScale(0.81, 0.14), THEME.surface, THEME.coral, THEME.coral)

	specPrevBtn.Activated:Connect(function()
		AudioFX.Play("UiClick")
		SpectateController.RequestPrev()
	end)
	specNextBtn.Activated:Connect(function()
		AudioFX.Play("UiClick")
		SpectateController.RequestNext()
	end)
	specExitBtn.Activated:Connect(function()
		AudioFX.Play("UiClick")
		SpectateController.RequestStop()
	end)

	-- 6. Cross-Server Global 25+ Win Streak Banner
	local globalBanner = Instance.new("Frame")
	globalBanner.Name = "GlobalStreakBanner"
	globalBanner.AnchorPoint = Vector2.new(0.5, 0)
	globalBanner.Size = UDim2.fromScale(0.46, 0.056)
	globalBanner.Position = UDim2.fromScale(0.5, 0.105)
	globalBanner.BackgroundColor3 = THEME.bg
	globalBanner.BorderSizePixel = 0
	globalBanner.Visible = false
	local gSz = Instance.new("UISizeConstraint")
	gSz.MinSize = Vector2.new(280, 34)
	gSz.MaxSize = Vector2.new(560, 48)
	gSz.Parent = globalBanner
	styleBox(globalBanner, 10, THEME.gold)
	globalBanner.Parent = gui

	local globalLbl = Instance.new("TextLabel")
	globalLbl.Size = UDim2.fromScale(0.94, 1)
	globalLbl.Position = UDim2.fromScale(0.03, 0)
	globalLbl.BackgroundTransparency = 1
	globalLbl.Text = ""
	globalLbl.TextColor3 = THEME.gold
	globalLbl.Font = Enum.Font.GothamBlack
	styleText(globalLbl, 10, 15)
	globalLbl.Parent = globalBanner

	local function rebuildPartyModal()
		for _, ch in partyScroll:GetChildren() do
			if ch:IsA("Frame") then
				ch:Destroy()
			end
		end
		partyTitle.Text = Localization.T(Lang, "party_title")
		partyToggleBtn.Text = `{Localization.T(Lang, "party_btn")} (U)`
		specToggleBtn.Text = Localization.T(Lang, "spectate_btn")
		partyActionBtn.Text = if PartyState.inParty then Localization.T(Lang, "party_leave") else Localization.T(Lang, "party_create")
		partyActionBtn.BackgroundColor3 = if PartyState.inParty then THEME.coral else THEME.accent

		local inPartyIds: { [number]: boolean } = {}
		if PartyState.inParty and #PartyState.members > 0 then
			local isLeader = PartyState.leaderUserId == LocalPlayer.UserId
			for _, m in PartyState.members do
				inPartyIds[m.userId] = true
				local row = Instance.new("Frame")
				row.Size = UDim2.new(1, -8, 0, 38)
				row.BackgroundColor3 = THEME.surface
				row.BorderSizePixel = 0
				styleBox(row, 8, if m.isLeader then THEME.gold else THEME.border)
				row.Parent = partyScroll

				local lbl = Instance.new("TextLabel")
				lbl.Size = UDim2.fromScale(0.68, 1)
				lbl.Position = UDim2.fromScale(0.03, 0)
				lbl.BackgroundTransparency = 1
				lbl.Text = `{if m.isLeader then "[HOST] " else ""}{m.name}`
				lbl.TextColor3 = if m.isLeader then THEME.gold else THEME.fg
				lbl.Font = Enum.Font.GothamBold
				lbl.TextXAlignment = Enum.TextXAlignment.Left
				styleText(lbl, 10, 14)
				lbl.Parent = row

				if isLeader and m.userId ~= LocalPlayer.UserId then
					local kickBtn = makeBtn(row, Localization.T(Lang, "party_kick"), UDim2.fromScale(0.24, 0.72), UDim2.fromScale(0.73, 0.14), THEME.elevated, THEME.coral, THEME.coral)
					kickBtn.Activated:Connect(function()
						AudioFX.Play("UiClick")
						Remotes.Get("PartyAction"):FireServer({ action = "Kick", targetUserId = m.userId })
					end)
				end
			end
		else
			local emptyRow = Instance.new("Frame")
			emptyRow.Size = UDim2.new(1, -8, 0, 38)
			emptyRow.BackgroundColor3 = THEME.surface
			emptyRow.BorderSizePixel = 0
			styleBox(emptyRow, 8, THEME.border)
			emptyRow.Parent = partyScroll
			local el = Instance.new("TextLabel")
			el.Size = UDim2.fromScale(0.94, 1)
			el.Position = UDim2.fromScale(0.03, 0)
			el.BackgroundTransparency = 1
			el.Text = Localization.T(Lang, "party_empty")
			el.TextColor3 = THEME.muted
			el.Font = Enum.Font.GothamMedium
			styleText(el, 9, 13)
			el.Parent = emptyRow
		end

		-- Online players in server available to invite
		for _, other in Players:GetPlayers() do
			if other ~= LocalPlayer and not inPartyIds[other.UserId] then
				local row = Instance.new("Frame")
				row.Size = UDim2.new(1, -8, 0, 38)
				row.BackgroundColor3 = THEME.elevated
				row.BorderSizePixel = 0
				styleBox(row, 8, THEME.border)
				row.Parent = partyScroll

				local lbl = Instance.new("TextLabel")
				lbl.Size = UDim2.fromScale(0.68, 1)
				lbl.Position = UDim2.fromScale(0.03, 0)
				lbl.BackgroundTransparency = 1
				lbl.Text = other.Name
				lbl.TextColor3 = THEME.fg
				lbl.Font = Enum.Font.GothamBold
				lbl.TextXAlignment = Enum.TextXAlignment.Left
				styleText(lbl, 10, 14)
				lbl.Parent = row

				local invBtn = makeBtn(row, Localization.T(Lang, "party_invite"), UDim2.fromScale(0.24, 0.72), UDim2.fromScale(0.73, 0.14), THEME.accent, THEME.bg, nil)
				invBtn.Activated:Connect(function()
					AudioFX.Play("UiClick")
					Remotes.Get("PartyAction"):FireServer({ action = "Invite", targetUserId = other.UserId })
				end)
			end
		end
	end

	partyToggleBtn.Activated:Connect(function()
		AudioFX.Play("UiClick")
		partyModal.Visible = not partyModal.Visible
		if partyModal.Visible then
			rebuildPartyModal()
		end
	end)

	specToggleBtn.Activated:Connect(function()
		AudioFX.Play("UiClick")
		if SpectateController.GetState().active then
			SpectateController.RequestStop()
		else
			SpectateController.RequestStart()
		end
	end)

	UserInputService.InputBegan:Connect(function(input: InputObject, gp: boolean)
		if gp then
			return
		end
		if input.KeyCode == Enum.KeyCode.U then
			AudioFX.Play("UiClick")
			partyModal.Visible = not partyModal.Visible
			if partyModal.Visible then
				rebuildPartyModal()
			end
		end
	end)

	SpectateController.SetListener(function(st: SpectateController.SpectateState)
		specBar.Visible = st.active
		if st.active then
			specNameLbl.Text = `{Localization.T(Lang, "spectate_watching")}: {st.targetName} ({st.index}/{st.total})`
		end
	end)

	Remotes.Get("ProfileSync").OnClientEvent:Connect(function(raw: unknown)
		if typeof(raw) == "table" then
			local settings = (raw :: { [string]: unknown }).settings
			if typeof(settings) == "table" and typeof((settings :: { [string]: unknown }).language) == "string" then
				Lang = (settings :: { [string]: string }).language
				rebuildPartyModal()
			end
		end
	end)

	Remotes.Get("PartyStateUpdate").OnClientEvent:Connect(function(raw: unknown)
		if typeof(raw) ~= "table" then
			return
		end
		PartyState = raw :: PartySnapshot
		if PartyState.pendingInvite ~= nil then
			inviteLbl.Text = `{Localization.T(Lang, "party_invite_from")} {PartyState.pendingInvite.fromName}`
			accBtn.Text = Localization.T(Lang, "party_accept")
			decBtn.Text = Localization.T(Lang, "party_decline")
			inviteToast.Visible = true
		else
			inviteToast.Visible = false
		end
		if partyModal.Visible then
			rebuildPartyModal()
		end
	end)

	Remotes.Get("RematchVote").OnClientEvent:Connect(function(raw: unknown)
		if typeof(raw) ~= "table" then
			return
		end
		local ev = raw :: { [string]: unknown }
		if ev.active == true then
			RematchVoted = false
			rematchLbl.Text = Localization.T(Lang, "rematch_prompt")
			rematchBtn.Text = Localization.T(Lang, "rematch_btn")
			rematchBtn.BackgroundColor3 = THEME.gold
			rematchCard.Visible = true
		else
			rematchCard.Visible = false
		end
	end)

	Remotes.Get("GlobalStreakBanner").OnClientEvent:Connect(function(raw: unknown)
		if typeof(raw) ~= "table" then
			return
		end
		local ev = raw :: { [string]: unknown }
		local name = tostring(ev.playerName or "Champion")
		local streak = if typeof(ev.streak) == "number" then math.floor(ev.streak) else 25
		GlobalBannerToken += 1
		local myToken = GlobalBannerToken
		globalLbl.Text = `{Localization.T(Lang, "global_streak_banner")}: {name} ({streak}x)!`
		globalBanner.Visible = true
		AudioFX.Play("MatchPoint")
		task.delay(5.0, function()
			if GlobalBannerToken == myToken then
				globalBanner.Visible = false
			end
		end)
	end)
end

return PartySpectateUI
