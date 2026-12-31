local SampleGraphic = include(from_root("lib/graphics/SampleGraphic"))

local page_name = "SAMPLE"
local fileselect = require('fileselect')
local page_disabled = false
local preload_sample = nil --"audio/etsuko/chris/play-safe.wav"

local filename = ""

-- In rare cases sample loading may fail, these are for a retry mechanism
local MAX_RETRIES = 1
local retries = {}

-- State of loading file, per channel of file
local ready = {}

local active_channels = 1 -- number of channels in the currently loaded audio file

local MAX_LIVE_CHANNELS = 2
local NUM_WAVEFORM_POINTS = 64

-- Waveforms per channel. The graphics refer to those of the selected source; both are kept,
-- so they're still there when switching back
local file_waveforms = {}
local live_waveforms = {}
for channel = 1, 6 do
    file_waveforms[channel] = {}
    live_waveforms[channel] = {}
end
for channel = 1, MAX_LIVE_CHANNELS do
    for i = 1, NUM_WAVEFORM_POINTS do live_waveforms[channel][i] = 0 end
end

local page = Page:create({
    name = page_name,
    --
    sample_duration = nil,
})

-- used to indicate if playback should be continued after loading a new sample
local continue_sequencer = nil

local function path_to_file_name(file_path)
    -- strips '/foo/bar/audio.wav' to 'audio.wav'
    local split_at = string.match(file_path, "^.*()/")
    return string.sub(file_path, split_at + 1)
end

local function remove_extension(filename)
    return filename:match("^(.*)%.[^%.]+$") or filename
end

local function to_sample_name(path)
    local s = string.upper(remove_extension(path_to_file_name(path)))
    return s:sub(1, 11)
end

local function all_true(t)
    for _, v in pairs(t) do
        if not v then
            return false
        end
    end
    return true
end

local function num_live_channels()
    -- returns 0 if live input is not selected
    local source = params:string(ID_SAMPLER_SOURCE)
    if source == SOURCE_LIVE_MONO then return 1 end
    if source == SOURCE_LIVE_STEREO then return 2 end
    return 0
end

local function is_live()
    return num_live_channels() > 0
end

local function is_file_selected()
    return params:get(ID_SAMPLER_AUDIO_FILE) ~= "-" and params:get(ID_SAMPLER_AUDIO_FILE) ~= nil
end

function has_source()
    -- global, also used by slice page
    return is_live() or is_file_selected()
end

local function each_graphic(fn)
    -- waveforms are displayed on both the sample and slice page
    fn(page.graphic)
    fn(page_slice.graphic)
end

local function display_source()
    -- lets graphics and slices reflect the selected source
    local live = is_live()
    local num_channels = live and num_live_channels() or active_channels
    local waveforms = live and live_waveforms or file_waveforms
    each_graphic(function(graphic)
        graphic:set('sample_selected', has_source())
        graphic:set('num_channels', num_channels)
        for channel = 1, 6 do
            graphic.waveforms[channel]:set('samples', waveforms[channel])
        end
        for voice = 1, 6 do
            graphic:set_table("voice_buffer_map", voice, util.wrap(voice, 1, num_channels))
        end
    end)
    page.graphic:set('rec_position', nil) -- reappears with the next peak from the engine
    local duration = page.sample_duration
    if live then duration = live_input.length end
    if duration then page_slice:set_sample_duration(duration) end
    page:update_title()
end

local function encoder_drive(d)
    misc_util.adjust_param(d, ID_SAMPLER_DRIVE, controlspec_sample_drive.quantum)
end

local function file_info(path)
    if util.file_exists(path) then
        local channels, samples, samplerate = audio.file_info(path)
        local duration = samples / samplerate
        print("loading file: " .. path)
        print("  channels:\t" .. channels)
        print("  samples:\t" .. samples)
        print("  sample rate:\t" .. samplerate .. "hz")
        print("  duration:\t" .. duration .. " sec")
        return {
            path = path,
            channels = channels,
            samples = samples,
            samplerate = samplerate,
        }
    else
        print('file not found: ' .. path .. ", loading cancelled")
        return false
    end
end

