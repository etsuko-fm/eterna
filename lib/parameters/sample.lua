ID_SAMPLER_AUDIO_FILE = "sample_file"
ID_SAMPLER_DRIVE = "sample_drive"
controlspec_sample_drive = engine_lib.params.voices.specs["voice_drive"]

params:add_file(ID_SAMPLER_AUDIO_FILE, 'sample', nil)
params:add_control(ID_SAMPLER_DRIVE, "drive", controlspec_sample_drive)
