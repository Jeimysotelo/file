----------------------------------------------------------------------
----------------------------------------------------------------------
-----------------     iCarrier Data routing modules    ---------------
----------------------------------------------------------------------
----------------------------------------------------------------------

local Modules = {

	-- Values types

	PARAM = "PARAM";
	REDIS = "REDIS";
	NOW   = "NOW";
	T_NOW = "T_NOW";
	UUID  = "UUID";
	

	-- Values data types

	NUMBER = "number"

}

local crypto = require 'crypto'

-------------------------------
--- Actions Local functions ---
-------------------------------

-- ThroughputController --

local function checkThroughputCtrlRange(value, ranges)

	if value == nil then
		return nil
	end

	for i,range in pairs(ranges) do

		if value >= range.Init and value < range.End then
			return range
		end

	end

	return nil
end

-- External Action --

local function createAttemptJson(attemptData, params)
	local data = {}

	for k,v in pairs(attemptData) do

		if v.type == Modules.PARAM then
			data[k] = string.format(v.value, params[v.key])
		elseif v.type == Modules.NOW then
			data[k] = string.format(v.value, ngx.var.time_iso8601)
	    elseif v.type == Modules.T_NOW then
	        data[k] = string.format(v.value, util:toint(ngx.var.msec))
	    elseif v.type == Modules.UUID then
	        data[k] = string.format(v.value,ngx.var.request_id)
		else
			data[k] = v.value
		end

	end

	return util:safeJsonEncode(data)
end

-- Profiling --

local function checkCondition(v, rv, op, dtype)

	if dtype == Modules.NUMBER then
		v = tonumber(v)
		rv = tonumber(rv)
	else
		v = tostring(v)
		rv = tostring(rv)
	end
    if type(v) ~= type(rv) then
     return false
    end
	if op == "=" then
		return (v == rv)
	elseif op == ">" then
		return (v > rv)
	elseif op == ">=" then
		return (v >= rv)
	elseif op == "<" then
		return (v < rv)
	elseif op == "<=" then
		return (v <= rv)
	else
		return (v == rv)
	end

end

local function checkRule(rule, redisData, params)

	for k,condData in pairs(rule.Conditions) do
		local value = params[k]

		if redisData ~= nil and condData.type == Modules.REDIS then
			value = redisData[k]
		end

		if not checkCondition(value, condData.value, condData.op, condData.dtype) then
			return false
		end
	end

	return true
end

local function checkProfileRules(rules, redisData, params)

	if rules == nil then
		return nil
	end

	local checked = {}

	for i,rule in pairs(rules) do
		if checkRule(rule, redisData, params) then
			table.insert(checked, rule)
		end
	end

	if #checked == 1 then
		return checked[1]
	elseif #checked > 1 then
		table.sort(checked, function (left, right) return left.Priority < right.Priority end )
		return checked[1]
	end

	return nil
end

local function profilingRules(rules, elemName, params, previousResponse, previousUrl, redisData)
	local response = previousResponse
	local url = previousUrl
	local result = ""

	local checkedRule = checkProfileRules(rules, redisData, params)

	if checkedRule == nil then
		return response, url, params, result
	end

	if checkedRule.ResponseType ~= nil then
		response = checkedRule.ResponseType
	end

	if checkedRule.Url ~= nil then
		url = checkedRule.Url
	end

	if checkedRule.Target ~= nil then
		params.target = checkedRule.Target
	end

	if checkedRule.Result ~= nil then
		result = checkedRule.Result
	end

	return response, url, params, result
end

local function getRedisProfileData(key, connInfo, msisdn, encryptedMsisdn)
	local red = redis:new()
	red:set_timeout(connInfo.ConnTimeout)
	local ok, err = red:connect(util:nextConnection(connInfo.Balancer, connInfo.Hosts, msisdn, encryptedMsisdn), connInfo.Port)

	local data, err = red:get(key)
	red:set_keepalive(connInfo.ConnIdleTimeout, connInfo.ConnPoolSize) -- Return connection to pool

	if err == nil and data ~= ngx.null then
		return util:safeJsonDecode(data)
	end

	return nil
end

local function containsRedisType(rules)
	for k,rule in pairs(rules) do
		for i,c in pairs(rule.Conditions) do
			if c.type ~= nil and c.type == Modules.REDIS then
				return true
			end
		end
	end
	return false
end

----------------------
--- Action modules ---
----------------------

local actions = {}

-- External Decrypt
actions.externalDecrypt = function(elemName, params, previousResponse, previousUrl)

	local method = config.Decrypt.DefaultMethod
	local elemConfig = config.Decrypt[elemName]

	if elemConfig ~= nil then
		method = elemConfig.Method
	end

	params.msisdn = crypto:externalDecrypt(params.recievedMsisdn, method)
	return previousResponse, previousUrl, params
end

-- Internal Encrypt
actions.internalEncrypt = function(elemName, params, previousResponse, previousUrl)

	if params.msisdn == nil or params.msisdn == "" then
		params.encryptedMsisdn = crypto:internalEncrypt(params.recievedMsisdn)
	else
		params.encryptedMsisdn = crypto:internalEncrypt(params.msisdn)
	end

	return previousResponse, previousUrl, params
end

-- Throughput Controller --

