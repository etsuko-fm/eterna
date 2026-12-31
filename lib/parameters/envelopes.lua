ID_ENVELOPES_MOD = "env_mod"
ID_ENVELOPES_TIME = "env_time"
ID_ENVELOPES_CURVE = "env_curve"
ID_ENVELOPES_SHAPE = "env_shape"

ENVELOPE_CURVES = { -3, 0, 3 }
ENVELOPE_NAMES = { "NEG", "LIN", "POS" }
ENVELOPE_MOD_OPTIONS = { "OFF", "TIME", "LPG" }

controlspec_env_time = controlspec.def {
    min = 0.0015,
    max = 5,
    warp = 'exp',
    step = 0.002,
    default = 0.5,
    quantum = 0.005,
    wrap = false
}

controlspec_env_shape = controlspec.def {
    min = 0,
    max = 1,
    warp = 'lin',
    step = 0.001,
    default = 0.25,
    quantum = 0.01,
    wrap = false
}

controlspec_env_filter = controlspec.def {
    min = 50,
    max = 20000,
    warp = 'exp',
    step = 0.01,
    default = 20000,
    quantum = 0.001,
    wrap = false
}

params:add_separator("ENVELOPE", "ENVELOPE")
params:add_option(ID_ENVELOPES_MOD, "mod", ENVELOPE_MOD_OPTIONS, 2)
params:add_control(ID_ENVELOPES_TIME, "time", controlspec_env_time)
params:add_control(ID_ENVELOPES_SHAPE, "shape", controlspec_env_shape)
params:add_option(ID_ENVELOPES_CURVE, "curve", ENVELOPE_NAMES)
