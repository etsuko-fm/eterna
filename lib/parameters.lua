-- Param ids are stored in psets and midi maps, so if you change one,
-- add the previous id to LEGACY_IDS in lib/parameters/legacy.lua.
-- Keep them short: the norns MAP page displays ids instead of names.

-- VERSIONING
local VERSION_STRING = "1.1.0"
ID_VERSION = "eterna_meta_version"

-- PAGE SYSTEM
ID_CURRENT_PAGE = "eterna_meta_page"

params:add_separator("ETERNA", "ETERNA")

params:add_text(ID_VERSION, "version", VERSION_STRING)
params:hide(ID_VERSION)

params:add_text(ID_CURRENT_PAGE, "current_page", "EMPTY") -- would nil work?
params:hide(ID_CURRENT_PAGE)
params:set_save(ID_CURRENT_PAGE, false)                   -- TODO: check if not actually saved

-- One file per page. The order of these determines the order in the norns params menu.
include(from_root("lib/parameters/sample"))
include(from_root("lib/parameters/slice"))
include(from_root("lib/parameters/envelopes"))
include(from_root("lib/parameters/rates"))
include(from_root("lib/parameters/levels"))
include(from_root("lib/parameters/panning"))
include(from_root("lib/parameters/sequencer")) -- also used by the control page
include(from_root("lib/parameters/filter"))    -- shared by lpf and hpf, adds no params itself
include(from_root("lib/parameters/lpf"))
include(from_root("lib/parameters/hpf"))
include(from_root("lib/parameters/echo"))
include(from_root("lib/parameters/master"))
