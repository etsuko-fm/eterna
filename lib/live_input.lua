-- Keeps the live input buffer in sync with the clock and sequencer.
-- The buffer length is defined in bars; the write head is realigned at the start of each cycle.
local live_input = {}

local BEATS_PER_BAR = 4
local TEMPO_POLL_TIME = 0.25    -- seconds, for following tempo when sequencer is stopped
local TEMPO_TOLERANCE = 0.002   -- ignore smaller tempo changes, like jitter of midi clock

live_input.enabled = false
live_input.frozen = false
live_input.length = nil         -- buffer length in seconds
live_input.on_length = function(length) end -- called when buffer length changes

local bars = 1                  -- requested number of bars
local cycle_beats = nil         -- buffer length in beats
local ticks_elapsed = 0         -- number of sequencer ticks since transport start
local needs_realign = false     -- if true, move write head to match sequencer on next tick

function live_input.fit_beats(num_bars, beat_sec, max_length)
    -- returns buffer length in beats; halved until it fits the maximum length, for really slow tempos
    local beats = num_bars * BEATS_PER_BAR
    while beats * beat_sec > max_length do
        beats = beats / 2
    end
    return beats
end

function live_input.cycle_position(ticks, ticks_per_beat, beats)
    -- returns position in the buffer (0 <= position < 1) after a number of ticks
    local ticks_per_cycle = beats * ticks_per_beat
    return (ticks % ticks_per_cycle) / ticks_per_cycle
end

local function update_length()
    if live_input.frozen and live_input.length then return false end

    local beat_sec = clock.get_beat_sec()
    local beats = live_input.fit_beats(bars, beat_sec, engine_lib.live_max_length)
    local length = beats * beat_sec
    local current_length = live_input.length

    -- check if length changed
    if current_length and beats == cycle_beats and math.abs(length - current_length) <= current_length * TEMPO_TOLERANCE then
        return false
    end
    print("Live buffer length: " .. length)

    cycle_beats = beats
    live_input.length = length
    engine_lib.live_length(length)
    live_input.on_length(length)
    return true
end

function live_input.set_bars(v)
    bars = v
    if update_length() then needs_realign = true end
end

function live_input.set_channels(n)
    -- 0 = disabled, 1 = mono, 2 = stereo
    local was_enabled = live_input.enabled
    live_input.enabled = n > 0
    update_length()
    -- write head doesn't move while disabled; it can continue when switching between mono and stereo
    if not was_enabled then needs_realign = true end
    engine_lib.live_channels(n)
end

function live_input.set_frozen(v)
    live_input.frozen = v
    -- apply changes in tempo and number of bars that were made while frozen
    if not v and update_length() then needs_realign = true end
    engine_lib.live_freeze(v)
end

function live_input.on_transport_start()
    ticks_elapsed = 0
end

function live_input.on_tick(ticks_per_beat)
    -- call on each sequencer tick
    if live_input.enabled then
        if ticks_elapsed % (BEATS_PER_BAR * ticks_per_beat) == 0 and update_length() then
            needs_realign = true
        end
        local position = live_input.cycle_position(ticks_elapsed, ticks_per_beat, cycle_beats)
        if needs_realign or position == 0 then
            engine_lib.live_sync(position * live_input.length)
            needs_realign = false
        end
    end
    ticks_elapsed = ticks_elapsed + 1
end

function live_input.init(is_running)
    -- is_running: function that returns whether the sequencer is running
    clock.run(function()
        while true do
            clock.sleep(TEMPO_POLL_TIME)
            if live_input.enabled and not is_running() then update_length() end
        end
    end)
end

return live_input
