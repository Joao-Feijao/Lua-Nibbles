-----------------------------------------------------------------------------
-- Module: Nibbles
-- Author: Joao-Feijao (GitHub)
-- SPDX-License-Identifier: MIT
-----------------------------------------------------------------------------

-----------------------------------------------------------------------------
-- Declaring local cache
-----------------------------------------------------------------------------

local table = table
local string = string
local unpack <const> = table.unpack
local tostring <const> = tostring
local rawequal <const> = rawequal
local type <const> = type
local concat <const> = table.concat
local select <const> = select
local format <const> = string.format
local getmetatable <const> = getmetatable
local str_buf = {}
local str_bufsize = 0
local Num2Bin = {"0000", "0001", "0010", "0011", "0100", "0101", "0110", "0111", "1000", "1001", "1010", "1011", "1100", "1101", "1110", "1111"}
local Bin2Hex = {"0", "1", "2", "3", "4", "5", "6", "7", "8", "9", "A", "B", "C", "D", "E", "F"}
local pop_T = {0, 1, 1, 2, 1, 2, 2, 3, 1, 2, 2, 3, 2, 3, 3, 4}
local CLZ = {3, 2, 2, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0}
local CTZ = {0, 1, 0, 2, 0, 1, 0, 3, 0, 1, 0, 2, 0, 1, 0}
local Nibbles = {Code = true, Decode = true, Reverse = true, Slice = true, Rotate = true, Eq = true, SwapBit = true, GetBit = true, popcount = true, parity = true, tostrbit = true, tostrbyte = true, clz = true, ctz = true, anchor = true, state = true}

-----------------------------------------------------------------------------
-- Declaring Nibbles
-----------------------------------------------------------------------------

