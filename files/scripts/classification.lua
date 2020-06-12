local Classification = {}

local  blacklists = require("blacklists")

-----------------------------------
--- HTTP traffic classification ---
-----------------------------------

local function checkRule(userAgent, accept, method, rule)

	if rule.Methods ~= nil and rule.Methods[1] ~= nil and rule.Methods[method] == nil then
		return false
	end

	if userAgent == nil then
		userAgent = util.NIL_KEYWORD
	end

	if accept == nil then
		accept = util.NIL_KEYWORD
	end

	if rule.IncludedUserAgents ~= nil and not util:tableMatchValue(rule.IncludedUserAgents, userAgent)  then
		return false
	end

	if rule.ExcludedUserAgents ~= nil and util:tableMatchValue(rule.ExcludedUserAgents, userAgent)  then
		return false
	end

	if rule.IncludedAccept ~= nil and not util:tableMatchValue(rule.IncludedAccept, accept)  then
		return false
	end

	if rule.ExcludedAccept ~= nil and util:tableMatchValue(rule.ExcludedAccept, accept)  then
		return false
	end

	return true
end

function Classification:httpClassifier(headers, method)
	local sourceClass = util.SC_UNKNOWN
	local userAgent = headers["User-Agent"]
	local accept = headers["Accept"]
	local checkedSources = {}
    if (type(userAgent) == "table") then
        userAgent = userAgent[1]
    end
    if (type(accept) == "table") then
        accept = accept[1]
    end

	for sourceClass, rule in pairs(config.SourceClassRules) do
		if checkRule(userAgent, accept, method, rule) then
			table.insert(checkedSources, { sourceClass=sourceClass; Priority=rule.Priority; })
		end
	end

	if #checkedSources == 1 then
		sourceClass = checkedSources[1].sourceClass
	elseif #checkedSources > 1 then
		table.sort(checkedSources, function (left, right) return left.Priority < right.Priority end )
		sourceClass = checkedSources[1].sourceClass
	end

	return sourceClass
end

-----------------
--- Blacklist ---
-----------------

local function checkTLDomainBlacklist(hostname)

	if blacklists.TLDomainBlacklist == nil then
		return false
	end

	local lastPointIndex = util:findFromEnd(hostname, ".")

	if lastPointIndex > 0 and lastPointIndex < hostname:len() then
		local tld = hostname:sub(lastPointIndex + 1, hostname:len())

		if blacklists.TLDomainBlacklist[tld] ~= nil then
			return true
		end
	end

	return false
end

local function checkTopBlacklist(hostname)

	if blacklists.TopHostNameBacklist == nil then
		return false
	end

	if blacklists.TopHostNameBacklist[hostname] ~= nil then
		return true
	end

	return false
end

local function checkRedisBlacklist(hostname)
	if not config.RedisBLActive then
		return false
	end

	local connInfo = util:getRedisConnInfo(config.BlacklistConn)

	local red = redis:new()
	red:set_timeout(connInfo.ConnTimeout)
	local ok, err = red:connect(util:nextConnection(connInfo.Balancer, connInfo.Hosts), connInfo.Port)

	local blacklisted = false

	if ok == 1 then
		local blacklisted = red:exists("odatos:bl:"..hostname:lower())
	end

	red:set_keepalive(connInfo.ConnIdleTimeout, connInfo.ConnPoolSize) -- Return connection to pool
	return (blacklisted == 1)
end

function Classification:isBlacklist(hostname)

	if hostname == "" then
		return false, ""
	end

	local isTLDomainBlacklist = checkTLDomainBlacklist(hostname)

	if isTLDomainBlacklist then
		return true, util.TC_BL_TL_DOMAIN
	end

	local isTopBlacklist = checkTopBlacklist(hostname)

	if isTopBlacklist then
		return true, util.TC_BL_HOSTNAME
	end

	local isRedisBlacklist = checkRedisBlacklist(hostname)

	if isRedisBlacklist then
		return true, util.TC_BL_HOSTNAME
	end

	return false, ""
end

return Classification
