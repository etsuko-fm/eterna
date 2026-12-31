ID_MASTER_MONO_FREQ     = "bass_mono"
ID_MASTER_COMP_AMOUNT   = "comp_amount"

BASS_MONO_FREQS_STR     = { "OFF", "50Hz", "100Hz", "200Hz", "FULL" }
BASS_MONO_FREQS_INT     = { 20, 50, 100, 200, 20000 }

-- cycling FWD+REV here because the gain difference is large otherwise
COMP_AMOUNTS            = { "OFF", "SOFT", "MEDIUM", "HARD", "MEDIUM", "SOFT" }

params:add_separator("MASTER", "MASTER")
params:add_option(ID_MASTER_MONO_FREQ, "bass mono freq", BASS_MONO_FREQS_STR, 1)
params:add_option(ID_MASTER_COMP_AMOUNT, "compressor amount", COMP_AMOUNTS, 2)
