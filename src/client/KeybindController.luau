--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BallisticsConfig = require(Shared:WaitForChild("BallisticsConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local KEY_NAME_TO_ENUM: { [string]: Enum.KeyCode } = {
	A = Enum.KeyCode.A,
	B = Enum.KeyCode.B,
	C = Enum.KeyCode.C,
	D = Enum.KeyCode.D,
	E = Enum.KeyCode.E,
	F = Enum.KeyCode.F,
	G = Enum.KeyCode.G,
	H = Enum.KeyCode.H,
	I = Enum.KeyCode.I,
	J = Enum.KeyCode.J,
	K = Enum.KeyCode.K,
	L = Enum.KeyCode.L,
	M = Enum.KeyCode.M,
	N = Enum.KeyCode.N,
	O = Enum.KeyCode.O,
	P = Enum.KeyCode.P,
	Q = Enum.KeyCode.Q,
	R = Enum.KeyCode.R,
	S = Enum.KeyCode.S,
	T = Enum.KeyCode.T,
	U = Enum.KeyCode.U,
	V = Enum.KeyCode.V,
	W = Enum.KeyCode.W,
	X = Enum.KeyCode.X,
	Y = Enum.KeyCode.Y,
	Z = Enum.KeyCode.Z,
	One = Enum.KeyCode.One,
	Two = Enum.KeyCode.Two,
	Three = Enum.KeyCode.Three,
	Four = Enum.KeyCode.Four,
	Five = Enum.KeyCode.Five,
	Six = Enum.KeyCode.Six,
	Seven = Enum.KeyCode.Seven,
	Eight = Enum.KeyCode.Eight,
	Nine = Enum.KeyCode.Nine,
	Zero = Enum.KeyCode.Zero,
	Tab = Enum.KeyCode.Tab,
	LeftShift = Enum.KeyCode.LeftShift,
	LeftControl = Enum.KeyCode.LeftControl,
	LeftAlt = Enum.KeyCode.LeftAlt,
	Space = Enum.KeyCode.Space,
	Backquote = Enum.KeyCode.Backquote,
}

local ENUM_TO_KEY_NAME: { [Enum.KeyCode]: string } = {}
for name, code in KEY_NAME_TO_ENUM do
	ENUM_TO_KEY_NAME[code] = name
end

local KeybindController = {}

local CurrentBindings: { [string]: string } = BallisticsConfig.CloneDefaultKeybinds()
local Capturing = false
local Listeners: { () -> () } = {}
local Started = false

local function notifyListeners()
	for _, fn in Listeners do
		fn()
	end
end

function KeybindController.OnChanged(fn: () -> ())
	table.insert(Listeners, fn)
end

function KeybindController.SetCapturing(active: boolean)
	Capturing = active
end

function KeybindController.IsCapturing(): boolean
	return Capturing
end

function KeybindController.SyncFromSettings(raw: unknown)
	if raw == nil then
		return
	end
	CurrentBindings = BallisticsConfig.SanitizeKeybinds(raw)
	notifyListeners()
end

function KeybindController.GetKeyName(action: string): string
	return CurrentBindings[action] or BallisticsConfig.DefaultKeybinds[action] or ""
end

function KeybindController.GetKeyCode(action: string): Enum.KeyCode?
	local name = KeybindController.GetKeyName(action)
	return KEY_NAME_TO_ENUM[name]
end

function KeybindController.GetKeyNameFromEnum(kc: Enum.KeyCode): string?
	return ENUM_TO_KEY_NAME[kc]
end

function KeybindController.Matches(action: string, kc: Enum.KeyCode): boolean
	if Capturing then
		return false
	end
	local bound = KeybindController.GetKeyCode(action)
	return bound ~= nil and kc == bound
end

function KeybindController.RequestRebind(action: string, newKeyName: string): boolean
	local nextMap, ok = BallisticsConfig.ApplyKeybindRemap(CurrentBindings, action, newKeyName)
	if not ok then
		return false
	end
	CurrentBindings = nextMap
	notifyListeners()
	Remotes.Get("SettingsUpdate"):FireServer("keybind", {
		action = action,
		key = newKeyName,
	})
	return true
end

function KeybindController.RequestResetDefaults()
	CurrentBindings = BallisticsConfig.CloneDefaultKeybinds()
	notifyListeners()
	Remotes.Get("SettingsUpdate"):FireServer("resetKeybinds", true)
end

function KeybindController.Init()
	-- Lifecycle hook for Controller Registry
end

function KeybindController.Start()
	if Started then
		return
	end
	Started = true

	Remotes.Get("ProfileSync").OnClientEvent:Connect(function(raw: unknown)
		if typeof(raw) ~= "table" then
			return
		end
		local prof = raw :: { [string]: unknown }
		local settingsTbl = prof.settings
		if typeof(settingsTbl) == "table" then
			local kb = (settingsTbl :: { [string]: unknown }).keybinds
			if typeof(kb) == "table" then
				KeybindController.SyncFromSettings(kb)
			end
		end
	end)
end

return KeybindController
