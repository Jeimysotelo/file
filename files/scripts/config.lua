----------------------------------------------------
---- fonYou iCarrier Data routing configuration ----
----------------------------------------------------


local Config = {

        -- HTTP request mapping

        RoutingVarsMapping = {
                Msisdn = {type ="header"; key = "X-Up-SubNo"};
                Forwarded = {type ="header"; key = "X-Forwarded-For"};
                Profile = {type ="query"; key = "user"};
        };

        EventVarsMapping = {
                Msisdn = {type ="header"; key = "X-Up-SubNo"};
        };

        -- Crypto

        AES = {
                Key = "6c63306963313e6661616c5700040501";
        };


}

return Config
