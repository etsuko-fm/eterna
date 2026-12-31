function get_voice_direction_id(voice)
    -- 1 <= voice <= 6
    -- get playback direction param ID for voice; also used for other pages, hence global
    return "rate_" .. voice .. "_direction"
end

controlspec_rates_center = controlspec.def {
    min = -2,
    max = 2,
    warp = 'lin',
    step = 1,
    default = 0,
    quantum = 1 / 4,
    wrap = false
}

controlspec_rates_spread = controlspec.def {
    min = -2,
    max = 2,
    warp = 'lin',
    step = 1,
    default = 0,
    quantum = 1 / 4,
    wrap = false
}

ID_RATES_DIRECTION = "rate_direction"
ID_RATES_RANGE = "rate_range"
ID_RATES_CENTER = "rate_center"
ID_RATES_SPREAD = "rate_spread"

FWD = "FWD"
REV = "REV"
FWD_REV = "BI"
PLAYBACK_TABLE = { FWD, REV, FWD_REV }

THREE_OCTAVES = "3 OCT"
FIVE_OCTAVES = "5 OCT"
RANGE_TABLE = { THREE_OCTAVES, FIVE_OCTAVES }
RANGE_DEFAULT = 2 -- 5 octaves by default

params:add_separator("PLAYBACK_RATES", "PLAYBACK RATES")
params:add_option(ID_RATES_RANGE, 'range', RANGE_TABLE, RANGE_DEFAULT)
params:add_control(ID_RATES_CENTER, "center", controlspec_rates_center)
params:add_control(ID_RATES_SPREAD, "spread", controlspec_rates_spread)
params:add_option(ID_RATES_DIRECTION, "direction", PLAYBACK_TABLE, 1)

for voice = 1, 6 do
    -- add params for playback direction per voice
    local param_id = get_voice_direction_id(voice)
    params:add_option(param_id, param_id, PLAYBACK_TABLE, 1)
    params:hide(param_id)
end
