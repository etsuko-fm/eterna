-- Sigma (σ in normal distribution)
LEVELS_SIGMA_MIN                    = 0.3
LEVELS_SIGMA_MAX                    = 15
LEVELS_LFO_SHAPES                   = { "up", "down", "random" }

controlspec_pos                     = controlspec.def {
    min = 0,
    max = 1,
    warp = 'lin',
    step = 1 / 180,
    default = 0.42,
    quantum = 1 / 180,
    wrap = true
}

-- Amp maps the arbitrary sigma range from 0 to 1
controlspec_amp                     = controlspec.def {
    min = 0,
    max = 1,
    warp = 'lin',
    step = 0.01,
    default = 0.45,
    quantum = 0.01,
    wrap = false
}

ID_LEVELS_LFO_ENABLED               = "level_lfo_on"
ID_LEVELS_LFO_SHAPE                 = "level_lfo_shape"
ID_LEVELS_LFO_RATE                  = "level_lfo_rate"
ID_LEVELS_POS                       = "level_pos"
ID_LEVELS_AMP                       = "level_amp"

local LEVELS_LFO_DEFAULT_RATE_INDEX = 20

params:add_separator("VOICE_LEVELS", "LEVELS")
params:add_binary(ID_LEVELS_LFO_ENABLED, "LFO enabled", "toggle")
params:add_option(ID_LEVELS_LFO_SHAPE, "LFO shape", LEVELS_LFO_SHAPES)
params:add_option(ID_LEVELS_LFO_RATE, "LFO rate", lfo_util.lfo_period_labels, LEVELS_LFO_DEFAULT_RATE_INDEX)
params:add_control(ID_LEVELS_POS, "position", controlspec_pos)
params:add_control(ID_LEVELS_AMP, "amp", controlspec_amp)
