-- Backwards compatibility for psets and midi maps that contain previous param ids.

-- Ids used up to v1.0.2, mapped to the params that replaced them in v1.1.0.
local LEGACY_IDS = {
    ["eterna_sampler_sample_path"]          = ID_SAMPLER_AUDIO_FILE,
    ["eterna_sampler_drive"]                = ID_SAMPLER_DRIVE,
    ["eterna_sampler_num_slices"]           = ID_SAMPLER_NUM_SLICES,
    ["eterna_sampler_start_slice"]          = ID_SAMPLER_SLICE_START,
    ["eterna_sampler_slice_lfo_enabled"]    = ID_SLICE_LFO_ENABLED,
    ["eterna_sampler_slice_lfo_shape"]      = ID_SLICE_LFO_SHAPE,
    ["eterna_sampler_slice_lfo_rate"]       = ID_SLICE_LFO_RATE,
    ["eterna_sequencer_step_size"]          = ID_SEQ_SPEED,
    ["eterna_sequencer_perlin_x"]           = ID_SEQ_PERLIN_X,
    ["eterna_sequencer_velocity_center"]    = ID_SEQ_VEL_CENTER,
    ["eterna_sequencer_velocity_spread"]    = ID_SEQ_VEL_SPREAD,
    ["eterna_sequencer_density"]            = ID_SEQ_DENSITY,
    ["eterna_sequencer_num_steps"]          = ID_SEQ_NUM_STEPS,
    ["eterna_sequencer_step_start"]         = ID_SEQ_STEP_START,
    ["eterna_sampler_env_velocity_mod"]     = ID_ENVELOPES_MOD,
    ["eterna_sampler_env_time"]             = ID_ENVELOPES_TIME,
    ["eterna_sampler_env_curve"]            = ID_ENVELOPES_CURVE,
    ["eterna_sampler_env_shape"]            = ID_ENVELOPES_SHAPE,
    ["eterna_sampler_rates_direction"]      = ID_RATES_DIRECTION,
    ["eterna_sampler_rates_range"]          = ID_RATES_RANGE,
    ["eterna_sampler_rates_center"]         = ID_RATES_CENTER,
    ["eterna_sampler_rates_spread"]         = ID_RATES_SPREAD,
    ["eterna_processor_levels_lfo_enabled"] = ID_LEVELS_LFO_ENABLED,
    ["eterna_processor_levels_lfo_shape"]   = ID_LEVELS_LFO_SHAPE,
    ["eterna_processor_levels_lfo_rate"]    = ID_LEVELS_LFO_RATE,
    ["eterna_processor_levels_pos"]         = ID_LEVELS_POS,
    ["eterna_processor_levels_amp"]         = ID_LEVELS_AMP,
    ["eterna_sampler_panning_lfo_enabled"]  = ID_PANNING_LFO_ENABLED,
    ["eterna_sampler_panning_lfo_shape"]    = ID_PANNING_LFO_SHAPE,
    ["eterna_sampler_panning_lfo_rate"]     = ID_PANNING_LFO_RATE,
    ["eterna_sampler_panning_twist"]        = ID_PANNING_TWIST,
    ["eterna_sampler_panning_spread"]       = ID_PANNING_SPREAD,
    ["eterna_processor_lpf_wet"]            = ID_LPF_WET,
    ["eterna_processor_lpf_lfo_shape"]      = ID_LPF_LFO_SHAPE,
    ["eterna_processor_lpf_freq"]           = ID_LPF_BASE_FREQ,
    ["eterna_processor_lpf_lfo_rate"]       = ID_LPF_LFO_RATE,
    ["eterna_processor_lpf_lfo_range"]      = ID_LPF_LFO_RANGE,
    ["eterna_processor_hpf_wet"]            = ID_HPF_WET,
    ["eterna_processor_hpf_lfo_shape"]      = ID_HPF_LFO_SHAPE,
    ["eterna_processor_hpf_freq"]           = ID_HPF_BASE_FREQ,
    ["eterna_processor_hpf_lfo_rate"]       = ID_HPF_LFO_RATE,
    ["eterna_processor_hpf_lfo_range"]      = ID_HPF_LFO_RANGE,
    ["eterna_processor_echo_style"]         = ID_ECHO_STYLE,
    ["eterna_processor_echo_time"]          = ID_ECHO_TIME,
    ["eterna_processor_echo_wet"]           = ID_ECHO_WET,
    ["eterna_processor_echo_feedback"]      = ID_ECHO_FEEDBACK,
    ["eterna_master_bass_mono_freq"]        = ID_MASTER_MONO_FREQ,
    ["eterna_master_comp_amount"]           = ID_MASTER_COMP_AMOUNT,
    -- hidden params
    ["eterna_sequencer_perlin_modified"]    = ID_SEQ_PERLIN_MODIFIED,
    ["eterna_sequencer_perlin_y"]           = "seq_perlin_y",
    ["eterna_sequencer_perlin_z"]           = ID_SEQ_PERLIN_Z,
    ["eterna_sequencer_bpm"]                = ID_SEQ_BPM,
    ["eterna_sequencer_mode"]               = ID_SEQ_MODE,
    ["eterna_processor_lpf_lfo"]            = ID_LPF_LFO_ENABLED,
    ["eterna_processor_lpf_freq_mod"]       = ID_LPF_FREQ_MOD,
    ["eterna_processor_lpf_ctrl_mode"]      = ID_LPF_CTRL_MODE,
    ["eterna_processor_hpf_lfo"]            = ID_HPF_LFO_ENABLED,
    ["eterna_processor_hpf_freq_mod"]       = ID_HPF_FREQ_MOD,
    ["eterna_processor_hpf_ctrl_mode"]      = ID_HPF_CTRL_MODE,
}

for voice = 1, 6 do
    LEGACY_IDS["eterna_sampler_slices_" .. voice .. "_start"] = get_slice_start_param_id(voice)
    LEGACY_IDS["eterna_sampler_slices_" .. voice .. "_end"] = get_slice_end_param_id(voice)
    LEGACY_IDS["eterna_sampler_rates_voice_" .. voice .. "_direction"] = get_voice_direction_id(voice)
    for step = 1, 16 do
        LEGACY_IDS["eterna_sequencer_step_" .. voice .. "_" .. step] = STEPS[voice][step]
    end
end

-- Let legacy ids in psets resolve to the renamed params
for legacy_id, id in pairs(LEGACY_IDS) do
    params.lookup[legacy_id] = params.lookup[id]
end

local function migrate_midi_map()
    -- Moves midi mappings stored under legacy ids to the current ids.
    -- Call from init(): norns has read the .pmap file by then.
    local data = norns.pmap.data
    for legacy_id, id in pairs(LEGACY_IDS) do
        if data[legacy_id] then
            data[id] = data[id] or data[legacy_id]
            data[legacy_id] = nil
        end
    end
    norns.pmap.refresh()
end

return {
    migrate_midi_map = migrate_midi_map,
}
