local rl = require("raylib")
local ui = require("game.hud")
local resonance = {}

-- 00-megalovania.ogg, mono 44100 Hz. One hex triplet per 2940 samples.
-- Centred Hann FFT (4096), RMS in 30–220, 220–1800 and 1800–12000 Hz.
-- Each band scaled between its 5th and 98th percentiles and rounded to 0..15.
local envelope = ([[
4940a43930a43950a51210003950a51210000000003950951110003950951110003950950630433a40a33a5095395095
3a40a43a40a43a50951110003a50951110000000003a50951110003a50951110003a50950630433b40a33a60953a6095
3b40a33b40a33a50951000003a60951000000000003a60951000003a60951000003a60950530433b40a33b60953b6095
3b40a33b40a33b60951000003b60951000000000003b60951000003b60951000003b60950530433c40933b60953b6095
e95f843b4093dc6f95200000db6f95e11f11200000eb6f95200000eb6f95200000eb6f95253043eb4f93eb6f953b6095
ef5fb43c40a3eb6f95100000eb6f95e11f11100000ec6f95100000eb6f95100000ec6f95153043ec4f93ec6f952b6185
ea4f832c4183fc6e95000000ec6f95e11f11000000ec6e85000000ec6f85100000fc7f85153043ec4f93ec7f851b6185
ef5fb32d4193fc6f84000000ec6e85e11e11000000fc6f85269122fc6f85248112ecbf85474142ecae94ecbf851b6184
ff7fa41f61a4e8fe68000000fe6f84f11f11249112fb6f94652000fa7e84138101fd6f94484163fd5e93eeae941a6184
fc7f741a7174e9fe68000100fd7f84f11e11138101fd6e84541100fb6e94128111fe6ea45a4263ff6e94eeae941b6294
fb7f64196264e9ee58000100dd6e74f11e11138111fb6e64431100fd6e64248211f86d64563243f95e63e99e641d6364
ff6e940e6294e9fd57000211fd6e84f11d11136211fa6e74138211fa6e64137322ed9e94473363fe8d83ee9e83096474
ea6e64096564e8ed57000332fa6d63f11d11135311fd6c74431221fb6d74147322fb6e84673453fc5e74eb9d740c6484
fd5c830d4476e8ec45000432fd6e63f11c12236432fa6b53421422fd6c54136422f97c75554553f96d65ea9c640c6664
ec5d830c5675e8cc46000653ea6b53f11b13126442fb6c73421652f96b64125552fd5c94473673fd4c85ed7a84096684
d96c64096768f8dc34000764fc6c43f11914135643fc6c44136853fb6955135844e98a86388678f88b66e88b65076986
e98a66045767e8aa66088664e21c45f88a36124645f88a77355756f88a46135855f88a86355855f55b57f67855055987
e98866045758e99966078764e11b55f78936124856f88877255866f7896928a867f88887278967f88b37e34700000b86
e88756045979e89867078963f21b66f88769156967f78887245967f78768146a1af1c974211a67f78c69e5651200088b
f4c609008a2de2d703000b6bf1cb68f7873e12da1cf1c65b149b18f1863a12992af29888218b3be29b2ae29608008db8
f88576065e9be89478078c84e42c78f78527113c88f88696145b98f7856a156b98f888a7245d75f65c7ae66456065ac8
f88476055c9cf89488077b84f32e88f77338113da8f88652100d99f8858b178c5df3c7c9168ea8f87cace88386065d9e
f3c459038dadf88356045ccae88c56f5559c178d76f5574e10cd59f3859d178e76f557a9177d86f55dade78276055fe9
f97296065dade89289078c84f32e89f77238112d5ef3b42d119e58f3823c118d6bf38878108d6ce38d6cf38158028de5
f932c4093dcaf95100000de7f95e11f1134a112fc6f956e7195ff8fc74ca1a5ef8fc66d71a5ef7fc5efcfc74f81c6df8
fc54f71c5ffcec7063053cf9fc6e63f6327a164ec7fa5694053fc7fa5269163ec7fa53a5174ef7fc5ddbe953f81b6fcf
e8c1c4193efcfb62c6194ff8eb6ec6e953db195ff8fb68d6095fc7e952da195ec7f957e71a5fd5f94ebfe7e1ba278fbf
f8c1b8288efbfb6063153ff8eb6ec6e943da195ff8eb6167053fc6e95268163edae966a5174ed9f94ecbe951c6295ff7
eb51c5294efbeb6053153ff8eb5f63e5323f10cfb9e7864f10cfb9e7813b108fb9f7867f14cfb8f78fbde791a8377faf
e7b1b8278ebce78008217fafe7cf18e1813b108fa9f7856f20cfa9d7813b218fa9e7845f23bfb8d78ebbf780a9478fcf
d7b0b8278ebbd68008218eb9e78f18d17136211fb6f7554f31afaff6b13f31bfafe7b56f44afafd7adafd6a19f56cfaf
d6b0b8368eabe68008228eb9d68f18d1823b328fa9e6812f22bfa9c6813a328ebbd78558348fcac78fbcd680a9367
]]):gsub("%s", "")

