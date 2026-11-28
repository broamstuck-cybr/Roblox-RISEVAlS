--!strict

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AudioFX = require(Shared:WaitForChild("AudioFX"))
local BallisticsConfig = require(Shared:WaitForChild("BallisticsConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SkinsWrapsConfig = require(Shared:WaitForChild("SkinsWrapsConfig"))
local WeaponModels = require(Shared:WaitForChild("WeaponModels"))

local VFXController = require(script.Parent.VFXController)

type RemoteVisualState = {
	userId: number,
	weaponId: string,
	skinId: string,
	wrapId: string,
	charmId: string,
	hasStowedShield: boolean,
}

local ReplicationController = {}

local LocalPlayer = Players.LocalPlayer
local VisualStates: { [number]: RemoteVisualState } = {}
local WorldModels: { [number]: Model? } = {}
local StowedShields: { [number]: Model? } = {}
local CharConns: { [number]: RBXScriptConnection? } = {}
local EnemyNames: { [string]: boolean } = {}
local InActiveCombat = false
local CurrentColorblindMode = "Default"
local Started = false

local function getEnemyPaletteColor(): Color3
	local pal = BallisticsConfig.GetPalette(CurrentColorblindMode)
	return Color3.fromRGB(pal.enemyRgb[1] or 255, pal.enemyRgb[2] or 72, pal.enemyRgb[3] or 64)
end

local function stripClanPrefix(displayName: string): string
	local stripped = string.match(displayName, "^%[[A-Z0-9]+%]%s+(.+)$")
	return stripped or displayName
end

local function applyHighlightToModel(model: Model, enabled: boolean)
	local existing = model:FindFirstChild("RisevalsEnemyHighlight")
	if enabled then
		local col = getEnemyPaletteColor()
		local hl: Highlight
		if existing ~= nil and existing:IsA("Highlight") then
			hl = existing
		else
			hl = Instance.new("Highlight")
			hl.Name = "RisevalsEnemyHighlight"
			hl.FillTransparency = 0.82
			hl.OutlineTransparency = 0.05
			hl.DepthMode = Enum.HighlightDepthMode.Occluded
			hl.Parent = model
		end
		hl.OutlineColor = col
		hl.FillColor = col
		hl.Enabled = true
	elseif existing ~= nil and existing:IsA("Highlight") then
		existing.Enabled = false
	end
end

local function syncEnemyHighlightForPlayer(player: Player)
	if player == LocalPlayer then
		return
	end
	local char = player.Character
	if char == nil then
		return
	end
	local shouldHighlight = InActiveCombat and (EnemyNames[player.Name] == true)
	applyHighlightToModel(char, shouldHighlight)
end

local function syncEnemyHighlightForBot(bot: Instance)
	if not bot:IsA("Model") then
		return
	end
	local isDuelBot = bot:GetAttribute("IsDuelBot") == true
	local isTowerBot = bot:GetAttribute("IsTowerBot") == true
	if isTowerBot then
		local hum = bot:FindFirstChildOfClass("Humanoid")
		applyHighlightToModel(bot, hum ~= nil and hum.Health > 0)
	elseif isDuelBot then
		local hum = bot:FindFirstChildOfClass("Humanoid")
		applyHighlightToModel(bot, InActiveCombat and hum ~= nil and hum.Health > 0)
	end
end

local function refreshAllEnemyHighlights()
	for _, p in Players:GetPlayers() do
		syncEnemyHighlightForPlayer(p)
	end
	for _, bot in CollectionService:GetTagged("PracticeBot") do
		syncEnemyHighlightForBot(bot)
	end
	for _, tBot in CollectionService:GetTagged("TowerBot") do
		syncEnemyHighlightForBot(tBot)
	end
end

function ReplicationController.SetColorblindMode(mode: string)
	if BallisticsConfig.PaletteById[mode] ~= nil then
		CurrentColorblindMode = mode
		refreshAllEnemyHighlights()
	end
end

function ReplicationController.IsEnemyModel(model: Model): boolean
	if model == LocalPlayer.Character then
		return false
	end
	if model:GetAttribute("IsTowerBot") == true or model:GetAttribute("IsDuelBot") == true or model:GetAttribute("IsPracticeBot") == true then
		return true
	end
	local pl = Players:GetPlayerFromCharacter(model)
	if pl ~= nil then
		if pl == LocalPlayer then
			return false
		end
		if InActiveCombat then
			return EnemyNames[pl.Name] == true
		end
		return false
	end
	return false
end

local function toColor3(raw: unknown, fallback: Color3): Color3
	if typeof(raw) == "table" then
		local rgb = raw :: { number }
		return Color3.fromRGB(rgb[1] or 0, rgb[2] or 229, rgb[3] or 255)
	end
	return fallback
end

local function clearRemoteModels(userId: number)
	local wm = WorldModels[userId]
	if wm ~= nil then
		wm:Destroy()
		WorldModels[userId] = nil
	end
	local ss = StowedShields[userId]
	if ss ~= nil then
		ss:Destroy()
		StowedShields[userId] = nil
	end
end

local function attachModelToLimb(model: Model, limb: BasePart, offset: CFrame, parentChar: Model)
	local handle = model:FindFirstChild("Handle") or model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
	if handle == nil or not handle:IsA("BasePart") then
		model:Destroy()
		return
	end
	model.PrimaryPart = handle
	for _, desc in model:GetDescendants() do
		if desc:IsA("BasePart") then
			desc.Anchored = false
			desc.CanCollide = false
			desc.CanQuery = false
			desc.CanTouch = false
			desc.Massless = true
		end
	end
	model:PivotTo(limb.CFrame * offset)
	local weld = Instance.new("WeldConstraint")
	weld.Name = "WorldWeaponWeld"
	weld.Part0 = limb
	weld.Part1 = handle
	weld.Parent = handle
	model.Parent = parentChar
end

local function rebuildRemoteCharacterModels(player: Player)
	if player == LocalPlayer then
		return
	end
	local userId = player.UserId
	clearRemoteModels(userId)
	local st = VisualStates[userId]
	local char = player.Character
	if st == nil or char == nil then
		return
	end

	local hand = char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")
	if hand ~= nil and hand:IsA("BasePart") then
		local wm = WeaponModels.BuildWorldModel(st.weaponId, st.skinId, st.wrapId, st.charmId)
		wm.Name = `WorldWeapon_{userId}`
		attachModelToLimb(wm, hand, CFrame.new(0, -0.2, -0.45) * CFrame.Angles(0, 0, 0), char)
		WorldModels[userId] = wm
	end

	if st.hasStowedShield then
		local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
		if torso ~= nil and torso:IsA("BasePart") then
			local shieldModel = WeaponModels.BuildWorldModel("aegis_shield", st.skinId, st.wrapId, "none")
			shieldModel.Name = `StowedShield_{userId}`
			local stowAttr = shieldModel:GetAttribute("BackStowOffset")
			local stowCf = if typeof(stowAttr) == "CFrame"
				then stowAttr
				else (CFrame.new(0, 0.1, 0.85) * CFrame.Angles(0, math.rad(180), math.rad(10)))
			attachModelToLimb(shieldModel, torso, stowCf, char)
			StowedShields[userId] = shieldModel
		end
	end
end

local function spawnNeonBeam(startPos: Vector3, endPos: Vector3, col: Color3, thickness: number, life: number)
	local diff = endPos - startPos
	local len = diff.Magnitude
	if len < 0.2 then
		return
	end
	local beam = Instance.new("Part")
	beam.Name = "ReplicatedTracer"
	beam.Size = Vector3.new(thickness, thickness, len)
	beam.CFrame = CFrame.lookAt(startPos + diff * 0.5, endPos)
	beam.Color = col
	beam.Material = Enum.Material.Neon
	beam.Transparency = 0.2
	beam.Anchored = true
	beam.CanCollide = false
	beam.CanQuery = false
	beam.CanTouch = false
	beam.Parent = Workspace
	Debris:AddItem(beam, life)
end

local function spawnImpactSparks(pos: Vector3, normal: Vector3, matName: string, accent: Color3)
	local sparkCol = if matName == "Metal" or matName == "DiamondPlate"
		then Color3.fromRGB(255, 224, 120)
		elseif matName == "Glass" or matName == "Ice" then Color3.fromRGB(165, 238, 255)
		else accent
	for _ = 1, 5 do
		local chip = Instance.new("Part")
		chip.Name = "SurfaceSpark"
		chip.Size = Vector3.new(0.16, 0.16, 0.16)
		chip.CFrame = CFrame.new(pos + normal * 0.15)
		chip.Color = sparkCol
		chip.Material = Enum.Material.Neon
		chip.Anchored = false
		chip.CanCollide = false
		chip.CanQuery = false
		chip.AssemblyLinearVelocity = (normal * 16) + Vector3.new(math.random(-12, 12), math.random(4, 16), math.random(-12, 12))
		chip.Parent = Workspace
		Debris:AddItem(chip, 0.32)
	end
end

local function spawnPaintSplatter(pos: Vector3, normal: Vector3, accent: Color3)
	local palette = {
		Color3.fromRGB(0, 229, 255),
		Color3.fromRGB(54, 242, 154),
		Color3.fromRGB(255, 196, 36),
		Color3.fromRGB(255, 102, 178),
		accent,
	}
	local splat = Instance.new("Part")
	splat.Name = "ChromaPaintSplat"
	splat.Shape = Enum.PartType.Cylinder
	local diam = math.random(22, 38) * 0.1
	splat.Size = Vector3.new(0.08, diam, diam)
	splat.CFrame = CFrame.lookAt(pos + normal * 0.06, pos + normal * 2) * CFrame.Angles(0, math.rad(90), 0)
	splat.Color = palette[math.random(1, #palette)]
	splat.Material = Enum.Material.Neon
	splat.Transparency = 0.18
	splat.Anchored = true
	splat.CanCollide = false
	splat.CanQuery = false
	splat.CanTouch = false
	splat.Parent = Workspace
	Debris:AddItem(splat, 6.0)
end

-- Procedural animated 3rd-person Victory Emote choreography for ALL 8 styles
local function playProceduralEmote(actor: Player, style: string, pos: Vector3, col: Color3)
	local aura = Instance.new("Part")
	aura.Name = "EmotePedestalRing"
	aura.Shape = Enum.PartType.Cylinder
	aura.Size = Vector3.new(0.28, 7.2, 7.2)
	aura.CFrame = CFrame.new(pos - Vector3.new(0, 2.7, 0)) * CFrame.Angles(0, 0, math.rad(90))
	aura.Color = if style == "Pedestal" or style == "Flip" then Color3.fromRGB(255, 196, 36) else col
	aura.Material = Enum.Material.Neon
	aura.Transparency = 0.25
	aura.Anchored = true
	aura.CanCollide = false
	aura.CanQuery = false
	aura.Parent = Workspace
	Debris:AddItem(aura, 1.85)
	AudioFX.PlayAtPosition("Emote", pos)

	local char = actor.Character
	local hrp = if char ~= nil then char:FindFirstChild("HumanoidRootPart") else nil
	local rightShoulder = if char ~= nil then char:FindFirstChild("RightShoulder", true) else nil
	if char == nil or hrp == nil or not hrp:IsA("BasePart") then
		return
	end
	local actorChar = char

	task.spawn(function()
		local steps = 24
		local origC0: CFrame? = if rightShoulder ~= nil and rightShoulder:IsA("Motor6D") then rightShoulder.C0 else nil
		for i = 1, steps do
			if actorChar.Parent == nil or hrp.Parent == nil then
				break
			end
			local t = i / steps
			if style == "Spin" or style == "Flourish" then
				hrp.CFrame = hrp.CFrame * CFrame.Angles(0, math.rad(360 / steps), 0)
			elseif style == "Levitate" or style == "Pedestal" then
				local lift = math.sin(t * math.pi) * 0.22
				hrp.CFrame = hrp.CFrame + Vector3.new(0, lift * (if i <= steps / 2 then 1 else -1), 0)
			elseif rightShoulder ~= nil and rightShoulder:IsA("Motor6D") and origC0 ~= nil then
				local waveAngle = if style == "Salute"
					then math.rad(135) * math.sin(t * math.pi)
					elseif style == "Brush" then math.rad(75 + math.sin(t * math.pi * 6) * 25)
					elseif style == "Flip" then math.rad(110) * math.sin(t * math.pi * 2)
					else math.rad(125 + math.sin(t * math.pi * 6) * 32)
				rightShoulder.C0 = origC0 * CFrame.Angles(waveAngle, 0, math.rad(15))
			end
			task.wait(0.06)
		end
		if rightShoulder ~= nil and rightShoulder:IsA("Motor6D") and origC0 ~= nil and rightShoulder.Parent ~= nil then
			rightShoulder.C0 = origC0
		end
	end)
end

local function watchRemotePlayer(player: Player)
	if player == LocalPlayer then
		return
	end
	local old = CharConns[player.UserId]
	if old ~= nil then
		old:Disconnect()
	end
	CharConns[player.UserId] = player.CharacterAdded:Connect(function()
		task.defer(function()
			rebuildRemoteCharacterModels(player)
			syncEnemyHighlightForPlayer(player)
		end)
	end)
	if player.Character ~= nil then
		rebuildRemoteCharacterModels(player)
		syncEnemyHighlightForPlayer(player)
	end
end

function ReplicationController.Init()
	-- Lifecycle hook for Controller Registry
end

function ReplicationController.Start()
	if Started then
		return
	end
	Started = true

	for _, p in Players:GetPlayers() do
		watchRemotePlayer(p)
	end
	Players.PlayerAdded:Connect(watchRemotePlayer)
	CollectionService:GetInstanceAddedSignal("PracticeBot"):Connect(function(inst: Instance)
		task.defer(syncEnemyHighlightForBot, inst)
	end)
	CollectionService:GetInstanceAddedSignal("TowerBot"):Connect(function(inst: Instance)
		task.defer(syncEnemyHighlightForBot, inst)
	end)
	Remotes.Get("ProfileSync").OnClientEvent:Connect(function(raw: unknown)
		if typeof(raw) ~= "table" then
			return
		end
		local prof = raw :: { [string]: unknown }
		local s = prof.settings
		if typeof(s) == "table" and typeof((s :: { [string]: unknown }).colorblindMode) == "string" then
			ReplicationController.SetColorblindMode((s :: { [string]: unknown }).colorblindMode :: string)
		end
	end)
	Remotes.Get("TowerUpdate").OnClientEvent:Connect(function()
		refreshAllEnemyHighlights()
	end)
	Remotes.Get("TournamentUpdate").OnClientEvent:Connect(function()
		refreshAllEnemyHighlights()
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		clearRemoteModels(player.UserId)
		VisualStates[player.UserId] = nil
		local conn = CharConns[player.UserId]
		if conn ~= nil then
			conn:Disconnect()
			CharConns[player.UserId] = nil
		end
	end)

	-- Red Enemy Combat Highlight synced strictly to Combat/Countdown matches (OFF for teammates & Lobby!)
	Remotes.Get("MatchStateUpdate").OnClientEvent:Connect(function(raw: unknown)
		if typeof(raw) ~= "table" then
			return
		end
		local st = raw :: { [string]: unknown }
		local phase = if typeof(st.phase) == "string" then st.phase else "Lobby"
		InActiveCombat = (phase == "Combat" or phase == "Countdown")
		table.clear(EnemyNames)
		if InActiveCombat and typeof(st.scoreboard) == "table" then
			local rows = st.scoreboard :: { { name: string?, team: string? } }
			local localTeam = ""
			for _, r in rows do
				if typeof(r.name) == "string" and stripClanPrefix(r.name) == LocalPlayer.Name then
					localTeam = if typeof(r.team) == "string" then r.team else ""
					break
				end
			end
			for _, r in rows do
				if typeof(r.name) == "string" then
					local cleanName = stripClanPrefix(r.name)
					if cleanName ~= LocalPlayer.Name then
						local t = if typeof(r.team) == "string" then r.team else ""
						if localTeam == "FFA" or t == "FFA" or (localTeam ~= "" and t ~= localTeam) then
							EnemyNames[cleanName] = true
						end
					end
				end
			end
		end
		refreshAllEnemyHighlights()
	end)

	Remotes.Get("WeaponStateSync").OnClientEvent:Connect(function(raw: unknown)
		if typeof(raw) ~= "table" then
			return
		end
		local ev = raw :: { [string]: unknown }
		if ev.mode == "Remove" and typeof(ev.userId) == "number" then
			clearRemoteModels(ev.userId)
			VisualStates[ev.userId] = nil
		elseif ev.mode == "Single" and typeof(ev.state) == "table" then
			local st = ev.state :: RemoteVisualState
			VisualStates[st.userId] = st
			local p = Players:GetPlayerByUserId(st.userId)
			if p ~= nil then
				rebuildRemoteCharacterModels(p)
			end
		elseif ev.mode == "Snapshot" and typeof(ev.states) == "table" then
			for _, st in ev.states :: { RemoteVisualState } do
				VisualStates[st.userId] = st
				local p = Players:GetPlayerByUserId(st.userId)
				if p ~= nil then
					rebuildRemoteCharacterModels(p)
				end
			end
		end
	end)

	Remotes.Get("ReplicateAction").OnClientEvent:Connect(function(raw: unknown)
		if typeof(raw) ~= "table" then
			return
		end
		local ev = raw :: { [string]: unknown }
		local kind = ev.kind
		local actorId = if typeof(ev.actorUserId) == "number" then ev.actorUserId else 0
		local col = toColor3(ev.color, Color3.fromRGB(0, 229, 255))

		if kind == "FireTracer" and actorId ~= LocalPlayer.UserId then
			if typeof(ev.startPos) == "Vector3" and typeof(ev.endPos) == "Vector3" then
				local startPos = ev.startPos :: Vector3
				local wm = WorldModels[actorId]
				if wm ~= nil then
					local mPos = WeaponModels.GetMuzzleWorldPosition(wm)
					if mPos ~= nil then
						startPos = mPos
					end
				end
				local endPos = ev.endPos :: Vector3
				local wid = if typeof(ev.weaponId) == "string" then ev.weaponId else ""
				local charge = if typeof(ev.chargeRatio) == "number" then ev.chargeRatio else 1.0
				local rgbList: { number } = if typeof(ev.color) == "table" then (ev.color :: { number }) else { 0, 229, 255 }
				local spawnedProj = if wid ~= "" and (endPos - startPos).Magnitude > 0.2
					then VFXController.SpawnBallisticProjectile(wid, startPos, (endPos - startPos).Unit, rgbList, charge)
					else false
				if not spawnedProj then
					spawnNeonBeam(startPos, endPos, col, 0.08, 0.075)
				end
				VFXController.CheckBulletWhiz(startPos, endPos)
			end
		elseif kind == "SurfaceImpact" and typeof(ev.pos) == "Vector3" and typeof(ev.normal) == "Vector3" then
			local mat = if typeof(ev.materialName) == "string" then ev.materialName else "SmoothPlastic"
			spawnImpactSparks(ev.pos, ev.normal, mat, col)
			VFXController.SpawnImpactDecal(ev.pos, ev.normal, false, nil)
		elseif kind == "PaintSplatter" and typeof(ev.pos) == "Vector3" and typeof(ev.normal) == "Vector3" then
			spawnPaintSplatter(ev.pos, ev.normal, col)
			VFXController.SpawnImpactDecal(ev.pos, ev.normal, true, nil)
		elseif kind == "SlideTrail" and typeof(ev.pos) == "Vector3" then
			local spark = Instance.new("Part")
			spark.Name = "SlideFloorSpark"
			spark.Size = Vector3.new(0.45, 0.12, 1.4)
			spark.CFrame = CFrame.new(ev.pos - Vector3.new(0, 2.5, 0))
			spark.Color = col
			spark.Material = Enum.Material.Neon
			spark.Transparency = 0.25
			spark.Anchored = true
			spark.CanCollide = false
			spark.CanQuery = false
			spark.Parent = Workspace
			Debris:AddItem(spark, 0.28)
		elseif kind == "ScytheDash" and typeof(ev.pos) == "Vector3" then
			local ring = Instance.new("Part")
			ring.Name = "ScytheDashRibbon"
			ring.Shape = Enum.PartType.Cylinder
			ring.Size = Vector3.new(0.5, 7.5, 7.5)
			ring.CFrame = CFrame.new(ev.pos) * CFrame.Angles(0, 0, math.rad(90))
			ring.Color = col
			ring.Material = Enum.Material.Neon
			ring.Transparency = 0.3
			ring.Anchored = true
			ring.CanCollide = false
			ring.CanQuery = false
			ring.Parent = Workspace
			Debris:AddItem(ring, 0.35)
		elseif kind == "DeflectArc" and typeof(ev.pos) == "Vector3" and typeof(ev.dir) == "Vector3" then
			local arc = Instance.new("Part")
			arc.Name = "KatanaDeflectArc"
			arc.Size = Vector3.new(5.5, 4.2, 0.35)
			arc.CFrame = CFrame.lookAt(ev.pos + (ev.dir :: Vector3) * 3.2, ev.pos + (ev.dir :: Vector3) * 8)
			arc.Color = col
			arc.Material = Enum.Material.ForceField
			arc.Transparency = 0.2
			arc.Anchored = true
			arc.CanCollide = false
			arc.CanQuery = false
			arc.Parent = Workspace
			Debris:AddItem(arc, 0.75)
		elseif kind == "GrappleBeam" and typeof(ev.startPos) == "Vector3" and typeof(ev.endPos) == "Vector3" then
			spawnNeonBeam(ev.startPos, ev.endPos, col, 0.16, 0.38)
		elseif (kind == "WarHorn" or kind == "ElixirSurge") and typeof(ev.pos) == "Vector3" then
			local wave = Instance.new("Part")
			wave.Name = "KineticAuraWave"
			wave.Shape = Enum.PartType.Ball
			wave.Size = Vector3.new(10, 10, 10)
			wave.CFrame = CFrame.new(ev.pos)
			wave.Color = col
			wave.Material = Enum.Material.ForceField
			wave.Transparency = 0.42
			wave.Anchored = true
			wave.CanCollide = false
			wave.CanQuery = false
			wave.Parent = Workspace
			Debris:AddItem(wave, 0.45)
		elseif kind == "Finisher3D" and typeof(ev.pos) == "Vector3" then
			local fid = if typeof(ev.finisherId) == "string" then ev.finisherId else "holo_shatter"
			local fDef = SkinsWrapsConfig.GetFinisher(fid)
			local fCol = Color3.fromRGB(fDef.accentRgb[1], fDef.accentRgb[2], fDef.accentRgb[3])
			local shock = Instance.new("Part")
			shock.Name = `FinisherRing_{fid}`
			shock.Shape = Enum.PartType.Cylinder
			shock.Size = Vector3.new(0.35, 11, 11)
			shock.CFrame = CFrame.new(ev.pos) * CFrame.Angles(0, 0, math.rad(90))
			shock.Color = fCol
			shock.Material = Enum.Material.Neon
			shock.Transparency = 0.25
			shock.Anchored = true
			shock.CanCollide = false
			shock.CanQuery = false
			shock.Parent = Workspace
			Debris:AddItem(shock, 0.45)
		elseif kind == "Emote3D" and typeof(ev.pos) == "Vector3" then
			local actor = Players:GetPlayerByUserId(actorId)
			if actor ~= nil then
				local style = if typeof(ev.style) == "string" then ev.style else "Wave"
				playProceduralEmote(actor, style, ev.pos, col)
			end
		end
	end)
end

return ReplicationController
