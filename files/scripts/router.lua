-------------------------------------------------------------------
-------------------------------------------------------------------
-----------------     iCarrier Data routing core    ---------------
-------------------------------------------------------------------
-------------------------------------------------------------------

local util = util
local mapping = mapping

-----------------------
--- Local Functions ---
-----------------------

local function executeActionSequence(sequenceInfo, params, response, url, executed, actionInfo)

	-- Check the maximum executed subsequences accepted
	if executed >= config.MaxSequencesElemAllowed then
		return response, url, params
 	end

	if sequenceInfo.DefaultResponse ~= nil then
		response = sequenceInfo.DefaultResponse
	end

	if sequenceInfo.DefaultUrl ~= nil then
		url = sequenceInfo.DefaultUrl
	end

	if sequenceInfo.DefaultTarget ~= nil then
		params.target = sequenceInfo.DefaultTarget
	end

	for i, elemName in pairs(sequenceInfo.Sequence) do

		local elem = config.SequenceElements[elemName]

		if elem.Type == util.ELEM_COND_ACTION then

			response, url, params, result, info = modules:executeAction(elem.Action, elemName, params, response, url)
			table.insert(actionInfo, info)

			local subseq = elem.SequenceByResult[result]

			if subseq ~= nil then
				executed = executed + #subseq
				response, url, params, actionInfo = executeActionSequence(subseq, params,  response, url, executed, actionInfo)
			end
		else
			response, url, params, result, info = modules:executeAction(elem.Action, elemName, params, response, url)
			table.insert(actionInfo, info)
		end
	end

	return response, url, params, actionInfo
end

local function getAndExecuteActionSequence(trafficClass, sourceClass, params, actionInfo)
	local response = config.DefaultResponse
	local url = config.DefaultResponseURL
	params.target = config.DefaultResponseTarget

	local checkedSeq = {}

	for k, seq in pairs(config.ActionSequences) do
		local trafficCondition = seq.Condition.trafficClass
		local sourceCondition = seq.Condition.source
		if (trafficCondition == nil or trafficCondition == trafficClass) and  (sourceCondition == nil or sourceCondition == sourceClass)then
			table.insert(checkedSeq, seq)
		end
	end

	if checkedSeq[1] ~= nil then
		table.sort(checkedSeq, function (left, right) return left.Condition.priority < right.Condition.priority end )
		response, url, params, actionInfo = executeActionSequence(checkedSeq[1], params, response, url, 0, actionInfo)
	end

	return response, url, params, actionInfo
end

local function isBadContent(headers)
	for k,var in pairs(config.BadContentVars) do
		local value = mapping:getHeaderOrParamValue(headers, config.RoutingVarsMapping[var])

		if value == nil or value == "" then
			return true
		end
	end

	return false
end

-----------------------------------
-------   REQUEST ROUTING   -------
-----------------------------------

-- HTTP request mapping

local headers = ngx.req.get_headers()
local notificationType = mapping:getHeaderOrParamValue(headers, config.RoutingVarsMapping.Notification)
local mainBalance = mapping:getHeaderOrParamValue(headers, config.RoutingVarsMapping.Balance)
local rating = mapping:getHeaderOrParamValue(headers, config.RoutingVarsMapping.RatingGroup)
local identifier = mapping:getHeaderOrParamValue(headers, config.RoutingVarsMapping.ServId)
local sClass = mapping:getHeaderOrParamValue(headers, config.RoutingVarsMapping.ServClass)
local uuidCer = mapping:getHeaderOrParamValue(headers, config.RoutingVarsMapping.CerUuid)