local function load_file(path, num_channels)
    local metadata = file_info(path)
    if not metadata then print('no metadata') return end
    engine_lib.log_restraints(metadata)
    if page_sequencer:is_running() then
        print('sequncer stopped for file load')
        page_sequencer:toggle_transport(0)
    end

    for channel = 1,  num_channels do
        print('channel '.. channel)
        ready[channel] = false
        local buffer = channel

        -- load file to buffer corresponding to channel
        engine_lib.load_file(metadata, channel, buffer)
        active_channels = num_channels
        display_source()
        if channel < num_channels then
            coroutine.yield()
        end
    end
end

function page:load_sample(file)
    -- use specified `file` as a sample and store enabled length of buffer in state
    if not file or file == "-" then return end
    local num_channels = audio_util.num_channels(file)
    ready = {}
    -- hard to reproduce, but a hypothesis is that
    -- this flush might sometimes prevent supercollider from failing to load a sample
    engine_lib.flush()
    retries = {}

    self.sample_duration_txt = nil
    self.loading = true
    for channel = 1, 6 do
        file_waveforms[channel] = {}
    end
    display_source()

    -- if continue_sequencer == nil, it's the first time the page runs
    continue_sequencer = page_sequencer:is_running() or continue_sequencer == nil
    self.load_coroutine = coroutine.create(load_file)
    local result = coroutine.resume(self.load_coroutine, file, num_channels)
    if result then print(result) end
end

-- function engine_lib.on_normalize(buffer)
--     print("buffer " .. buffer .. " normalized")
--     engine_lib.get_waveform(buffer, 64)
-- end

function engine_lib.on_duration(duration)
    page:set_sample_duration(duration)
end

function engine_lib.on_waveform(waveform, channel)
    print("Lua: waveform received from SC for channel " .. channel)
    file_waveforms[channel] = waveform
    if not is_live() then
        each_graphic(function(graphic) graphic.waveforms[channel]:set('samples', waveform) end)
    end
end

function engine_lib.on_live_peak(column, left, right)
    -- called when write head has passed a column of the waveform
    if not is_live() then return end
    for channel, peak in ipairs({ left, right }) do
        -- square root makes quiet input visible; waveforms of files are normalized instead
        live_waveforms[channel][column] = math.sqrt(math.min(peak, 1))
    end
    local rec_position = nil
    if not live_input.frozen then
        rec_position = util.wrap(column + 1, 1, NUM_WAVEFORM_POINTS)
    end
    -- write head is only displayed on the sample page
    page.graphic:set('rec_position', rec_position)
    each_graphic(function(graphic) graphic.changed = true end)
end

function engine_lib.on_file_load_success(path, channel, buffer)
    print('successfully loaded channel ' .. channel .. " of " .. path .. " to buffer " .. buffer)
    ready[channel] = true
    if coroutine.status(page.load_coroutine) ~= "dead" then
        print('resuming coroutine with next channel')
        coroutine.resume(page.load_coroutine)
    else
        print('loading coroutine finished')
    end
    -- engine_lib.normalize(buffer)

    -- see engine_lib.on_waveform for what happens next
    engine_lib.get_waveform(buffer, 64)

    if all_true(ready) then
        for voice = 1, 6 do
            local buffer_idx = util.wrap(voice, 1, active_channels)
            params:set(engine_lib.get_id("voice_channel", voice), buffer_idx)
            print("voice " .. voice .. " set to channel " .. buffer_idx)
        end
        if continue_sequencer then
            page_sequencer:toggle_transport(1)
            print('sequencer started')
        else
            print('sequencer hold')
        end
    end
end

function engine_lib.on_file_load_fail(path, channel, buffer)
    if retries[channel] == nil then
        retries[channel] = 0
    end
    if retries[channel] < MAX_RETRIES then
        -- try once more
        print("retry #" .. retries[channel])
        engine_lib.load_file(path, channel, buffer)
        retries[channel] = retries[channel] + 1
    else
        print('failed to load channel ' .. channel .. "of " .. path .. " to buffer " .. buffer)
    end
    -- deselect sample? retry?
end

local function select_sample()
    local function callback(file_path)
        if file_path ~= 'cancel' then
            print("setting path to " .. file_path)
            -- set here instead of in the action of the file param, because
            -- loading a pset should not affect the source
            params:set(ID_SAMPLER_SOURCE, 1)
            params:set(ID_SAMPLER_AUDIO_FILE, file_path)
        end
        page_disabled = false -- proceed with rendering page instead of file menu
        header:set("page_indicator_disabled", false)
    end
    fileselect.enter(_path.audio, callback, "audio")
    page_disabled = true                        -- don't render current page
    header:set("page_indicator_disabled", true) -- hide page indicator
