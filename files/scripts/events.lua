--------------------------------------------------------------------
--------------------------------------------------------------------
-----------------     iCarrier Data event handler    ---------------
--------------------------------------------------------------------
--------------------------------------------------------------------

------------------------------
------   Event routing   -----
------------------------------

--- HTTP request mapping

local headers = ngx.req.get_headers()
local msisdn = mapping:getHeaderOrParamValue(headers, config.RoutingVarsMapping.Msisdn)
local ggsnIp = mapping:getHeaderOrParamValue(headers, config.RoutingVarsMapping.Forwarded)

---- URL parsing ----

local eventRequest = ngx.req.get_uri_args(10)

---- Encrypt ----

local encryptedMsisdn = crypto:internalEncrypt(msisdn)

-- DDR --

ngx.var.ddr_evt_uuid = util:getValueOrEmpty(eventRequest.petitionUuid);
ngx.var.ddr_evt_msisdn = encryptedMsisdn;
ngx.var.ddr_evt_user_agent = util:getValueOrEmpty(headers['User-Agent']);
ngx.var.ddr_evt_source = util:getValueOrEmpty(eventRequest.source);
ngx.var.ddr_evt_event_class = util:getValueOrEmpty(eventRequest.eventClass);
ngx.var.ddr_evt_event = util:getValueOrEmpty(eventRequest.event);
ngx.var.ddr_evt_target = util:getValueOrEmpty(eventRequest.target);
ngx.var.ddr_evt_target_url = util:getValueOrEmpty(eventRequest.targetUrl);
ngx.var.ddr_evt_action = "";

-- Set response

ngx.exit(204)
