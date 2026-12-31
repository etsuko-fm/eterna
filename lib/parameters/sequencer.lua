-- Params for the sequencer and control pages

-- some values to seed the perlin noise
local primes = {
    1, 5, 7, 11, 13, 17, 19, 23, 29,
    31, 37, 41, 43, 47
}

controlspec_perlin = controlspec.def {
    min = 0,
    max = 50,
    warp = 'lin',
    step = 1 / 1000,
    default = primes[math.floor(math.random(1, #primes))],
    quantum = 1 / 1000,
    wrap = true
}

controlspec_perlin_density = controlspec.def {
    min = 0,
    max = 1,
    warp = 'lin',
    step = .001,
    default = 0.1,
    quantum = .01,
    wrap = false
}

controlspec_step_start = controlspec.def {
    min = 1,
    max = 16,
    warp = 'lin',
    step = 1,
    default = 1,
    quantum = 1 / 16,
    wrap = false
}

controlspec_num_steps = controlspec.def {
    min = 1,
    max = 16,
    warp = 'lin',
    step = 1,
    default = 16,
    quantum = 1 / 16,
    wrap = false
}

controlspec_vel_center = controlspec.def {
    min = 0.01,
    max = 1,
    warp = 'lin',
    step = 0.01,
    default = 0.5,
    quantum = 0.01,
    wrap = false
}

controlspec_vel_spread = controlspec.def {
    min = 0,
    max = 1,
    warp = 'lin',
    step = 0.01,
    default = 0.25,
    quantum = 0.01,
    wrap = false
}

ID_SEQ_SPEED = "seq_step_size"
ID_SEQ_PERLIN_MODIFIED = "seq_perlin_modified"
ID_SEQ_PERLIN_X = "seq_seed"
ID_SEQ_PERLIN_Y = "seq_seed"
ID_SEQ_PERLIN_Z = "seq_perlin_z"
ID_SEQ_VEL_CENTER = "seq_vel_center"
ID_SEQ_VEL_SPREAD = "seq_vel_spread"
ID_SEQ_DENSITY = "seq_density"
ID_SEQ_STYLE = "seq_style"
ID_SEQ_BPM = "seq_bpm"
ID_SEQ_NUM_STEPS = "seq_loop_steps"
ID_SEQ_STEP_START = "seq_loop_start"
-- 2D table that contains param IDs for all sequencer steps
STEPS = {}
ID_SEQ_MODE = "seq_mode"
MODE_PERLIN = "PERLIN"
MODE_VELOCITY = "VELO"
MODE_LOOP = "LOOP"
SEQUENCER_MODES = { MODE_PERLIN, MODE_VELOCITY, MODE_LOOP }
NUM_VOICES = 6
NUM_STEPS = 16 -- TODO: actually MAX_STEPS

params:add_separator("SEQUENCER", "SEQUENCER")
params:add_control(ID_SEQ_PERLIN_X, "seed", controlspec_perlin)
params:add_control(ID_SEQ_DENSITY, "density", controlspec_perlin_density)
params:add_option(ID_SEQ_SPEED, "step size", sequence_util.sequence_speeds, 2)
params:add_number("seq_perlin_y", "perlin y", 0, 25, 10, nil, true)
params:add_number("seq_perlin_z", "perlin z", 0, 100, nil, true)
params:add_control(ID_SEQ_STEP_START, "loop start", controlspec_step_start)
params:add_control(ID_SEQ_NUM_STEPS, "loop num steps", controlspec_num_steps)
params:add_control(ID_SEQ_VEL_CENTER, "vel center", controlspec_vel_center)
params:add_control(ID_SEQ_VEL_SPREAD, "vel spread", controlspec_vel_spread)

params:add_number(ID_SEQ_BPM, "bpm", 1, 300)
params:add_option(ID_SEQ_MODE, "source", SEQUENCER_MODES, 1)
params:add_binary(ID_SEQ_PERLIN_MODIFIED, "perlin modified", "toggle", 0)

-- managed by script
params:hide(ID_SEQ_PERLIN_MODIFIED)
params:hide("seq_perlin_y")
params:hide("seq_perlin_z")
params:hide(ID_SEQ_BPM)
params:hide(ID_SEQ_MODE)

-- add 6x16 params for sequence step status (for perlin noise only)
for track = 1, NUM_VOICES do
    STEPS[track] = {}
    for step = 1, NUM_STEPS do
        STEPS[track][step] = "seq_step_" .. track .. "_" .. step
        -- number reflects velocity (0 to 1, 0 means step is off)
        params:add_number(STEPS[track][step], STEPS[track][step], 0, 1, 0)
        -- Hide from params menu, user can change values with UI/encoders instead
        params:hide(STEPS[track][step])
    end
end