end
local function s_to_minsec(s)
    local minutes = math.floor(s / 60)
    local seconds = math.floor(s % 60)
    return string.format("%d'%02d", minutes, seconds)
end

function page:pre_render()
    if page_disabled then
        screen.clear()
        fileselect:redraw()
        screen.update()
        return true -- skip normal render
    end
    return false
end

function page:update_graphics_state()
    local live = is_live()
    self.footer:set_value('k2', params:string(ID_SAMPLER_SOURCE))
    self.footer:set_name('k3', live and "FRZE" or "LOAD")
    self.footer:set_value('k3', live and (live_input.frozen and "ON" or "OFF") or "")
    self.footer:set_value('e2', params:get(ID_SAMPLER_DRIVE))
    self.footer:set_name('e3', live and "LEN" or "")
    self.footer:set_value('e3', live and params:string(ID_LIVE_LENGTH) or "")
end

function page:add_params()
    -- file selection
    params:set_action(ID_SAMPLER_AUDIO_FILE,
        function(file)
            if file ~= "-" then
                filename = to_sample_name(file)
                self:load_sample(file)
            end
        end
    )
    params:set_action(ID_SAMPLER_SOURCE, function()
        live_input.set_channels(num_live_channels())
        display_source()
    end)
    params:set_action(ID_LIVE_FREEZE, function(v)
        live_input.set_frozen(v == 1)
        if v == 1 then
            -- hide write head
            page.graphic:set('rec_position', nil)
        end
        self:update_title()
    end)
    params:set_action(ID_LIVE_LENGTH, function(v) live_input.set_bars(LIVE_LENGTHS[v]) end)
    live_input.on_length = function(length)
        if is_live() then page_slice:set_sample_duration(length) end
    end
    params:set_action(ID_SAMPLER_DRIVE, engine_lib.each_voice_drive)
end

function page:get_title()
    if is_live() then
        return live_input.frozen and "FROZEN" or "LIVE"
    elseif not is_file_selected() then
        return "SAMPLING"
    elseif self.loading then
        return "LOADING..."
    end
    return self:get_sample_title()
end

function page:update_title()
    if self.active then header:set("title", self:get_title()) end
end

function page:get_sample_title()
    local duration = self.sample_duration_txt
    if duration ~= nil then
        return filename .. " (" .. duration .. ")"
    end
    return filename
end

function page:set_sample_duration(v)
    print('Sample duration: ' .. v)
    self.sample_duration = v
    self.sample_duration_txt = s_to_minsec(v)
    self.loading = false
    self:update_title()
    self.graphic:set('sample_duration', self.sample_duration)
    if not is_live() then page_slice:set_sample_duration(v) end
end

local function toggle_source()
    misc_util.cycle_param(ID_SAMPLER_SOURCE, SAMPLE_SOURCES)
end

local function load_or_freeze()
    if is_live() then
        misc_util.toggle_param(ID_LIVE_FREEZE)
    else
        select_sample()
    end
end

local function encoder_live_length(d)
    -- frozen audio has a fixed length
    if is_live() and not live_input.frozen then
        misc_util.cycle_param(ID_LIVE_LENGTH, LIVE_LENGTHS, d > 0 and 1 or -1, false)
    end
end

function page:initialize()
    self.graphic = SampleGraphic:new()
    self.k2_off = toggle_source
    self.k3_off = load_or_freeze
    self.e2 = encoder_drive
    self.e3 = encoder_live_length

    self:add_params()
    if is_file_selected() then
        filename = to_sample_name(params:get(ID_SAMPLER_AUDIO_FILE))
    end
    if preload_sample then
        -- silent set, main module invokes params:bang() after initialization
        params:set(ID_SAMPLER_AUDIO_FILE, _path.dust .. preload_sample, true)
    end


    page.footer = Footer:new({
        button_text = {
            k2 = { name = "SRC", value = "" },
            k3 = { name = "LOAD", value = "" },
            e2 = { name = "DRIVE", value = "" },
            e3 = { name = "", value = "" },
        },
        font_face = FOOTER_FONT,
    })
end

function page:enter()
    self.active = true
    self:update_title()
end

function page:exit()
    self.active = false
end

return page
