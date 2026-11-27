--!strict

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local MonetizationConfig = require(Shared:WaitForChild("MonetizationConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local WeaponConfig = require(Shared:WaitForChild("WeaponConfig"))

local DataService = require(script.Parent.DataService)

export type DrillSession = {
	player: Player,
	mode: MonetizationConfig.AimDrillMode,
	startedAt: number,
	endsAt: number,
	score: number,
	hits: number,
	shots: number,
	combo: number,
	reactionTotalMs: number,
	targets: { BasePart },
}

local TrainingService = {}
local TrainingZonePart: BasePart? = nil
local AimBoundsPart: BasePart? = nil
local AimScoreLabel: TextLabel? = nil
local InTrainingZone: { [Player]: boolean } = {}
local TrialLoadouts: { [Player]: WeaponConfig.Loadout? } = {}
local ActiveDrills: { [Player]: DrillSession? } = {}
local LastActionAt: { [Player]: number } = {}
local InMatchCheckCallback: ((player: Player) -> boolean)? = nil
local OnTrialLoadoutChangedCallback: ((player: Player, trialLoadout: WeaponConfig.Loadout?) -> ())? = nil
local Started = false

local function isInsidePartBounds(pos: Vector3, zone: BasePart): boolean
	local lp = zone.CFrame:PointToObjectSpace(pos)
	local half = zone.Size * 0.5
	return math.abs(lp.X) <= half.X and math.abs(lp.Z) <= half.Z and math.abs(lp.Y) <= (half.Y + 4)
end

local function clearDrillTargets(session: DrillSession)
	for _, t in session.targets do
		if t.Parent ~= nil then
			t:Destroy()
		end
	end
	table.clear(session.targets)
end

local function spawnAimTarget(session: DrillSession): BasePart?
	local bounds = AimBoundsPart
	if bounds == nil then
		return nil
	end
	local half = bounds.Size * 0.42
	local rx = (math.random() * 2 - 1) * half.X
	local ry = (math.random() * 2 - 1) * half.Y
	local rz = (math.random() * 2 - 1) * math.min(half.Z, 4)
	local worldCf = bounds.CFrame * CFrame.new(rx, ry, rz)

	local diam = if session.mode == "Headshot" then 1.45 elseif session.mode == "Tracking" then 2.35 else 2.65
	local target = Instance.new("Part")
	target.Name = `AimTarget_{session.player.UserId}`
	target.Shape = Enum.PartType.Ball
	target.Size = Vector3.new(diam, diam, diam)
	target.CFrame = worldCf
	target.Anchored = true
	target.CanCollide = false
	target.CanQuery = true
	target.Material = Enum.Material.Neon
	target.Color = if session.mode == "Headshot"
		then Color3.fromRGB(255, 196, 36)
		elseif session.mode == "Tracking" then Color3.fromRGB(54, 242, 154)
		else Color3.fromRGB(0, 229, 255)
	target:SetAttribute("OwnerUserId", session.player.UserId)
	target:SetAttribute("SpawnClock", os.clock())
	target:SetAttribute("StrafeDir", if math.random() < 0.5 then -1 else 1)
	CollectionService:AddTag(target, "AimTarget")
	target.Parent = Workspace
	table.insert(session.targets, target)
	return target
end

local function pushTrainingState(player: Player)
	local drill = ActiveDrills[player]
	local prof = DataService.Get(player)
	local pb = if prof ~= nil then prof.aimTrainerPB else { Gridshot = 0, Tracking = 0, Headshot = 0 }
	local now = os.clock()

	if drill ~= nil then
		local acc = MonetizationConfig.ComputeAimAccuracyPct(drill.hits, drill.shots)
		local avgMs = if drill.hits > 0 then math.floor(drill.reactionTotalMs / drill.hits + 0.5) else 0
		Remotes.Get("TrainingUpdate"):FireClient(player, {
			inZone = InTrainingZone[player] == true,
			trialLoadout = TrialLoadouts[player],
			drillActive = true,
			mode = drill.mode,
			timeLeft = math.max(0, math.ceil(drill.endsAt - now)),
			score = drill.score,
			hits = drill.hits,
			shots = drill.shots,
			accuracy = acc,
			combo = drill.combo,
			avgReactionMs = avgMs,
			pb = pb,
		})
	else
		Remotes.Get("TrainingUpdate"):FireClient(player, {
			inZone = InTrainingZone[player] == true,
			trialLoadout = TrialLoadouts[player],
			drillActive = false,
			pb = pb,
		})
	end
end

local function stopDrill(player: Player, savePb: boolean)
	local session = ActiveDrills[player]
	if session == nil then
		return
	end
	ActiveDrills[player] = nil
	clearDrillTargets(session)

	if savePb then
		local prof = DataService.Get(player)
		if prof ~= nil then
			local curPb = if session.mode == "Gridshot"
				then prof.aimTrainerPB.Gridshot
				elseif session.mode == "Tracking" then prof.aimTrainerPB.Tracking
				else prof.aimTrainerPB.Headshot
			if session.score > curPb then
				if session.mode == "Gridshot" then
					prof.aimTrainerPB.Gridshot = session.score
				elseif session.mode == "Tracking" then
					prof.aimTrainerPB.Tracking = session.score
				else
					prof.aimTrainerPB.Headshot = session.score
				end
				DataService.Sync(player)
			end
		end
		if AimScoreLabel ~= nil and AimScoreLabel.Parent ~= nil then
			local acc = MonetizationConfig.ComputeAimAccuracyPct(session.hits, session.shots)
			AimScoreLabel.Text = `LAST DRILL · {player.Name}\n{session.mode}: {session.score} pts ({acc}%)`
		end
	end
	pushTrainingState(player)
end

local function startDrill(player: Player, mode: MonetizationConfig.AimDrillMode)
	if InTrainingZone[player] ~= true then
		return
	end
	if InMatchCheckCallback ~= nil and InMatchCheckCallback(player) then
		return
	end
	stopDrill(player, false)

	local now = os.clock()
	local session: DrillSession = {
		player = player,
		mode = mode,
		startedAt = now,
		endsAt = now + GameConfig.aimTrainerDurationSec,
		score = 0,
		hits = 0,
		shots = 0,
		combo = 0,
		reactionTotalMs = 0,
		targets = {},
	}
	ActiveDrills[player] = session

	local count = if mode == "Tracking" then 1 else 3
	for _ = 1, count do
		spawnAimTarget(session)
	end
	pushTrainingState(player)
end

function TrainingService.SetCallbacks(
	inMatchCheck: (player: Player) -> boolean,
	onTrialChanged: (player: Player, trialLoadout: WeaponConfig.Loadout?) -> ()
)
	InMatchCheckCallback = inMatchCheck
	OnTrialLoadoutChangedCallback = onTrialChanged
end

function TrainingService.IsInTrainingZone(player: Player): boolean
	return InTrainingZone[player] == true
end

-- Strictly restores real unlocked loadout whenever leaving TrainingZone or joining any Match (0 exploit leak!)
function TrainingService.ForceExitTraining(player: Player)
	local wasIn = InTrainingZone[player] == true or TrialLoadouts[player] ~= nil or ActiveDrills[player] ~= nil
	InTrainingZone[player] = false
	TrialLoadouts[player] = nil
	stopDrill(player, false)
	if OnTrialLoadoutChangedCallback ~= nil then
		OnTrialLoadoutChangedCallback(player, nil)
	end
	if wasIn and player.Parent ~= nil then
		pushTrainingState(player)
	end
end

function TrainingService.OnShotFired(player: Player)
	local drill = ActiveDrills[player]
	if drill ~= nil then
		drill.shots += 1
	end
end

function TrainingService.OnTargetHit(player: Player, hitPart: BasePart): boolean
	if not CollectionService:HasTag(hitPart, "AimTarget") then
		return false
	end
	local ownerId = hitPart:GetAttribute("OwnerUserId")
	if ownerId ~= player.UserId then
		return true
	end
	local drill = ActiveDrills[player]
	if drill == nil then
		hitPart:Destroy()
		return true
	end

	local spawnClock = hitPart:GetAttribute("SpawnClock")
	local reactMs = if typeof(spawnClock) == "number" then math.clamp((os.clock() - spawnClock) * 1000, 40, 3000) else 350
	drill.hits += 1
	drill.combo += 1
	drill.reactionTotalMs += reactMs
	local pts = if drill.mode == "Headshot" then 150 elseif drill.mode == "Tracking" then 120 else 100
	drill.score += pts + math.min(50, drill.combo * 5)

	for i = #drill.targets, 1, -1 do
		if drill.targets[i] == hitPart then
			table.remove(drill.targets, i)
		end
	end
	hitPart:Destroy()
	spawnAimTarget(drill)

	if AimScoreLabel ~= nil and AimScoreLabel.Parent ~= nil then
		local acc = MonetizationConfig.ComputeAimAccuracyPct(drill.hits, drill.shots)
		AimScoreLabel.Text = `{drill.mode} · {player.Name}\nScore: {drill.score} · Acc: {acc}%`
	end
	pushTrainingState(player)
	return true
end

function TrainingService.Init()
	-- Lifecycle hook for Service Registry
end

function TrainingService.Start(trainingZone: BasePart?, aimBounds: BasePart?, scoreLabel: TextLabel?)
	if Started then
		return
	end
	Started = true
	TrainingZonePart = trainingZone
	AimBoundsPart = aimBounds
	AimScoreLabel = scoreLabel

	Remotes.Get("TrainingAction").OnServerEvent:Connect(function(player: Player, rawPayload: unknown)
		local now = os.clock()
		if (now - (LastActionAt[player] or 0)) < 0.15 then
			return
		end
		LastActionAt[player] = now
		if typeof(rawPayload) ~= "table" then
			return
		end
		local payload = rawPayload :: { [string]: unknown }
		local action = payload.action
		if action == "StartDrill" then
			local mode = payload.mode
			if mode == "Gridshot" or mode == "Tracking" or mode == "Headshot" then
				startDrill(player, mode)
			end
		elseif action == "StopDrill" then
			stopDrill(player, false)
		elseif action == "TrialEquip" then
			-- Strictly allowed ONLY while physically inside TrainingZone and NOT in a match
			if InTrainingZone[player] ~= true then
				return
			end
			if InMatchCheckCallback ~= nil and InMatchCheckCallback(player) then
				TrainingService.ForceExitTraining(player)
				return
			end
			local wid = payload.weaponId
			if typeof(wid) ~= "string" then
				return
			end
			local wdef = WeaponConfig.Get(wid)
			if wdef == nil then
				return
			end
			local prof = DataService.Get(player)
			if prof == nil then
				return
			end
			local curTrial = TrialLoadouts[player]
			if curTrial == nil then
				curTrial = table.clone(prof.loadout)
				TrialLoadouts[player] = curTrial
			end
			local trial = curTrial :: WeaponConfig.Loadout
			if wdef.slot == "Primary" then
				trial.Primary = wid
			elseif wdef.slot == "Secondary" then
				trial.Secondary = wid
			elseif wdef.slot == "Melee" then
				trial.Melee = wid
			else
				trial.Utility = wid
			end
			if OnTrialLoadoutChangedCallback ~= nil then
				OnTrialLoadoutChangedCallback(player, trial)
			end
			pushTrainingState(player)
		end
	end)

	-- Monitor TrainingZone entry/exit, AimTrainerPad triggers, and Tracking target motion
	task.spawn(function()
		while true do
			local now = os.clock()
			local zone = TrainingZonePart
			if zone ~= nil then
				for _, p in Players:GetPlayers() do
					local inMatch = InMatchCheckCallback ~= nil and InMatchCheckCallback(p)
					local char = p.Character
					local hrp = if char ~= nil then char:FindFirstChild("HumanoidRootPart") else nil
					local inside = (not inMatch) and hrp ~= nil and hrp:IsA("BasePart") and isInsidePartBounds(hrp.Position, zone)
					local prev = InTrainingZone[p] == true

					if inside and not prev then
						InTrainingZone[p] = true
						DataService.AddTaskProgress(p, "RangeVisit", 1)
						pushTrainingState(p)
					elseif not inside and prev then
						TrainingService.ForceExitTraining(p)
					end

					-- Check physical AimTrainerPad triggers
					if inside and hrp ~= nil and hrp:IsA("BasePart") and ActiveDrills[p] == nil then
						for _, pad in CollectionService:GetTagged("AimTrainerPad") do
							if pad:IsA("BasePart") and (hrp.Position - pad.Position).Magnitude <= 5.5 then
								local mAttr = pad:GetAttribute("DrillMode")
								if mAttr == "Gridshot" or mAttr == "Tracking" or mAttr == "Headshot" then
									startDrill(p, mAttr)
									break
								end
							end
						end
					end
				end
			end

			-- Update active drills (countdown + Tracking target strafing)
			for p, drill in ActiveDrills do
				if drill ~= nil then
					if p.Parent == nil or InTrainingZone[p] ~= true then
						stopDrill(p, false)
					elseif now >= drill.endsAt then
						stopDrill(p, true)
					else
						if drill.mode == "Tracking" and AimBoundsPart ~= nil then
							local halfX = AimBoundsPart.Size.X * 0.42
							for _, tgt in drill.targets do
								if tgt.Parent ~= nil then
									local dirAttr = tgt:GetAttribute("StrafeDir")
									local dir = if typeof(dirAttr) == "number" then dirAttr else 1
									local localPos = AimBoundsPart.CFrame:PointToObjectSpace(tgt.Position)
									local nextX = localPos.X + dir * 2.2
									if math.abs(nextX) >= halfX then
										dir = -dir
										tgt:SetAttribute("StrafeDir", dir)
										nextX = math.clamp(nextX, -halfX, halfX)
									end
									tgt.CFrame = AimBoundsPart.CFrame * CFrame.new(nextX, localPos.Y, localPos.Z)
								end
							end
						end
						pushTrainingState(p)
					end
				end
			end

			task.wait(0.2)
		end
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		TrainingService.ForceExitTraining(player)
		InTrainingZone[player] = nil
		LastActionAt[player] = nil
	end)
end

return TrainingService
