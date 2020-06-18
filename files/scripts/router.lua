-------------------------------------------------------------------
-------------------------------------------------------------------
-----------------     iCarrier Data routing core    ---------------
-------------------------------------------------------------------
-------------------------------------------------------------------

-----------------------
--- Local Functions ---
-----------------------

local function troughputApplyForMsisdn(msisdn, percentage)
	if msisdn == nil or msisdn == "" then
		return false
	end

	local lastTwoDigit = tonumber(string.sub(msisdn, -2))

	if lastTwoDigit < percentage then
		return true
	else
		return false
	end
end

local function getResponseBySource(sourceClass, msisdn)
	local responseBySource = config.ResponseBySource
	local response = responseBySource[sourceClass]

	if response == nil then
		return config.DefaultResponse, config.DefaultResponseURL, config.DefaultResponseTarget
	end

	local troughput = response.Troughput

	if troughput ~= nil and troughputApplyForMsisdn(msisdn, troughput.Percentage) then
		return troughput.ResponseType, troughput.Url, troughput.Target
	end

	return response.ResponseType, response.Url, response.Target
end

-----------------------------------
-------   REQUEST ROUTING   -------
-----------------------------------

---- Initialize variables ----

local isDiscarded = 0 -- Use 0/1 as nginx do not support boolean values in log conditional if

-- From HTTP request

local headers = ngx.req.get_headers()
local msisdn = util:getValueOrEmpty(util:getHeaderOrParamValue(headers, config.RoutingVarsMapping.Msisdn.type, config.RoutingVarsMapping.Msisdn.key))
local ggsnIp = util:firstValueCSV(util:getHeaderOrParamValue(headers, config.RoutingVarsMapping.Forwarded.type, config.RoutingVarsMapping.Forwarded.key))
local profile = util:getValueOrEmpty(util:getHeaderOrParamValue(headers, config.RoutingVarsMapping.Profile.type, config.RoutingVarsMapping.Profile.key))
local encryptedMsisdn = ""

---- HTTP headers classification ----

local trafficClass = config.TrafficClass.Standard
local sourceClass = modules:httpClassifier(headers)
local target = config.DefaultResponseTarget
local url = config.DefaultResponseURL
local response = config.DefaultResponse
local badContent = false

-- Bad content filter --

if msisdn == "" then
	trafficClass = config.TrafficClass.BadContent
	badContent = true
end

-- Actions --

if not badContent then
	encryptedMsisdn = crypto:encrypt(msisdn)
end

-- Get response from source and msisdn --

response, url, target = getResponseBySource(sourceClass, msisdn)

--- Set Discarded ---

if target == config.TargetTypes.Discarded then
	isDiscarded = 1;
end

---- DDR ----

ngx.var.x_isDiscarded = isDiscarded
ngx.var.x_isNotDiscarded = ((isDiscarded + 1) % 2)

-- Raw values

ngx.var.ddr_raw_headers = util:safeJsonEncode(headers)
ngx.var.ddr_raw_actions_info = ""

-- Regular values

ngx.var.ddr_traffic_source = sourceClass
ngx.var.ddr_traffic_class = trafficClass
ngx.var.ddr_msisdn = encryptedMsisdn
ngx.var.ddr_profile = profile
ngx.var.ddr_roaming = ""
ngx.var.ddr_user_agent = util:getValueOrEmpty(headers['User-Agent'])
ngx.var.ddr_accept = util:getValueOrEmpty(headers['Accept'])
ngx.var.ddr_ggsn_ip = ggsnIp
ngx.var.ddr_subscriber_ip = ""
ngx.var.ddr_referer_url = util:getValueOrEmpty(headers['Referer'])
ngx.var.ddr_requested_url = ""
ngx.var.ddr_requested_with_url = util:getValueOrEmpty(headers['X-Requested-With'])
ngx.var.ddr_language = util:getValueOrEmpty(headers['Accept-Language'])
ngx.var.ddr_target = target
ngx.var.ddr_target_url = url
ngx.var.ddr_action = ""

---- Set response ----

if response == config.ResponseTypes.Redirect then
	ngx.redirect(url)
elseif response == config.ResponseTypes.NginxExec then
	ngx.exec(url)
elseif response == config.ResponseTypes.LocationCapture then
	res = ngx.location.capture(url)
	local body = res.body

	if body ~= nil and body ~= "" then
		body = body:gsub("request_uuid_value", ngx.var.request_id)
	end

	ngx.say(body)
else
	ngx.exit(204)
end
