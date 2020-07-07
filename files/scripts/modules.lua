----------------------------------------------------------------------
----------------------------------------------------------------------
-----------------     iCarrier Data routing modules    ---------------
----------------------------------------------------------------------
----------------------------------------------------------------------

local Modules = {}

-- HTTP trafic classification --

local function isBrowserUserAgent(userAgent)
	for k,v in pairs(config.BrowserUserAgents) do
		if userAgent:sub(1, v:len()) == v then
			return true
		end
	end

	return false
end

local function isBrowserHTMLAccept(accept)
	if (accept:match("text/html") or accept:match("*/*"))  then
		return true
	end

	return false
end

function Modules:httpClassifier(headers)
	local sourceClass = config.SourceClass.Unknown
	local userAgent = headers['User-Agent']
	local accept = headers['Accept']

	if userAgent == nil or userAgent == "" then
		return sourceClass
	end

	if isBrowserUserAgent(userAgent) then


		if accept == nil or accept == "" then
                        sourceClass = config.SourceClass.BrowserUnknown
		elseif isBrowserHTMLAccept(accept) then
			sourceClass = config.SourceClass.BrowserHTML
		else
			sourceClass = config.SourceClass.BrowserNotHTML
		end
	else
		sourceClass = config.SourceClass.App
	end

	return sourceClass
end


return Modules