local Code <const> = function(bits, ...)
    local bits <const> = bits
    local bits_t <const> = type(bits)
    local bits_is <const> = bits_t == "table"
    local max <const> = (bits_is and #bits) or bits >> 2
    local anchored = false
    local endian = false
    local proxy = {}

    if bits_is then
        for i = 1, max do
            proxy[i] = bits[i] & 0x0F
        end

        if not bits["disinherit"] then
            local anch = bits["anchored"]
            if anch then
                anchored = anch
            end
            local endi = bits["endian"]
            if endi then
                endian = endi
            end
        end
    else
        if not ... then
            for i = 1, max do
                proxy[i] = 0
            end
        elseif type(...) == "table" then
            local val = ...
            local len <const> = #val

            for i = 1, max do
                proxy[i] = val[((i - 1) % len) + 1] & 0x0F
            end

            if not val["disinherit"] then
                local anch = val["anchored"]
                if anch then
                    anchored = anch
                end
                local endi = val["endian"]
                if endi then
                    endian = endi
                end
            end
        else
            local tot <const> = select("#", ...)
            if tot > 1 then
                local val = {...}
                for i = 1, max do
                    proxy[i] = val[((i - 1) % tot) + 1] & 0x0F
                end
            else
                local val <const> = ...
                for i = 1, max do
                    proxy[i] = (val >> ((max - i) << 2)) & 0x0F
                end
            end
        end
    end

    local Metatable <const> = {__name = "nibbles", __index = function(_, k)
        local v = proxy[k]
        if v ~= nil then
            return v
        end
        if k == "anchored" then
            return anchored
        end
        if k == "endian" then
            return endian
        end
        return Nibbles[k]
    end, __newindex = function(_, k, v)
        if type(k) == "number" and k >= 1 and k <= max and v >= 0 and v <= 15 then
            proxy[k] = v
        elseif k == "anchored" then
            anchored = not not v
        elseif k == "endian" then
            endian = not not v
        else
            error("nibble out of range (max: "..max..") or violated index value (max: 15)", 2)
        end
    end, __tostring = function(self)
        local proxy = proxy
        local bin = Bin2Hex
        local str = str_buf

        local len <const> = max
        for i = 1, len do
            str[i] = bin[(proxy[i] + 1)]
        end
        local str_len = str_bufsize
        for i = len + 1, str_len do
            str[i] = nil
        end

        str_bufsize = len
        return "{"..concat(str, ", ").."}"
    end, __tostrbit = function(self)
        local proxy = proxy
        local num = Num2Bin
        local str = str_buf

        local len <const> = max
        for i = 1, len do
            str[i] = num[proxy[i] + 1]
        end
        local str_len = str_bufsize
        for i = len + 1, str_len do
            str[i] = nil
        end

        str_bufsize = len
        return "{"..concat(str, ", ").."}"
    end, __tostrbyte = function(self, step)
        local proxy = proxy
        local bin = Bin2Hex
        local str = str_buf

        local k = 1
        if not step or step == 2 then
            local odd <const> = max & 1 == 1
            local len <const> = (odd and max - 1) or max
            for i = 1, len, 2 do
                str[k] = bin[proxy[i] + 1]..bin[proxy[i+1] + 1]
                k = k + 1
            end
            if odd then
                str[k] = bin[proxy[len + 1] + 1]
                k = k + 1
            end
        else
            local mod <const> = max % step
            local rest <const> = mod > 0
            local len <const> = (rest and max - mod) or max
            local j_len <const> = step - 1
            for i = 1, len, step do
                local p = bin[proxy[i] + 1]
                for j = 1, j_len do
                    p = p..bin[proxy[i+j] + 1]
                end
                str[k] = p
                k = k + 1
            end
            if rest then
                local p = bin[proxy[len + 1] + 1]
                for i = 2, mod do
                    p = p..bin[proxy[len + i] + 1]
                end
                str[k] = p
                k = k + 1
            end
        end
        local str_len = str_bufsize
        for i = k, str_len do
            str[i] = nil
        end

        str_bufsize = k - 1
        return "{"..concat(str, ", ").."}"
    end, __concat = function(self, b)
        local b <const> = b
        if type(self) == "table" and type(b) == "table" then
            local tab = {}
            
            local len <const> = max
            local proxy = proxy
            if rawequal(self, b) then
                for i = 1, len do
                    local v = proxy[i]
                    tab[i] = v
                    tab[len + i] = v
                end
            else
                local len_b <const> = #b
                for i = 1, len do
                    tab[i] = proxy[i] & 0x0F
                end
                for i = 1, len_b do
                    tab[len + i] = b[i] & 0x0F
                end
            end

            return Code(tab)
        else
            return tostring(self)..tostring(b)
        end
    end, __eq = function(a, b)
        local endian = endian
        local proxy = proxy
        local len <const> = max
        if len ~= #b then
            return false
        end
        if endian == b.endian then
            for i = 1, len do
                if proxy[i] ~= b[i] then
                    return false
                end
            end
        else
            local lim <const> = len - (len & 1)
            for i = 1, lim, 2 do
                if proxy[len - i] ~= b[i] or proxy[len - i + 1] ~= b[i + 1] then
                    return false
                end
            end
            if (len & 1) == 1 and proxy[1] ~= b[len] then
                return false
            end
        end

        return true
    end, __len = function()
        return max
    end, __bor = function(self, b)
        if type(b) == "number" then
            local tab = {}
            local len <const> = max
            if anchored then
                local val = b
                for i = len, 1, -1 do
                    tab[i] = proxy[i] | (val & 0x0F)
                    val = val >> 4
                end
            else
                for i = 1, len do
                    tab[i] = (proxy[i] | b) & 0x0F
                end
            end

            return Code(tab)
        else
            error("attempt to perform bitwise operation with a invalid value (try nibbles | number)", 2)
        end
    end, __band = function(self, b)
        local b <const> = b
        if type(b) == "number" then
            local tab = {}
            local len <const> = max
            if anchored then
                local val = b
                for i = len, 1, -1 do
                    tab[i] = proxy[i] & (val & 0x0F)
                    val = val >> 4
                end
            else
                local val = b & 0x0F
                for i = 1, len do
                    tab[i] = proxy[i] & val
                end
            end

            return Code(tab)
        else
            error("attempt to perform bitwise operation with a invalid value (try nibbles & number)", 2)
        end
    end, __bnot = function(self)
        local tab = {}
        local len <const> = max
        for i = 1, len do
            tab[i] = (~proxy[i]) & 0x0F
        end

        return Code(tab)
    end, __bxor = function(self, b)
        if type(b) == "number" then
            local tab = {}
            local len <const> = max
            if anchored then
                local val = b
                for i = len, 1, -1 do
                    tab[i] = proxy[i] ~ (val & 0x0F)
                    val = val >> 4
                end
            else
                for i = 1, len do
                    tab[i] = (proxy[i] ~ b) & 0x0F
                end
            end

            return Code(tab)
        else
            error("attempt to perform bitwise operation with a invalid value (try nibbles ~ number)", 2)
        end
    end, __shl = function(self, b)
        local b <const> = b
        if type(b) == "number" then
            local tab = {}
            local len <const> = max
            if anchored then
                local carry = 0
                for i = len, 1, -1 do
                    local v = (proxy[i] << b) + carry
                    tab[i] = v & 0x0F
                    carry = v >> 4
                end
            else
                for i = 1, len do
                    tab[i] = (proxy[i] << b) & 0x0F
                end
            end

            return Code(tab)
        else
            error("attempt to perform bitwise operation with a invalid value (try nibbles << number)", 2)
        end
    end, __shr = function(self, b)
        local b <const> = b
        if type(b) == "number" then
            local tab = {}
            local len <const> = max
            if anchored then
                local bit <const> = b & 3
                local inv <const> = 4 - bit
                local mod <const> = b >> 2
                if bit > 0 then
                    local carry = 0
                    for i = 1, len do
                        local v = proxy[i - mod] or 0
                        tab[i] = ((v >> bit) | carry) & 0x0F
                        carry = (v << inv) & 0x0F
                    end
                else
                    for i = 1, len do
                        tab[i] = proxy[(i - mod)] or 0
                    end
                end
            else
                for i = 1, len do
                    tab[i] = (proxy[i] >> b) & 0x0F
                end
            end

            return Code(tab)
        else
            error("attempt to perform bitwise operation with a invalid value (try nibbles >> number)", 2)
        end
    end, __unm = function(self)
        local tab = {}
        local len <const> = max
        if anchored then
            tab[1] = proxy[1] ~ 0x08
            for i = 2, len do
                tab[i] = proxy[i]
            end
        else
            for i = 1, len do
                tab[i] = proxy[i] ~ 0x08
            end
        end

        return Code(tab)
    end}

    local setmetatable <const> = setmetatable

    local nib = setmetatable({}, Metatable)
    
    return nib
end
local Decode <const> = function(self, conf)
    local len <const> = #self
    if conf then
        local num = 0
        local e = conf.endian
        local e2 = self.endian
        local rev = (e and not e2) or (not e and e2)

        local signal = conf.signal or "msb"
        local size = conf.block
        if signal == "msb" or size then
            if not size then
                if rev then
                    for i = 1, len do
                        num = (num << 4) | self[i]
                    end
                else
                    for i = len, 1, -1 do
                        num = (num << 4) | self[i]
                    end
                end

                return num
            end

            local buf = {}
            local n = 1
            local r <const> = (len % size)
            for i = 1, len - r, size do
                local l = i + size - 1
                for j = i, l do
                    num = (num << 4) | (self[j] or 0)
                end
                buf[n] = num
                num = 0
                n = n + 1
            end
            if r > 0 then
                for i = len - r + 1, len do
                    num = (num << 4) | self[i]
                    buf[n] = num
                end
            end
            return buf
        elseif signal == "u" then
            if rev then
                for i = 1, len do
                    num = (num << 4) | self[i]
                end
            else
                for i = len, 1, -1 do
                    num = (num << 4) | self[i]
                end
            end

            local D <const> = "%u"
            return format(D, num)
        elseif signal == "abs" then
            if rev then
                for i = 1, len do
                    num = (num << 4) | self[i]
                end
            else
                for i = len, 1, -1 do
                    num = (num << 4) | self[i]
                end
            end

            if num < 0 then
                return ~num + 1
            else
                return num
            end
        end
    else
        local num = 0
        for i = 1, len do
            num = (num << 4) | self[i]
        end

        return num
    end
end
local Reverse <const> = function(self, mode, step)
    local tab = {}
    local len <const> = #self

    if not mode then
        local lim = len - 1
        local e = self.endian
        if e then
            for i = 1, lim, 2 do
                tab[i], tab[i+1] = self[len - i], self[len - i + 1]
            end
            
            if len & 1 == 1 then
                tab[len] = self[1]
            end
        else
            for i = lim, 1, -2 do
                tab[i], tab[i+1] = self[len - i], self[len - i + 1]
            end
            
            if len & 1 == 1 then
                tab[1] = self[len]
            end
        end
        tab["endian"] = not e
    elseif mode == "step" and step then
        if step == 2 then
            local lim = len - 1
            for i = 1, lim, 2 do
                tab[i], tab[i+1] = self[len - i], self[len - i + 1]
            end

            if len & 1 == 1 then
                tab[len] = self[1]
            end
        else
            local s <const> = -step
            local r <const> = len % step
            local lim <const> = len - r
            local k = 1
            for i = lim - step + 1, 1, s do
                for j = 0, step - 1 do
                    tab[k + j] = self[i + j]
                end
                k = k + step
            end
            for j = 1, r do
                tab[k + j - 1] = self[lim + j]
            end
        end
    elseif mode == "swap" and step then
        if step == 2 then
            local lim = len - 1
            for k = 1, lim, 2 do
                tab[k], tab[k + 1] = self[k + 1], self[k]
            end

            if len & 1 == 1 then
                tab[len] = self[len]
            end
        elseif step < 0 then
            local s <const> = -step
            local r <const> = (len % s)
            for i = 1, r do
                tab[((-len - i + 1) % len) + 1] = self[((len - (((len + s - i) % len) + r) % len) + s) % len + 1]
            end
            for i = 2, len - r, s do
                local base <const> = i + s - 1
                for j = 0, s - 1 do
                    tab[i + j] = self[base - j]
                end
            end
        else
            local r <const> = len % step
            local lim <const> = len - r
            for i = 0, lim - step, step do
                for j = 1, step do
                    tab[i + j] = self[i + step + 1 - j]
                end
            end
            for j = 1, r do
                tab[lim + j] = self[lim - j + r + 1]
            end
        end
    elseif mode == "nibble" then
        for i = 1, len do
            tab[i] = self[len - i + 1]
        end
    else
        local MODE = {["step"] = true, ["swap"] = true, ["nibble"] = true}
        if not MODE[mode] then
            error("mode '"..tostring(mode).."' is unknown, try (case-sensitive): 'step', 'swap', 'nibble' or (no value)", 2)
        else
            error("explicit step (3rd argument: number) is required for mode '"..mode.."'", 2)
        end
    end

    return Code(tab)
end
local Slice <const> = function(self, i, j, num)
    i = i or 1
    j = j or #self
    if i < 0 then i = #self + i + 1 end
    if j < 0 then j = #self + j + 1 end

    if num then
        local k = 0
        for id = i, j do
            k = (k << 4) | (self[id] & 0x0F)
        end

        return k
    else
        local tab = {}
        local k = 1
        for id = i, j do
            tab[k] = self[id]
            k = k + 1
        end

        return Code(tab)
    end
end
local Rotate <const> = function(self, disp)
    local len <const> = #self

    if not self.anchored then
        local d <const> = disp & 3
        if d == 0 then
            return Code(self)
        end

        local inv <const> = 4 - d
        local tab = {}
        for i = 1, len do
            local v = self[i]
            tab[i] = ((v << d) | (v >> inv)) & 0x0F
        end

        return Code(tab)
    else
        if len == 0 then
            return Nibbles.Code(self)
        end

        local tot <const> = len << 2
        local d <const> = disp % tot
        if d == 0 then
            return Code(self)
        end

        local tab = {}
        local carry = 0
        for i = len, 1, -1 do
            local v = (self[i] << d) + carry
            tab[i] = v & 0x0F
            carry = v >> 4
        end

        local b <const> = tot - d
        local bit <const> = b & 3
        local inv <const> = 4 - bit
        local mod <const> = b >> 2
        if bit > 0 then
            carry = 0
            for i = 1, len do
                local v = self[i - mod] or 0
                tab[i] = tab[i] | (((v >> bit) | carry) & 0x0F)
                carry = (v << inv) & 0x0F
            end
        else
            for i = 1, len do
                tab[i] = tab[i] | (self[i - mod] or 0)
            end
        end

        return Code(tab)
    end
end
local Eq <const> = function(self, b, conf)
    if rawequal(self, b) then
        return true
    end

    if type(b) == "table" then
        local mt = getmetatable(self)

        if mt then
            local func = mt.__eq
            if func then
                return func(self, b)
            end
        end

        local len <const> = #self
        if len ~= #b then
            return false
        end
        local e2 = b.endian
        if e2 == nil or self.endian == e2 then
            for i = 1, len do
                if self[i] ~= b[i] then
                    return false
                end
            end
        else
            local lim <const> = len - (len & 1)
            for i = 1, lim, 2 do
                if self[len - i] ~= b[i] or self[len - i + 1] ~= b[i + 1] then
                    return false
                end
            end
            if (len & 1) == 1 and self[1] ~= b[len] then
                return false
            end
        end

        return true
    else
        return Decode(self, conf) == b
    end
end
local SwapBit <const> = function(self, pos)
    local p <const> = pos - 1
    local q <const> = #self - (p >> 2)
    local tab = Code{disinherit = true, unpack(self)}
    tab[q] = tab[q] ~ (1 << (p & 3))
    return tab
end
local GetBit <const> = function(self, pos)
    local p <const> = pos - 1
    return (self[#self - (p >> 2)] & (1 << (p & 3))) ~= 0
end

local popcount <const> = function(self)
    local count = 0
    for i = 1, #self do
        count = count + pop_T[self[i] + 1]
    end
    return count
end
local parity <const> = function(self)
    local count = 0
    for i = 1, #self do
        count = count + pop_T[self[i] + 1]
    end
    return (count & 1) == 1
end
local tostrbit <const> = function(self)
    local mt = getmetatable(self)

    if mt then
        local func = mt.__tostrbit
        if func then
            return func(self)
        end
    end

    return false
end
local tostrbyte <const> = function(self, step)
    local mt = getmetatable(self)

    if mt then
        local func = mt.__tostrbyte
        if func then
            return func(self, step)
        end
    end

    return false
end
local clz <const> = function(self)
    local k = 0
    for i = 1, #self do
        local val = self[i]
        if val == 0 then
            k = k + 4
        else
            return k + CLZ[val]
        end
    end

    return k
end
local ctz <const> = function(self)
    local k = 0
    for i = #self, 1, -1 do
        local val = self[i]
        if val == 0 then
            k = k + 4
        else
            return k + CTZ[val]
        end
    end

    return k
end
local anchor <const> = function(self, v)
    self.anchored = (v == nil and not self.anchored) or v
end
local state <const> = function(self)
    return (self.anchored and "Anchored") or "SWAR", (self.endian and "Little") or "Big"
end

Nibbles.Code = Code
Nibbles.Decode = Decode
Nibbles.Reverse = Reverse
Nibbles.Slice = Slice
Nibbles.Rotate = Rotate
Nibbles.Eq = Eq
Nibbles.SwapBit = SwapBit
Nibbles.GetBit = GetBit
Nibbles.popcount = popcount
Nibbles.parity = parity
Nibbles.tostrbit = tostrbit
Nibbles.tostrbyte = tostrbyte
Nibbles.clz = clz
Nibbles.ctz = ctz
Nibbles.anchor = anchor
Nibbles.state = state

return Nibbles

-----------------------------------------------------------------------------
-- Copyright (c) 2027 Joao-Feijao
-----------------------------------------------------------------------------