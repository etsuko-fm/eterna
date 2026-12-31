ID_ECHO_STYLE           = "echo_style"
ID_ECHO_TIME            = "echo_time"
ID_ECHO_WET             = "echo_mix"
ID_ECHO_FEEDBACK        = "echo_feedback"

-- TODO: zip so time/name is defined together
ECHO_TIME_AMOUNTS       = { 0.0625, 0.125, 0.1875, 0.25, 0.3125, 0.375, 0.5, 0.625, 0.75 }
ECHO_TIME_NAMES         = { "1/64", "1/32", "1/32D", "1/16", "5/64", "1/16D", "1/8", "5/32", "1/8D" }

params:add_separator("ECHO", "ECHO")
params:add_option(ID_ECHO_STYLE, "style", engine_lib.echo_styles, engine_lib.params.options.echo_style.default)
params:add_option(ID_ECHO_TIME, "time", ECHO_TIME_NAMES, 4)
params:add_control(ID_ECHO_FEEDBACK, "feedback", engine_lib.params.specs.echo_feedback)
params:add_control(ID_ECHO_WET, "mix", engine_lib.params.specs.echo_wet)
