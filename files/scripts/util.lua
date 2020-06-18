-----------------------------
----  Utility functions  ----
-----------------------------
local Util = {

	-- Source Class included/excluded rules nil keyword

	NIL_KEYWORD = "NIL";

	-- Source Class types

	SC_BROWSER_HTML = "BROWSER_HTML";
	SC_BROWSER_NOT_HTML = "BROWSER_NOT_HTML";
	SC_BROWSER_UNKNWON = "BROWSER_UNKNWON ";
	SC_APP = "APP";
	SC_UNKNOWN = "UNKNOWN";

	-- Traffic Class types

	TC_UNKNOWN = "UNKNOWN";
	TC_BAD_CONTENT = "BAD_CONTENT";
	TC_STANDARD = "STANDARD";
	TC_BL_TL_DOMAIN = "BL_TL_DOMAIN";
	TC_BL_HOSTNAME = "BL_HOST";

	-- Response types

	REDIRECT = "REDIRECT";
	NO_CONTENT = "NO_CONTENT";
	LOCATION_CAPTURE = "LOCATION_CAPTURE";

	-- Sequence element types

	ELEM_ACTION = "ACTION";
	ELEM_COND_ACTION = "COND_ACTION";

	-- Balancing types

	BALANCER_ROUND_ROBIN = "ROUND_ROBIN";
	BALANCER_RANDOM = "RANDOM";
	BALANCER_USER_BASED = "USER_BASED";
	BALANCER_ENCR_USER_BASED = "ENCR_USER_BASED";

	-- Throughput types

	THR_USER_BASED = "USER_BASED";
	THR_RANDOM = "RANDOM";

}

local requests = ngx.shared.requests

function Util:nextConnection(type, ips, msisdn, msisdnEncrypted)
	local count, err = requests:incr("count", 1)
	local index = count%(#ips) + 1

	if type == Util.THR_RANDOM then
		index = math.random(0, #ips-1)%(#ips) + 1
	elseif msisdn ~= nil and type == Util.BALANCER_USER_BASED then
		index = tonumber(string.sub(msisdn, -2))%(#ips) + 1
	elseif msisdn ~= nil and type == Util.BALANCER_ENCR_USER_BASED then
		index = tonumber(string.sub(msisdnEncrypted, -1), 16)%(#ips) + 1
	end

	return ips[index]
end

function Util:getRedisConnInfo(info)

	if info == nil then
		return {
			Hosts = config.DefRedisHosts;
			Port = config.DefRedisPort;
			ConnTimeout = config.DefRedisConnTimeout;
			ConnIdleTimeout = config.DefRedisConnIdleTimeout;
			ConnPoolSize = config.DefRedisConnPoolSize;
			Balancer = config.DefRedisBalancer;
		}
	end

	return info
end

function Util:findFromEnd(text, charToFind)

	if text == nil then
		return -1
	end

	for i = text:len(), 1, -1 do
		local v = text:sub(i,i)
		if charToFind == v then
			return i
		end
	end

	return -1
end

function Util:getValueOrEmpty(value)
	if value == nil then
		return ""
	end

	return value
end

function Util:getValueOrDefault(value, default)
	if value == nil then
		return default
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

	if pos > 2 then
		return csv:sub(0, pos-1)
	end

	return csv
end

function Util:tableMatchValue(t, value)
	for k,v in pairs(t) do
		if value:match(v) then
			return true
		end
	end

	return false
end

function Util:getHostName(url)

	if url == nil or url == "" then
		return ""
	end

	local unescapedUrl = ngx.unescape_uri(url)
  	local parsed = neturl.parse(unescapedUrl)
	return parsed.host
end
function Util:toint(n)
    local s = tostring(n)
    local i, j = s:find('%.')
    if i then
        return tonumber(s:sub(1, i-1))
    else
        return n
    end
end

return Util
