ID_SAMPLER_AUDIO_FILE = "sample_file"
ID_SAMPLER_DRIVE = "sample_drive"
ID_SAMPLER_SOURCE = "sample_source"
ID_LIVE_FREEZE = "live_freeze"
ID_LIVE_LENGTH = "live_length"

SOURCE_FILE = "FILE"
SOURCE_LIVE_MONO = "LIVE M"
SOURCE_LIVE_STEREO = "LIVE S"
SAMPLE_SOURCES = { SOURCE_FILE, SOURCE_LIVE_MONO, SOURCE_LIVE_STEREO }

LIVE_LENGTHS = { 1, 2, 4, 8 } -- in bars
local live_length_labels = { "1 BAR", "2 BAR", "4 BAR", "8 BAR" }

controlspec_sample_drive = engine_lib.params.voices.specs["voice_drive"]

params:add_option(ID_SAMPLER_SOURCE, "source", SAMPLE_SOURCES, 1)
params:add_file(ID_SAMPLER_AUDIO_FILE, 'sample', nil)
params:add_control(ID_SAMPLER_DRIVE, "drive", controlspec_sample_drive)

params:add_binary(ID_LIVE_FREEZE, "live freeze", "toggle", 0)
params:set_save(ID_LIVE_FREEZE, false) -- frozen audio is not saved either
params:add_option(ID_LIVE_LENGTH, "live length", live_length_labels, 1)
