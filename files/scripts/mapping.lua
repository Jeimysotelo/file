local Mapping = {

	-- HTTP request variable mapping types

	QUERY_MAPPING = "query";
	HEADER_MAPPING = "header";
}

local crypto = require 'crypto'

local transforms = {}

transforms.firstValueCSV = function(value)
	return util:firstValueCSV(value)
end

transforms.rsaPrivateDecrypt = function(value)
	return crypto:externalDecrypt(value, 'rsaDecrypt')
end

transforms.internalEncrypt = function(value)
	return crypto:internalEncrypt(value)
end

local function applyTransform(transformName, value)
	local transform = transforms[transformName]

	if transform == nil then
		return value
	end

	local newValue = transform(value)

	if newValue == nil then
		return value
	end

	return newValue
end

function Mapping:getHeaderOrParamValue(headers, mapping)
	local value = ""

	if mapping == nil or mapping.key == nil or mapping.type == nil then
		return value
	end

	if mapping.type == Mapping.QUERY_MAPPING then
		value = ngx.var["arg_"..mapping.key]
	else
		value = headers[mapping.key]
	end

	if value == nil then
		return ""
	end

	if mapping.transform ~= nil then
		value = applyTransform(mapping.transform, value)
	end

	return value
end

return Mapping
