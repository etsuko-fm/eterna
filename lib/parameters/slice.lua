controlspec_num_slices = controlspec.def {
    min = 1,
    max = 32,
    warp = 'lin',
    step = 1,
    default = 16,
    quantum = 1 / 32,
    wrap = false
}

controlspec_slice_start = controlspec.def {
    min = 1,
    max = 32,
    warp = 'lin',
    step = 1,
    default = 1,
    quantum = 1 / 32,
    wrap = true
}

ID_SAMPLER_NUM_SLICES = "slice_count"
ID_SAMPLER_SLICE_START = "slice_start"
ID_SLICE_LFO_ENABLED = "slice_lfo_on"
ID_SLICE_LFO_SHAPE = "slice_lfo_shape"
ID_SLICE_LFO_RATE = "slice_lfo_rate"
SLICE_START_LFO_SHAPES = { "up", "down", "random" }

ID_SAMPLER_SECTIONS = {}

function get_slice_start_param_id(voice)
    return "slice_" .. voice .. "_start"
end

function get_slice_end_param_id(voice)
    return "slice_" .. voice .. "_end"
end

for voice = 1, 6 do
    ID_SAMPLER_SECTIONS[voice] = {
        loop_start = get_slice_start_param_id(voice),
        loop_end = get_slice_end_param_id(voice),
    }
end

params:add_separator("SAMPLE_SLICES", "SLICES")
params:add_binary(ID_SLICE_LFO_ENABLED, "LFO enabeld", "toggle")
params:add_option(ID_SLICE_LFO_SHAPE, "LFO shape", SLICE_START_LFO_SHAPES)
params:add_option(ID_SLICE_LFO_RATE, "LFO rate", lfo_util.lfo_period_labels, 6)
params:add_control(ID_SAMPLER_NUM_SLICES, "slices", controlspec_num_slices)
params:add_control(ID_SAMPLER_SLICE_START, "start", controlspec_slice_start)

for voice = 1, 6 do
    -- ranges per voice; each voice plays 1 slice
    params:add_number(ID_SAMPLER_SECTIONS[voice].loop_start, ID_SAMPLER_SECTIONS[voice].loop_start, 0)
    params:add_number(ID_SAMPLER_SECTIONS[voice].loop_end, ID_SAMPLER_SECTIONS[voice].loop_end, 0)
    params:hide(ID_SAMPLER_SECTIONS[voice].loop_start)
    params:hide(ID_SAMPLER_SECTIONS[voice].loop_end)
end
