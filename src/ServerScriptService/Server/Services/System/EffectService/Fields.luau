local Config = require("./Config")
local Types = require("./Types")

local Fields = {}

function Fields.Text(value: any): string?
	return if typeof(value) == "string" and #value <= Config.Text then value else nil
end

local function flag(value: any): boolean?
	return if typeof(value) == "boolean" then value else nil
end

local function number(value: any, range: NumberRange): number?
	return if typeof(value) == "number" and value == value then math.clamp(value, range.Min, range.Max) else nil
end

local function vector(value: any, longest: number): Vector3?
	return if typeof(value) == "Vector3" and value.Magnitude <= longest then value else nil
end

function Fields.Read(value: any, field: Types.Field): any
	if field == "Text" then return Fields.Text(value) end
	if field == "Flag" then return flag(value) end
	if typeof(field) == "NumberRange" then return number(value, field) end

	return vector(value, (field :: { Longest: number }).Longest)
end

return Fields