function resonance.load(store)
    for _, track in ipairs(store.music) do
        if track.name == "Megalovania" and track.path:match("00%-megalovania%.ogg$") then
            local length = rl.get_music_time_length and rl.get_music_time_length(track.stream)
            track.hasEnvelope = not length or math.abs(length - 68.1544) < 0.05
        end
    end
end

function resonance.levels(audio)
    local track = audio and audio.music[audio.active_music]
    if not track or audio.muted or not track.hasEnvelope then
        return 0, 0, 0
    end
    local pos = (rl.get_music_time_played(track.stream) * 15) % (#envelope / 3)
    local index = 3 * math.floor(pos)
    local nextIndex = (index + 3) % #envelope
    local blend = ui.ease(pos % 1)
    local function band(offset)
        local a, b = index + offset, nextIndex + offset
        return ui.mix(tonumber(envelope:sub(a, a), 16), tonumber(envelope:sub(b, b), 16), blend) / 15
    end
    return band(1), band(2), band(3)
end

-- Paired curls framing the braid.
local function ornament(side)
    local x = 800 + side * 251
    for _, sign in ipairs({ -1, 1 }) do
        local px, py = x, 685
        for i = 1, 18 do
            local t = i * 0.32
            local r = 9 - i * 0.34
            local nx = x + side * (13 - r * math.cos(t) + 2 * math.sin(t))
            local ny = 685 + sign * (7 + r * math.sin(t))
            ui.line(px, py, nx, ny, 0xffc880cf, 1.8)
            px, py = nx, ny
        end
    end
    ui.star(x + side * 31, 685, 5, ui.gold)
end

function resonance.draw(s)
    local bass, mid, high = resonance.levels(s.assets.audio)
    local t = s.time
    local y = 685
    local prevA, prevB
    for i = -63, 63 do
        local u = i / 63
        local x = 800 + 4 * i
        local taper = 1 - u * u
        local sway = (4 + 8 * mid) * math.sin(5 * u - 1.9 * t)
        local twist = (10 + 16 * bass + 5 * mid) * math.sin(10 * u + 2.4 * t)
        local a = y + taper * (sway + twist)
        local b = y + taper * (sway - twist * 0.84)
        if prevA then
            ui.line(x - 4, prevB, x, b, 0x4feada22, 7)
            ui.line(x - 4, prevB, x, b, 0x86fff2ed, 2)
            ui.line(x - 4, prevA, x, a, 0xffac4729, 9)
            ui.line(x - 4, prevA, x, a, 0xffd18aff, 2.5)
        end
        if i % 2 == 0 then
            local f = 0.5 + 0.46 * math.sin(0.42 * i - t * 3)
            ui.dot(x, ui.mix(a, b, f), 1.1 + high * taper, 0xffebc3af)
        end
        if i % 9 == 0 and math.abs(i) < 63 then
            local py = i % 18 == 0 and a or b
            local r = 1.5 + high * taper * 1.8
            ui.dot(x, py, r + 3, 0xffdf8f35)
            ui.dot(x, py, r, ui.paper)
        end
        prevA, prevB = a, b
    end
    ornament(-1)
    ornament(1)
end

return resonance
