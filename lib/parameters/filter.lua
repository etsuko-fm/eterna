-- Definitions shared by the lpf and hpf params; include before those

-- this exists next to the engine freq, but allows a base frequency to change,
-- while the engine freq is being modulated by the lfo
controlspec_filter_freq = controlspec.def {
    min = 20,
    max = 20000,
    warp = 'exp',
    step = 0.01,
    default = 1000,
    units = 'Hz',
    quantum = 0.005,
    wrap = false
}

-- sets range of filter lfo
controlspec_lfo_range   = controlspec.def {
    min = 0,
    max = 10,
    warp = 'lin',
    step = 0.01,
    default = 0,
    quantum = 0.01,
    wrap = false
}

MIX_DRY                 = "DRY"
MIX_PARALLEL            = "50%"
MIX_WET                 = "WET"
DRY_WET_TYPES           = { MIX_DRY, MIX_PARALLEL, MIX_WET }

CTRL_MODE_FILTER        = "FILTER"
CTRL_MODE_LFO           = "LFO"
FILTER_CTRL_MODES       = { CTRL_MODE_FILTER, CTRL_MODE_LFO }
