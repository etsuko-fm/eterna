controlspec_pan_twist               = controlspec.def {
    min = 0,
    max = 1,
    warp = 'lin',
    step = 0.005,
    default = 0.0,
    quantum = 0.005,
    wrap = true
}

controlspec_pan_spread              = controlspec.def {
    min = 0,
    max = 1,
    warp = 'lin',
    step = 0.01,
    default = 1,
    quantum = 0.01,
    wrap = false
}

ID_PANNING_LFO_ENABLED              = "pan_lfo_on"
ID_PANNING_LFO_SHAPE                = "pan_lfo_shape"
ID_PANNING_LFO_RATE                 = "pan_lfo_rate"
ID_PANNING_TWIST                    = "pan_twist"
ID_PANNING_SPREAD                   = "pan_spread"
PANNING_LFO_SHAPES                  = { "up", "down", "random" }
DEFAULT_PANNING_LFO_RATE_IDX        = 16

params:add_separator("PANNING", "PANNING")
params:add_binary(ID_PANNING_LFO_ENABLED, "LFO enabled", "toggle")
params:add_option(ID_PANNING_LFO_SHAPE, "LFO shape", PANNING_LFO_SHAPES)
params:add_option(ID_PANNING_LFO_RATE, "LFO rate", lfo_util.lfo_period_labels, DEFAULT_PANNING_LFO_RATE_IDX)
params:add_control(ID_PANNING_TWIST, "twist", controlspec_pan_twist)
params:add_control(ID_PANNING_SPREAD, "spread", controlspec_pan_spread)
