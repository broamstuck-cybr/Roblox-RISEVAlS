--!strict

export type CrosshairProfile = {
	style: string,
	color: string,
	size: number,
	gap: number,
	thickness: number,
	outline: boolean,
}

local VALID_STYLES: { [string]: boolean } = {
	Hybrid = true,
	Cross = true,
	Dot = true,
}

local VALID_COLORS: { [string]: boolean } = {
	Cyan = true,
	Green = true,
	Gold = true,
	White = true,
	Coral = true,
}

local CrosshairCode = {}

function CrosshairCode.Encode(cfg: CrosshairProfile): string
	local style = if VALID_STYLES[cfg.style] then cfg.style else "Hybrid"
	local color = if VALID_COLORS[cfg.color] then cfg.color else "Cyan"
	local size = math.clamp(math.floor(cfg.size), 4, 20)
	local gap = math.clamp(math.floor(cfg.gap), 1, 16)
	local thickness = math.clamp(math.floor(cfg.thickness), 1, 6)
	local outlineFlag = if cfg.outline then "1" else "0"
	return `RV1-{style}-{color}-{size}-{gap}-{thickness}-{outlineFlag}`
end

function CrosshairCode.Decode(raw: unknown): CrosshairProfile?
	if typeof(raw) ~= "string" or #raw < 10 or #raw > 64 then
		return nil
	end
	local parts = string.split(raw, "-")
	if #parts ~= 7 or parts[1] ~= "RV1" then
		return nil
	end
	local style = parts[2]
	local color = parts[3]
	if not VALID_STYLES[style] or not VALID_COLORS[color] then
		return nil
	end
	local sz = tonumber(parts[4])
	local gap = tonumber(parts[5])
	local thick = tonumber(parts[6])
	local outFlag = parts[7]
	if
		sz == nil
		or gap == nil
		or thick == nil
		or sz ~= sz
		or gap ~= gap
		or thick ~= thick
		or (outFlag ~= "0" and outFlag ~= "1")
	then
		return nil
	end
	return {
		style = style,
		color = color,
		size = math.clamp(math.floor(sz), 4, 20),
		gap = math.clamp(math.floor(gap), 1, 16),
		thickness = math.clamp(math.floor(thick), 1, 6),
		outline = outFlag == "1",
	}
end

return table.freeze(CrosshairCode)
