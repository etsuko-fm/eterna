ID_HPF_WET              = "hpf_mix"
ID_HPF_TYPE             = "hpf_type"
ID_HPF_LFO_ENABLED      = "hpf_lfo"
ID_HPF_LFO_SHAPE        = "hpf_lfo_shape"
ID_HPF_FREQ_MOD         = "hpf_freq_mod"
ID_HPF_BASE_FREQ        = "hpf_freq"
ID_HPF_LFO_RATE         = "hpf_lfo_rate"
ID_HPF_LFO_RANGE        = "hpf_lfo_range"
ID_HPF_CTRL_MODE        = "hpf_ctrl_mode"

HPF_LFO_SHAPES          = { "sine", "up", "down", "random" }

-- multiplies with cutoff value
controlspec_hpf_freq_mod    = controlspec.def {
    min = 0,
    max = 2,
    warp = 'lin',
    step = 0.001,
    default = 1,
    quantum = 0.005,
    wrap = false
}

params:add_separator("HPF", "HPF")
params:add_option(ID_HPF_WET, "dry/wet", DRY_WET_TYPES, 1)
params:add_control(ID_HPF_BASE_FREQ, "frequency", controlspec_filter_freq)

params:add_binary(ID_HPF_LFO_ENABLED, "LFO enabled", "toggle")
params:hide(ID_HPF_LFO_ENABLED) -- from v1.0.1 this is controlled by ID_HPF_LFO_RANGE > 0

params:add_control(ID_HPF_LFO_RANGE, "LFO range", controlspec_lfo_range)
params:add_option(ID_HPF_LFO_SHAPE, "LFO shape", HPF_LFO_SHAPES, 1)
params:add_option(ID_HPF_LFO_RATE, "LFO rate", lfo_util.lfo_period_labels, 7)

params:add_control(ID_HPF_FREQ_MOD, "frequency_mod", controlspec_hpf_freq_mod)
params:hide(ID_HPF_FREQ_MOD) -- to be modified by lfo only

params:add_option(ID_HPF_CTRL_MODE, "control mode", FILTER_CTRL_MODES, 1)
params:hide(ID_HPF_CTRL_MODE) -- UI only
