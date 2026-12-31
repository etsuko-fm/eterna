local luaunit = require 'test.luaunit'

TestLiveInput = {}

local TICKS_PER_BEAT = 8
local original_engine_lib
local original_get_beat_sec
local beat_sec

function TestLiveInput:setUp()
    -- a fresh instance, so the one used by the script is not affected
    self.live = include(from_root("lib/live_input"))
    self.synced = {}
    self.lengths = {}
    beat_sec = 0.5
    original_engine_lib = engine_lib
    original_get_beat_sec = clock.get_beat_sec
    clock.get_beat_sec = function() return beat_sec end
    engine_lib = {
        live_max_length = 64,
        live_channels = function() end,
        live_freeze = function() end,
        live_length = function(v) table.insert(self.lengths, v) end,
        live_sync = function(v) table.insert(self.synced, v) end,
    }
end

function TestLiveInput:tearDown()
    engine_lib = original_engine_lib
    clock.get_beat_sec = original_get_beat_sec
end

local function tick(live, n)
    for _ = 1, n do live.on_tick(TICKS_PER_BEAT) end
end

function TestLiveInput:test_fit_beats()
    luaunit.assertEquals(self.live.fit_beats(2, 0.5, 64), 8)
    -- 8 bars at 20bpm take 96 seconds, so only 4 bars fit
    luaunit.assertEquals(self.live.fit_beats(8, 3, 64), 16)
end

function TestLiveInput:test_cycle_position()
    luaunit.assertEquals(self.live.cycle_position(0, TICKS_PER_BEAT, 4), 0)
    luaunit.assertEquals(self.live.cycle_position(8, TICKS_PER_BEAT, 4), 0.25)
    luaunit.assertEquals(self.live.cycle_position(32, TICKS_PER_BEAT, 4), 0)
end

function TestLiveInput:test_sync_once_per_cycle()
    self.live.set_channels(2)
    self.live.on_transport_start()
    tick(self.live, 65)
    luaunit.assertEquals(self.synced, { 0, 0, 0 })
    luaunit.assertEquals(self.lengths, { 2 })
end

function TestLiveInput:test_no_sync_when_disabled()
    self.live.on_transport_start()
    tick(self.live, 65)
    luaunit.assertEquals(self.synced, {})
end

function TestLiveInput:test_realign_when_enabled_halfway_cycle()
    self.live.on_transport_start()
    tick(self.live, 16)
    self.live.set_channels(2)
    tick(self.live, 2)
    luaunit.assertEquals(self.synced, { 1 })
end

function TestLiveInput:test_no_realign_when_changing_channels()
    self.live.set_channels(1)
    self.live.on_transport_start()
    tick(self.live, 16)
    self.live.set_channels(2)
    tick(self.live, 2)
    luaunit.assertEquals(self.synced, { 0 })
end

function TestLiveInput:test_length_follows_tempo()
    self.live.set_channels(2)
    self.live.on_transport_start()
    tick(self.live, 32)
    beat_sec = 0.25
    tick(self.live, 1)
    luaunit.assertEquals(self.lengths, { 2, 1 })
end

function TestLiveInput:test_frozen_length_is_fixed()
    self.live.set_channels(2)
    self.live.set_frozen(true)
    beat_sec = 0.25
    self.live.set_bars(4)
    luaunit.assertEquals(self.lengths, { 2 })
    self.live.set_frozen(false)
    luaunit.assertEquals(self.lengths, { 2, 4 })
end

return TestLiveInput