local recievedMsisdn = mapping:getHeaderOrParamValue(headers, config.RoutingVarsMapping.Msisdn)
local ggsnIp = mapping:getHeaderOrParamValue(headers, config.RoutingVarsMapping.Forwarded)
local requestedUrl = mapping:getHeaderOrParamValue(headers, config.RoutingVarsMapping.Url)
local profile = mapping:getHeaderOrParamValue(headers, config.RoutingVarsMapping.Profile)
local roaming = mapping:getHeaderOrParamValue(headers, config.RoutingVarsMapping.Roaming)
local subscriberIP = mapping:getHeaderOrParamValue(headers, config.RoutingVarsMapping.SubscriberIp)
local userAgent = util:getValueOrEmpty(headers['User-Agent'])
local accept = util:getValueOrEmpty(headers['Accept'])
local acceptLang = util:getValueOrEmpty(headers['Accept-Language'])
local referer = util:getValueOrEmpty(headers['Referer'])
local requestedWith = util:getValueOrEmpty(headers['X-Requested-With'])
local hostname = util:getHostName(requestedUrl)

---- Initialize variables ----

local cdrMsisdn = ""
local action = ""
local actionInfo = {}
local target = config.DefaultResponseTarget
local url = config.DefaultResponseURL
local response = config.DefaultResponse
local isDiscarded = 0 -- Use 0/1 as nginx do not support boolean values in log conditional if

local trafficClass = util.TC_STANDARD

---- Traffic Class classification ----

-- Blacklist --

local blacklisted, blacklistType = classifier:isBlacklist(hostname)

if blacklistType ~= "" then
	trafficClass = blacklistType
end

-- Bad content filter --

if isBadContent(headers) then
	trafficClass = util.TC_BAD_CONTENT
	target = config.TARGET_DISCARED
end

---- Source Class classification ----

local sourceClass = classifier:httpClassifier(headers, ngx.var.request_method)

-- Actions --

-- Set actions params values
local params = {
	notificationType = notificationType;
	mainBalance = mainBalance;
	rating = rating;
	identifier = identifier;
	sClass = sClass;
	uuidCer = uuidCer;
	recievedMsisdn = recievedMsisdn;
	target = target;
	profile = profile;
	roaming = roaming;
	ggsnIp = ggsnIp;
	host = hostname;
}

response, url, params, actionInfo = getAndExecuteActionSequence(trafficClass, sourceClass, params, actionInfo)

-- Update local variables from actions params response
cdrMsisdn = util:getValueOrDefault(params.encryptedMsisdn, recievedMsisdn)
target = util:getValueOrDefault(params.target, target)
action = util:getValueOrDefault(params.action, action)

--- Set Discarded ---

if target == config.TARGET_DISCARED then
	isDiscarded = 1;
end

---- DDR ----

ngx.var.x_isDiscarded = isDiscarded
ngx.var.x_isNotDiscarded = ((isDiscarded + 1) % 2)

-- Raw values

ngx.var.ddr_raw_headers = util:safeJsonEncode(headers)
ngx.var.ddr_raw_actions_info = util:safeJsonEncode(actionInfo)

-- Regular values

ngx.var.ddr_traffic_source = sourceClass
ngx.var.ddr_traffic_class = trafficClass
ngx.var.ddr_msisdn = cdrMsisdn
ngx.var.ddr_profile = profile
ngx.var.ddr_roaming = roaming
ngx.var.ddr_user_agent = userAgent
ngx.var.ddr_accept = accept
ngx.var.ddr_ggsn_ip = ggsnIp
ngx.var.ddr_subscriber_ip = subscriberIP
ngx.var.ddr_referer_url = referer
ngx.var.ddr_requested_url = requestedUrl
ngx.var.ddr_requested_with_url = requestedWith
ngx.var.ddr_language = acceptLang
ngx.var.ddr_target = target
ngx.var.ddr_target_url = url
ngx.var.ddr_action = action

---- Set response ----

if response == util.REDIRECT then
	url = url:gsub("request_uuid_value", ngx.var.request_id)
	ngx.redirect(url)
elseif response == util.LOCATION_CAPTURE then
	local res = ngx.location.capture(url)
	local body = res.body
	if body ~= nil and body ~= "" then
		body = body:gsub("request_uuid_value", ngx.var.request_id)
	end
	ngx.say(body)
else
	ngx.exit(204)
end
