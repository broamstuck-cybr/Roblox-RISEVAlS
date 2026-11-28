--!strict

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CompetitiveConfig = require(Shared:WaitForChild("CompetitiveConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local WorldBuilder = require(script.Parent.WorldBuilder)

local BotAIService = {}

local PlayerDifficulty: { [Player]: string } = {}
local LastDifficultyAt: { [Player]: number } = {}
local Started = false

local function spawnBotTracer(fromPos: Vector3, toPos: Vector3, slot: string)
	local diff = toPos - fromPos
	local len = diff.Magnitude
	if len < 0.2 then
		return
	end
	local col = if slot == "Melee"
		then Color3.fromRGB(255, 196, 36)
		elseif slot == "Secondary" then Color3.fromRGB(54, 242, 154)
		else Color3.fromRGB(255, 84, 68)
	local beam = Instance.new("Part")
	beam.Name = "SmartBotTracer"
	beam.Size = Vector3.new(0.14, 0.14, len)
	beam.CFrame = CFrame.lookAt(fromPos + diff * 0.5, toPos)
	beam.Color = col
	beam.Material = Enum.Material.Neon
	beam.Transparency = 0.2
	beam.Anchored = true
	beam.CanCollide = false
	beam.CanQuery = false
	beam.CanTouch = false
	beam.Parent = Workspace
	Debris:AddItem(beam, 0.11)
end

function BotAIService.GetPlayerDifficulty(player: Player): string
	return PlayerDifficulty[player] or "Contender"
end

function BotAIService.SpawnDuelBot(
	parent: Instance,
	spawnCf: CFrame,
	difficulty: string,
	archetype: string?,
	customName: string?
): Model
	local diffDef = CompetitiveConfig.GetDifficulty(difficulty)
	local arch = if archetype == "Rusher" or archetype == "Marksman" or archetype == "Tank"
		then archetype
		else CompetitiveConfig.PickArchetypeForDifficulty(diffDef.id, math.random(1, 3))
	local botName = customName or `RISEVALS_{arch}_{diffDef.id}`
	local bot = WorldBuilder.BuildBotArchetype(parent, spawnCf, botName, arch)
	bot:SetAttribute("IsDuelBot", true)
	bot:SetAttribute("BotDifficulty", diffDef.id)
	bot:SetAttribute("BotArchetype", arch)
	return bot
end

function BotAIService.RunSmartBotAI(
	bot: Model,
	difficulty: string,
	archetype: string,
	getTargets: () -> { Player },
	isActive: () -> boolean,
	arenaBoundsCenter: Vector3?,
	arenaHalfSpan: number?,
	jumpPads: { BasePart }?
)
	local diff = CompetitiveConfig.GetDifficulty(difficulty)
	task.spawn(function()
		local stepDt = 0.10
		local strafeDir = if math.random() < 0.5 then 1 else -1
		local nextStrafeSwitch = os.clock() + 1.4
		local nextBurstAt = os.clock() + diff.reactionDelaySec
		local nextSlideAt = os.clock() + 2.2
		local nextJumpPadAt = os.clock() + 3.5
		local magLeft = 18
		local reloadUntil = 0
		local vertVel = 0
		local baseY = if bot.PrimaryPart ~= nil then bot.PrimaryPart.Position.Y else 5
		local curY = baseY
		local span = arenaHalfSpan or 92

		while isActive() and bot.Parent ~= nil do
			local hum = bot:FindFirstChildOfClass("Humanoid")
			local root = bot.PrimaryPart
			if hum == nil or hum.Health <= 0 or root == nil then
				break
			end

			local now = os.clock()
			if now >= nextStrafeSwitch then
				strafeDir = -strafeDir
				nextStrafeSwitch = now + (1.1 + math.random() * 1.1)
			end

			-- Pick nearest living target
			local nearest: Player? = nil
			local nearestPos = Vector3.zero
			local nearestDist = math.huge
			for _, tp in getTargets() do
				local tc = tp.Character
				local tHum = if tc ~= nil then tc:FindFirstChildOfClass("Humanoid") else nil
				local tRoot = if tc ~= nil then tc:FindFirstChild("HumanoidRootPart") else nil
				if tc ~= nil and tHum ~= nil and tHum.Health > 0 and tRoot ~= nil and tRoot:IsA("BasePart") then
					local d = (tRoot.Position - root.Position).Magnitude
					if d < nearestDist then
						nearestDist = d
						nearest = tp
						nearestPos = tRoot.Position
					end
				end
			end

			if nearest ~= nil then
				local curPos = root.Position
				local flatTarget = Vector3.new(nearestPos.X, curPos.Y, nearestPos.Z)
				local lookCf = if (flatTarget - curPos).Magnitude > 0.25
					then CFrame.lookAt(curPos, flatTarget)
					else root.CFrame

				-- Distance-based weapon selection (Primary / Secondary / Melee <= 7 studs)
				local activeSlot = CompetitiveConfig.SelectBotWeaponSlot(nearestDist, magLeft, archetype)
				bot:SetAttribute("ActiveBotSlot", activeSlot)

				local desiredDist = if activeSlot == "Melee"
					then 4.5
					elseif archetype == "Marksman" then 52.0
					elseif archetype == "Rusher" then 16.0
					else 28.0

				local moveVec = Vector3.zero
				-- Jump-Pad routing: steer briefly toward nearby arena JumpPad when chance triggers
				local soughtPad = false
				if jumpPads ~= nil and #jumpPads > 0 and now >= nextJumpPadAt and curY <= (baseY + 0.5) then
					if math.random() < diff.jumpPadChance then
						local bestPad: BasePart? = nil
						local bestPadDist = 36
						for _, jp in jumpPads do
							if jp.Parent ~= nil then
								local d = (jp.Position - curPos).Magnitude
								if d < bestPadDist then
									bestPadDist = d
									bestPad = jp
								end
							end
						end
						if bestPad ~= nil then
							if bestPadDist <= 5.5 then
								vertVel = 46
								nextJumpPadAt = now + 5.5
							else
								local toPad = Vector3.new(bestPad.Position.X - curPos.X, 0, bestPad.Position.Z - curPos.Z)
								if toPad.Magnitude > 0.2 then
									moveVec += toPad.Unit * (diff.strafeSpeed * stepDt)
									soughtPad = true
								end
							end
						end
					else
						nextJumpPadAt = now + 2.5
					end
				end

				if not soughtPad then
					-- Tactical Slide-Jump Burst scaled by difficulty
					local speedMult = 1.0
					if now >= nextSlideAt and curY <= (baseY + 0.5) then
						nextSlideAt = now + (2.0 + math.random() * 1.6)
						if math.random() < diff.slideJumpChance then
							speedMult = 1.85
							vertVel = 24
						end
					end

					if nearestDist > desiredDist + 4 then
						moveVec += lookCf.LookVector * (diff.strafeSpeed * speedMult * stepDt)
					elseif nearestDist < desiredDist - 5 and activeSlot ~= "Melee" then
						moveVec -= lookCf.LookVector * (diff.strafeSpeed * 0.7 * stepDt)
					end
					moveVec += lookCf.RightVector * (strafeDir * diff.strafeSpeed * 0.8 * speedMult * stepDt)
				end

				-- Simple vertical jump arc physics
				if curY > baseY or vertVel > 0 then
					vertVel -= 76 * stepDt
					curY = math.max(baseY, curY + vertVel * stepDt)
					if curY <= baseY then
						curY = baseY
						vertVel = 0
					end
				end

				local nextPos = Vector3.new(curPos.X + moveVec.X, curY, curPos.Z + moveVec.Z)
				if arenaBoundsCenter ~= nil then
					nextPos = Vector3.new(
						math.clamp(nextPos.X, arenaBoundsCenter.X - span, arenaBoundsCenter.X + span),
						curY,
						math.clamp(nextPos.Z, arenaBoundsCenter.Z - span, arenaBoundsCenter.Z + span)
					)
				end
				local flatAim = Vector3.new(nearestPos.X, nextPos.Y, nearestPos.Z)
				if (flatAim - nextPos).Magnitude > 0.1 then
					bot:PivotTo(CFrame.lookAt(nextPos, flatAim))
				else
					bot:PivotTo(CFrame.new(nextPos) * root.CFrame.Rotation)
				end

				-- Reload cycle when Primary magazine empty
				if now >= reloadUntil and reloadUntil > 0 then
					magLeft = 18
					reloadUntil = 0
				end

				-- Burst Fire / Close-Range Melee Slash with Accuracy Cone
				if now >= nextBurstAt then
					local tChar = nearest.Character
					local tHum = if tChar ~= nil then tChar:FindFirstChildOfClass("Humanoid") else nil
					if tChar ~= nil and tHum ~= nil and tHum.Health > 0 then
						if activeSlot == "Melee" and nearestDist <= 9.5 then
							local meleeDmg = diff.damagePerHit * 2.2
							spawnBotTracer(nextPos + Vector3.new(0, 1.5, 0), nearestPos, "Melee")
							tHum:TakeDamage(meleeDmg)
							Remotes.Get("DamageTaken"):FireClient(nearest, {
								attackerPos = nextPos,
								damage = math.max(1, math.floor(meleeDmg + 0.5)),
								weaponId = "aero_katana",
							})
							nextBurstAt = now + 0.65
						else
							local muzzle = nextPos + Vector3.new(0, 1.6, 0)
							local rawDelta = nearestPos - muzzle
							if rawDelta.Magnitude > 0.05 then
								local baseDir = rawDelta.Unit
								local upAxis = if math.abs(baseDir.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis
								local coneRad = math.rad(diff.accuracyConeDeg)
								local rx = (math.random() * 2 - 1) * coneRad
								local ry = (math.random() * 2 - 1) * coneRad
								local shotDir = (CFrame.lookAt(Vector3.zero, baseDir, upAxis) * CFrame.Angles(rx, ry, 0)).LookVector

								local rp = RaycastParams.new()
								rp.FilterType = Enum.RaycastFilterType.Exclude
								rp.FilterDescendantsInstances = { bot }
								local hit = Workspace:Raycast(muzzle, shotDir * 175, rp)
								local endPos = if hit ~= nil then hit.Position else (muzzle + shotDir * 140)
								spawnBotTracer(muzzle, endPos, activeSlot)
								if hit ~= nil and hit.Instance:IsDescendantOf(tChar) then
									tHum:TakeDamage(diff.damagePerHit)
									Remotes.Get("DamageTaken"):FireClient(nearest, {
										attackerPos = muzzle,
										damage = math.max(1, math.floor(diff.damagePerHit + 0.5)),
										weaponId = if activeSlot == "Secondary" then "volt_19" else "akv_pulse",
									})
								end

								if activeSlot == "Primary" then
									magLeft -= 1
									if magLeft <= 0 then
										reloadUntil = now + 1.5
									end
								end
								nextBurstAt = now + diff.burstIntervalSec + (if math.random() < 0.35 then diff.reactionDelaySec else 0)
							end
						end
					end
				end
			end
			task.wait(stepDt)
		end
	end)
end

function BotAIService.Init()
	-- Lifecycle hook for Service Registry
end

function BotAIService.Start()
	if Started then
		return
	end
	Started = true

	Remotes.Get("BotDifficultySet").OnServerEvent:Connect(function(player: Player, diffRaw: unknown)
		local now = os.clock()
		if (now - (LastDifficultyAt[player] or 0)) < 0.25 then
			return
		end
		LastDifficultyAt[player] = now
		if CompetitiveConfig.IsValidDifficulty(diffRaw) then
			PlayerDifficulty[player] = diffRaw :: CompetitiveConfig.BotDifficultyId
		end
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		PlayerDifficulty[player] = nil
		LastDifficultyAt[player] = nil
	end)
end

return BotAIService
