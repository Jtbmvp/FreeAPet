--!strict
-- Number formatting shared by server labels and client UI.

local Format = {}

local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi" }

-- 950 -> "950", 1234 -> "1.23K", 0.25 -> "0.25"
function Format.Short(value: number): string
	if value < 10 then
		return (string.format("%.2f", value):gsub("%.?0+$", ""))
	end
	local index = 1
	while value >= 1000 and index < #SUFFIXES do
		value /= 1000
		index += 1
	end
	local text = if value >= 100 then string.format("%d", value) else string.format("%.3g", value)
	return text .. SUFFIXES[index]
end

-- 75450 -> "75,450", 1234567 -> "1,234,567"; with 2 decimals 7085.1 -> "7,085.10"
function Format.Commas(value: number, decimals: number?): string
	local text = string.format(`%.{decimals or 0}f`, if decimals then value else math.floor(value))
	local sign, whole, rest = text:match("^(%-?)(%d+)(.*)$")
	if not whole then
		return text -- inf or nan
	end
	return sign .. (whole:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")) .. rest
end

-- 45 -> "45s", 90 -> "1m 30s", 300 -> "5m", 4500 -> "1h 15m"
function Format.Duration(seconds: number): string
	local total = math.max(0, math.ceil(seconds))
	local hours, minutes, secs = total // 3600, (total % 3600) // 60, total % 60
	if hours > 0 then
		return if minutes > 0 then `{hours}h {minutes}m` else `{hours}h`
	elseif minutes > 0 then
		return if secs > 0 then `{minutes}m {secs}s` else `{minutes}m`
	end
	return `{secs}s`
end

return Format
