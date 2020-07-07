local Crypto = {}

local gcrypt = require("luagcrypt")

local function addPaddingToData(val)
	val = "H" .. val:lower() .. "4"
 	pad_value = 16 - (string.len(val) % 16)
 	return val .. string.rep(string.char(pad_value), pad_value)
end

function string.tohex(str)
    return (str:gsub('.', function (c)
        return string.format('%02X', string.byte(c))
    end))
end

function string.fromhex(str)
    return (str:gsub('..', function (cc)
        return string.char(tonumber(cc, 16))
    end))
end

local function aesEncryptMsisdn(number)
	if number == nil or number == "" then
		return ""
	end

	local keyHex = config.AES.Key
	local key = string.fromhex(keyHex)
	local cipher = gcrypt.Cipher(gcrypt.CIPHER_AES128, gcrypt.CIPHER_MODE_ECB)
	cipher:setkey(key)
	return string.tohex(cipher:encrypt(addPaddingToData(number)))
end

function Crypto:encrypt(plaintext)
	return aesEncryptMsisdn(plaintext)
end

function Crypto:decrypt(ciphertext)
end

return Crypto
