--!strict

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CompetitiveConfig = require(Shared:WaitForChild("CompetitiveConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SeasonalThemesConfig = require(Shared:WaitForChild("SeasonalThemesConfig"))

local EventDirectorService = {}
local ActiveThemeId: string = SeasonalThemesConfig.GetActiveTheme(os.time()).id
local HostOverrideThemeId: string? = nil
local SeasonalPropsFolder: Folder? = nil
local Started = false

local function applySeasonalPropVisibility(themeId: string)
	local root = SeasonalPropsFolder
	if root == nil or root.Parent == nil then
		return
	end
	local targetGroup = CompetitiveConfig.GetSeasonalPropGroup(themeId)
	for _, groupName in CompetitiveConfig.SeasonalPropGroups do
		local sub = root:FindFirstChild(groupName)
		if sub ~= nil then
			local isActive = (groupName == targetGroup)
			for _, desc in sub:GetDescendants() do
				if desc:IsA("BasePart") then
					local baseT = desc:GetAttribute("BaseTransparency")
					if typeof(baseT) ~= "number" then
						baseT = desc.Transparency
						desc:SetAttribute("BaseTransparency", baseT)
					end
					local baseC = desc:GetAttribute("BaseCanCollide")
					if typeof(baseC) ~= "boolean" then
						baseC = desc.CanCollide
						desc:SetAttribute("BaseCanCollide", baseC)
					end
					desc.Transparency = if isActive then (baseT :: number) else 1
					desc.CanCollide = if isActive then (baseC :: boolean) else false
				elseif desc:IsA("Light") then
					local lightInst = desc :: Light
					lightInst.Enabled = isActive
				elseif desc:IsA("ParticleEmitter") then
					local emitterInst = desc :: ParticleEmitter
					emitterInst.Enabled = isActive
				end
			end
		end
	end
end

function EventDirectorService.BindSeasonalProps(folder: Folder?)
	SeasonalPropsFolder = folder
	applySeasonalPropVisibility(ActiveThemeId)
end

local function toColor3(rgb: { number }): Color3
	return Color3.fromRGB(rgb[1] or 255, rgb[2] or 255, rgb[3] or 255)
end

local function applyThemeToLighting(theme: SeasonalThemesConfig.SeasonalThemeDef)
	Lighting.ClockTime = theme.clockTime
	Lighting.Brightness = theme.brightness
	Lighting.Ambient = toColor3(theme.ambientRgb)
	Lighting.OutdoorAmbient = toColor3(theme.outdoorAmbientRgb)
	Lighting.ColorShift_Top = toColor3(theme.colorShiftTopRgb)

	local atm = Lighting:FindFirstChildOfClass("Atmosphere")
	if atm == nil then
		atm = Instance.new("Atmosphere")
		atm.Name = "RisevalsAtmosphere"
		atm.Parent = Lighting
	end
	if atm ~= nil then
		atm.Density = theme.atmosphereDensity
		atm.Color = toColor3(theme.atmosphereColorRgb)
		atm.Decay = toColor3(theme.atmosphereDecayRgb)
		atm.Glare = theme.atmosphereGlare
		atm.Haze = theme.atmosphereHaze
	end

	local cc = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
	if cc == nil then
		cc = Instance.new("ColorCorrectionEffect")
		cc.Name = "RisevalsColorCorrection"
		cc.Parent = Lighting
	end
	if cc ~= nil then
		cc.TintColor = toColor3(theme.tintColorRgb)
		cc.Saturation = theme.saturation
		cc.Contrast = theme.contrast
		cc.Brightness = theme.ccBrightness
	end

	local bloom = Lighting:FindFirstChildOfClass("BloomEffect")
	if bloom == nil then
		bloom = Instance.new("BloomEffect")
		bloom.Name = "RisevalsBloom"
		bloom.Parent = Lighting
	end
	if bloom ~= nil then
		bloom.Intensity = theme.bloomIntensity
		bloom.Threshold = theme.bloomThreshold
	end
end

function EventDirectorService.GetActiveThemeId(): string
	return ActiveThemeId
end

function EventDirectorService.SetTheme(themeId: string?)
	if themeId == nil or themeId == "" then
		HostOverrideThemeId = nil
		ActiveThemeId = SeasonalThemesConfig.GetActiveTheme(os.time()).id
	elseif SeasonalThemesConfig.ById[themeId] ~= nil then
		HostOverrideThemeId = themeId
		ActiveThemeId = themeId
	else
		return
	end
	local theme = SeasonalThemesConfig.Get(ActiveThemeId)
	applyThemeToLighting(theme)
	applySeasonalPropVisibility(theme.id)
	Remotes.Get("SeasonalThemeUpdate"):FireAllClients({
		themeId = theme.id,
		particleMood = theme.particleMood,
		particleColor = theme.particleColorRgb,
	})
end

function EventDirectorService.SyncToPlayer(player: Player)
	local theme = SeasonalThemesConfig.Get(ActiveThemeId)
	Remotes.Get("SeasonalThemeUpdate"):FireClient(player, {
		themeId = theme.id,
		particleMood = theme.particleMood,
		particleColor = theme.particleColorRgb,
	})
end

function EventDirectorService.Init()
	-- Lifecycle hook for Service Registry
end

function EventDirectorService.Start()
	if Started then
		return
	end
	Started = true

	local initial = SeasonalThemesConfig.Get(ActiveThemeId)
	applyThemeToLighting(initial)
	applySeasonalPropVisibility(initial.id)

	-- Keep live schedule theme synced unless a Private Server Pro Host sets an explicit override
	task.spawn(function()
		while true do
			task.wait(300)
			if HostOverrideThemeId == nil then
				local scheduled = SeasonalThemesConfig.GetActiveTheme(os.time())
				if scheduled.id ~= ActiveThemeId then
					ActiveThemeId = scheduled.id
					applyThemeToLighting(scheduled)
					applySeasonalPropVisibility(scheduled.id)
					Remotes.Get("SeasonalThemeUpdate"):FireAllClients({
						themeId = scheduled.id,
						particleMood = scheduled.particleMood,
						particleColor = scheduled.particleColorRgb,
					})
				end
			end
		end
	end)
end

return EventDirectorService
