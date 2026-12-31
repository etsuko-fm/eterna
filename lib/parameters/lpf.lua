ID_LPF_WET                          = "lpf_mix"
ID_LPF_TYPE                         = "lpf_type"
ID_LPF_LFO_ENABLED                  = "lpf_lfo"
ID_LPF_LFO_SHAPE                    = "lpf_lfo_shape"
ID_LPF_BASE_FREQ                    = "lpf_freq"
ID_LPF_FREQ_MOD                     = "lpf_freq_mod"
ID_LPF_LFO_RATE                     = "lpf_lfo_rate"
ID_LPF_LFO_RANGE                    = "lpf_lfo_range"
ID_LPF_CTRL_MODE                    = "lpf_ctrl_mode"

LPF_LFO_SHAPES          = { "sine", "up", "down", "random" }

-- multiplies with cutoff value
controlspec_lpf_freq_mod    = controlspec.def {
    min = 0,
    max = 2,
    warp = 'lin',
    step = 0.001,
    default = 1,
    quantum = 0.005,
    wrap = false
}

params:add_separator("LPF", "LPF")
params:add_option(ID_LPF_WET, "dry/wet", DRY_WET_TYPES, 1)
params:add_control(ID_LPF_BASE_FREQ, "frequency", controlspec_filter_freq)

params:add_binary(ID_LPF_LFO_ENABLED, "LFO enabled", "toggle")
params:hide(ID_LPF_LFO_ENABLED) -- from v1.0.1 this is controlled by ID_LPF_LFO_RANGE > 0

params:add_control(ID_LPF_LFO_RANGE, "LFO range", controlspec_lfo_range)
params:add_option(ID_LPF_LFO_SHAPE, "LFO shape", LPF_LFO_SHAPES, 1)
params:add_option(ID_LPF_LFO_RATE, "LFO rate", lfo_util.lfo_period_labels, 7)

params:add_control(ID_LPF_FREQ_MOD, "freq mod", controlspec_lpf_freq_mod)
params:hide(ID_LPF_FREQ_MOD) -- to be modified by lfo only

params:add_option(ID_LPF_CTRL_MODE, "control mode", FILTER_CTRL_MODES, 1)
params:hide(ID_LPF_CTRL_MODE) -- UI only
