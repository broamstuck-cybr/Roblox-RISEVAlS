--!strict

-- Sub-stepped 8-iteration 3D damped spring for jitter-free FPS camera recoil, sway, bob & landing dip
local ITERATIONS = 8
local MAX_DT = 0.05

export type Spring = {
	Target: Vector3,
	Position: Vector3,
	Velocity: Vector3,
	Mass: number,
	Force: number,
	Damping: number,
	Speed: number,
	Shove: (self: Spring, impulse: Vector3) -> (),
	Update: (self: Spring, dt: number) -> Vector3,
	Reset: (self: Spring) -> (),
}

local SpringModule = {}

local function sanitize(v: number): number
	if v ~= v or math.abs(v) == math.huge then
		return 0
	end
	return v
end

function SpringModule.new(mass: number?, force: number?, damping: number?, speed: number?): Spring
	local self: Spring = {
		Target = Vector3.zero,
		Position = Vector3.zero,
		Velocity = Vector3.zero,
		Mass = math.max(0.01, sanitize(mass or 5)),
		Force = math.max(0, sanitize(force or 50)),
		Damping = math.max(0, sanitize(damping or 4)),
		Speed = math.max(0.01, sanitize(speed or 4)),
		Shove = function(s: Spring, impulse: Vector3)
			s.Velocity += Vector3.new(sanitize(impulse.X), sanitize(impulse.Y), sanitize(impulse.Z))
		end,
		Update = function(s: Spring, dt: number): Vector3
			local safeDt = math.clamp(sanitize(dt), 0, MAX_DT)
			if safeDt <= 0 then
				return s.Position
			end
			local scaledDt = (safeDt * s.Speed) / ITERATIONS
			for _ = 1, ITERATIONS do
				local disp = s.Target - s.Position
				local accel = (disp * s.Force) / s.Mass - s.Velocity * s.Damping
				s.Velocity += accel * scaledDt
				s.Position += s.Velocity * scaledDt
			end
			return s.Position
		end,
		Reset = function(s: Spring)
			s.Target = Vector3.zero
			s.Position = Vector3.zero
			s.Velocity = Vector3.zero
		end,
	}
	return self
end

return table.freeze(SpringModule)