actions.throughputCtrl = function(elemName, params, previousResponse, previousUrl)

	local throughputConfig = config.ThroughputController[elemName]

	if throughputConfig == nil then
		return previousResponse, previousUrl, params, ""
	end

	local ctrlValue = math.random(0, 99)
	local msisdn = params.msisdn

	if msisdn == nil then
		msisdn = params.recievedMsisdn
	end

	if throughputConfig.Type == util.THR_USER_BASED then
		ctrlValue = tonumber(string.sub(msisdn, -2))
	end

	local range = checkThroughputCtrlRange(ctrlValue, throughputConfig.Ranges)

	if range == nil then
		return previousResponse, previousUrl, params, ""
	end

	if range.Target ~= nil then
		params.target = range.Target
	end

	local response = previousResponse
	local url = previousUrl

	if range.ResponseType ~= nil then
		response = range.ResponseType
	end

	if range.Url ~= nil then
		url = range.Url
	end

	return response, url, params, range.Result
end

-- External Action --

actions.externalRedisAction = function(elemName, params, previousResponse, previousUrl)

	if params.encryptedMsisdn == nil or params.encryptedMsisdn == "" then
		return previousResponse, previousUrl, params, ""
	end

	local actionConfig = config.ExternalRedisAction[elemName]
	local connInfo = util:getRedisConnInfo(actionConfig.ImpactConn)
	local msisdn =  params.msisdn
	local impactKey = elemName:lower()..":imp:"..params.encryptedMsisdn

	if msisdn == nil then
		msisdn = params.recievedMsisdn
	end

	-- Check impact

	local red = redis:new()
	red:set_timeout(connInfo.ConnTimeout)

	if not actionConfig.ImpactNotActive then

		local ok, err = red:connect(util:nextConnection(connInfo.Balancer, connInfo.Hosts, msisdn, params.encryptedMsisdn), connInfo.Port)

		if not ok then
			return previousResponse, previousUrl, params, ""
		end


		local impacted = red:exists(impactKey)

		if impacted == 1 then
			red:set_keepalive(connInfo.ConnIdleTimeout, connInfo.ConnPoolSize) -- Return connection to pool
			return previousResponse, previousUrl, params, ""
		end
	end

	-- Send push

	local connInfoPush = util:getRedisConnInfo(actionConfig.PushConn)

	local redp = redis:new()
	redp:set_timeout(connInfoPush.ConnTimeout)
	local ok, err = redp:connect(util:nextConnection(connInfoPush.Balancer, connInfoPush.Hosts, msisdn, params.encryptedMsisdn), connInfoPush.Port)

	if not ok then
		red:set_keepalive(connInfo.ConnIdleTimeout, connInfo.ConnPoolSize) -- Return connection to pool
		return previousResponse, previousUrl, params, ""
	end

	local res, err = redp:lpush(actionConfig.RedisKey, createAttemptJson(actionConfig.AttemptData, params))
	redp:set_keepalive(connInfoPush.ConnIdleTimeout, connInfoPush.ConnPoolSize) -- Return connection to pool

	if err == nil and actionConfig.ImpactNotActive ~= true then
		-- Set impact
		red:init_pipeline()
		red:set(impactKey, "1")
		red:expire(impactKey, actionConfig.ImpactExpireSecs)
		red:commit_pipeline()
	end

	params.action = elemName

	red:set_keepalive(connInfo.ConnIdleTimeout, connInfo.ConnPoolSize) -- Return connection to pool
	return previousResponse, previousUrl, params, ""
end

-- Profiling --

-- URL profiling rules --

actions.hostProfilingRules = function(elemName, params, previousResponse, previousUrl)

	if params.encryptedMsisdn == nil then
		return previousResponse, previousUrl, params, ""
	end

	local redisData = nil

	if containsRedisType(config.HostRules[elemName]) then
		local connInfo = util:getRedisConnInfo(config.HostRules.RedisConn)
		redisData = getRedisProfileData("host:profile:"..params.host, connInfo)
	end

	return profilingRules(config.HostRules[elemName], elemName, params, previousResponse, previousUrl, redisData)
end

-- User profiling rules --

actions.userProfilingRules = function(elemName, params, previousResponse, previousUrl)

	if params.encryptedMsisdn == nil then
		return previousResponse, previousUrl, params, ""
	end

	local msisdn =  params.msisdn

	if msisdn == nil then
		msisdn = params.recievedMsisdn
	end

	local redisData = nil

	if containsRedisType(config.UserRules[elemName]) then
		local connInfo = util:getRedisConnInfo(config.UserRules.RedisConn)
		redisData = getRedisProfileData("msisdn:profile:"..params.encryptedMsisdn, connInfo, msisdn, params.encryptedMsisdn)
	end

	return profilingRules(config.UserRules[elemName], elemName, params, previousResponse, previousUrl, redisData)
end


-- Execute a defined action
function Modules:executeAction(fname, elemName, params, previousResponse, previousUrl)
	if fname == nil then
		return params, previousResponse, previousUrl, ""
	end

	ngx.update_time()
	local before = ngx.now()

	local response, url, params, result, info = actions[fname](elemName, params, previousResponse, previousUrl)

	ngx.update_time()
	local diff = ngx.now() - before

	if info == nil then
		info = { ename = elemName; fname = fname; time = diff }
	else
		info.ename = elemName
		info.fname = fname
		info.time = diff
	end

	return response, url, params, result, info
end

return Modules
