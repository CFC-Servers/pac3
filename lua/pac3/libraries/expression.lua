
local lib = {
	PI = math.pi,
	rand = math.random,
	randx = function(a, b)
		a = a or -1
		b = b or 1
		return math.Rand(a, b)
	end,

	abs = math.abs,
	acos = math.acos,
	asin = math.asin,
	atan = math.atan,
	atan2 = math.atan2,
	ceil = math.ceil,
	cos = math.cos,
	cosh = math.cosh,
	deg = math.deg,
	exp = math.exp,
	floor = math.floor,
	frexp = math.frexp,
	ldexp = math.ldexp,
	log = math.log,
	log10 = math.log10,
	max = math.max,
	min = math.min,
	rad = math.rad,
	sin = math.sin,
	sinh = math.sinh,
	sqrt = math.sqrt,
	tanh = math.tanh,
	tan = math.tan,
	sgn = function(n) return n>0 and 1 or n<0 and -1 or 0 end,

	clamp = math.Clamp,
	round = math.Round,
}

local blacklist = {"repeat", "until", "function", "end"}

local MAX_EXPRESSION_LENGTH = 1024

-- All strings share one metatable, so expressions could otherwise call any string
-- library function on a literal, e.g. ("x"):rep(1e9) or a backtracking :find().
-- While an expression runs, string methods are limited to this whitelist.
local string_meta = getmetatable("")
local string_sub = string.sub
local safe_string = {
	len = string.len,
	lower = string.lower,
	upper = string.upper,
	sub = string.sub,
	byte = string.byte,
	reverse = string.reverse,
}

local function safe_string_index(self, key)
	local val = safe_string[key]
	if val ~= nil then return val end

	local n = tonumber(key)
	if n then return string_sub(self, n, n) end
end

local function restore_string_index(old_index, ok, ...)
	string_meta.__index = old_index
	if not ok then error(..., 0) end
	return ...
end

local function with_safe_strings(func)
	return function(...)
		local old_index = string_meta.__index
		string_meta.__index = safe_string_index
		return restore_string_index(old_index, pcall(func, ...))
	end
end

local function compile_expression(str, extra_lib)
	if #str > MAX_EXPRESSION_LENGTH then
		return false, string.format("expression is too long (max %d characters)", MAX_EXPRESSION_LENGTH)
	end

	for _, word in pairs(blacklist) do
		if str:find("[%p%s]" .. word) or str:find(word .. "[%p%s]") then
			return false, string.format("illegal characters used %q", word)
		end
	end

	local functions = {}

	for k,v in pairs(lib) do functions[k] = v end

	if extra_lib then
		for k,v in pairs(extra_lib) do functions[k] = v end
	end

	functions.select = select
	str = "local IN = select(1, ...) return " .. str

	local func = CompileString(str, "pac_expression", false)

	if isstring(func) then
		return false, func
	else
		setfenv(func, functions)
		return true, with_safe_strings(func)
	end
end

return compile_expression
