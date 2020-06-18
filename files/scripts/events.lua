--------------------------------------------------------------------
--------------------------------------------------------------------
-----------------     iCarrier Data event handler    ---------------
--------------------------------------------------------------------
--------------------------------------------------------------------

------------------------------
------   Event routing   -----
------------------------------

--- HTTP request mapping


ngx.log(ngx.ERR, "INIT DDR FILE")

local headers = ngx.req.get_headers()
local requestURL =  ngx.var.request_uri
local msisdn = util:getValueOrEmpty(util:getHeaderOrParamValue(headers, config.RoutingVarsMapping.Msisdn.type, config.RoutingVarsMapping.Msisdn.key))
local ggsnIp = util:firstValueCSV(util:getHeaderOrParamValue(headers, config.RoutingVarsMapping.Forwarded.type, config.RoutingVarsMapping.Forwarded.key))
local destination = ngx.var.destination;
local uri = destination;


---- URL parsing ----

local eventRequest = ngx.req.get_uri_args(10)

---- Encrypt ----

local encryptedMsisdn = crypto:encrypt(msisdn)

-- DDR --

ngx.var.ddr_evt_uuid = util:getValueOrEmpty(eventRequest.petitionUuid);
ngx.var.ddr_evt_msisdn = encryptedMsisdn;
ngx.var.ddr_evt_user_agent = util:getValueOrEmpty(headers['User-Agent']);
ngx.var.ddr_evt_source = util:getValueOrEmpty(eventRequest.source);
ngx.var.ddr_evt_event_class = util:getValueOrEmpty(eventRequest.eventClass);
ngx.var.ddr_evt_event = util:getValueOrEmpty(eventRequest.event);
ngx.var.ddr_evt_requested_url = ngx.var.request_uri;
ngx.var.ddr_evt_target = util:getValueOrEmpty(eventRequest.target);
ngx.var.ddr_evt_target_url = destination;
ngx.var.ddr_evt_response_code = ngx.HTTP_MOVED_TEMPORARILY;
ngx.var.ddr_evt_action = "";

ngx.log(ngx.ERR, ngx.HTTP_MOVED_TEMPORARILY)
ngx.log(ngx.ERR, "Writing DDR")
ngx.log(ngx.ERR, ngx.var.request_uri)
-- Set response

--ngx.exit(204)
ngx.redirect(uri, ngx.HTTP_MOVED_TEMPORARILY)
