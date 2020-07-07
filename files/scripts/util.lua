-----------------------------
----  Utility functions  ----
-----------------------------

local Util = {}

function Util:getValueOrEmpty(value)
	if value == nil then
		return ""
	end

	return value
end

function Util:safeJsonEncode(value)
	if value == nil then
		return ""
	end

	return cjson.encode(value)
end

function Util:safeJsonDecode(value)
	if value == nil then
		return {}
	end

	return cjson.decode(value)
end

function Util:firstValueCSV(csv)
	if csv == nil or csv == "" then
		return csv
	end

	local pos = csv:find(',')

	if pos > 0 then
		return csv:sub(0, pos)
	end

	return csv
end

function Util:getHeaderOrParamValue(headers, mappingType, key)
	local value = "";

	if mappingType == "query" then
		value = ngx.var["arg_"..key]
	else
		value = headers[key]
	end

	if value == nil then
		return ""
	end

	return value
end

return Util
