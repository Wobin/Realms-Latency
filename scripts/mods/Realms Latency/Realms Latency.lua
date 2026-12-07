--[[
	Name: Realms Latency
	Author: Wobin
	Date: 08/12/2026
	Repository: https://github.com/Wobin/Realms-Latency

	Fork of ArtificialLatency 1.0.1 by SPEED-PRIEST.
	Teleport and spawn rotation handling by littlemonde, with help from OvenProofMars.
]]--

local mod = get_mod("Realms Latency")
mod.version = mod.get_metadata and mod:get_metadata("version") or "unknown"

local RenegadeSniperActions = require("scripts/settings/breed/breed_actions/renegade/renegade_sniper_actions")
local PlayerMovement = require("scripts/utilities/player_movement")
local InteracteeExtension = require("scripts/extension_systems/interaction/interactee_extension")

local scope_reflection_vfx_name = RenegadeSniperActions.shoot.shoot_template.scope_reflection_vfx_name
local scope_reflection_timing_sfx = RenegadeSniperActions.shoot.scope_reflection_timing_sfx

local Quaternion_pitch = Quaternion.pitch
local Quaternion_yaw = Quaternion.yaw

local MILLISECONDS_TO_SECONDS = 0.001
local SUPPRESSION_FRAMES = 300
local SHOOTING_RANGE_MODE = "shooting_range"
local INVENTORY_VIEW_NAME = "inventory_background_view"

mod.settings = mod:persistent_table("settings")

local function refresh_settings()
	mod.settings.latency_ms = mod:get("rl_latency_ms") or 0
	mod.settings.diagnostics = mod:get("rl_diagnostics") or false
end

refresh_settings()

-- ─────────────────────────────────────────────────────────────────────────────
-- Impersonation state
-- ─────────────────────────────────────────────────────────────────────────────

local impersonated_player = nil
local suppressed_frames = 0

local host_checked = false
local host_confirmed = false

local function rewind_ms()
	return mod.settings.latency_ms
end

local function rewind_s()
	return mod.settings.latency_ms * MILLISECONDS_TO_SECONDS
end

local function zero_ms()
	return 0
end

local function zero_s()
	return 0
end

local function is_host()
	if host_checked then
		return host_confirmed
	end

	local game_session = Managers.state and Managers.state.game_session

	if game_session == nil then
		return false
	end

	host_confirmed = game_session:is_server()
	host_checked = true

	return host_confirmed
end

local guard_hits = {}

local function player_label(player)
	local kind = player.type and player:type() or "?"
	local name = player.name and player:name() or "?"

	return string.format("%s '%s'", tostring(kind), tostring(name))
end

local function log_guard(tag, player)
	if not mod.settings.diagnostics or player == nil then
		return
	end

	if player.remote ~= true or player.set_orientation ~= nil then
		return
	end

	guard_hits[tag] = (guard_hits[tag] or 0) + 1

	mod:info(string.format(
		"[%s GUARD HELD] %s is remote and has NO set_orientation. Unpatched ArtificialLatency would CRASH here. hit #%d",
		tag, player_label(player), guard_hits[tag]))
end

local function log_remote_census(reason)
	if not mod.settings.diagnostics then
		return
	end

	local player_manager = Managers.player

	if player_manager == nil then
		return
	end

	local humans, bots, remotes = 0, 0, 0

	for _, player in pairs(player_manager:players()) do
		local kind = player:type()

		if kind == "RemotePlayer" then
			remotes = remotes + 1
		elseif kind == "BotPlayer" then
			bots = bots + 1
		else
			humans = humans + 1
		end
	end

	mod:info(string.format(
		"[CENSUS %s] local=%d bots=%d remotes=%d | F1 spawn guards=%d F2 teleport guards=%d | version=%s latency=%dms",
		tostring(reason), humans, bots, remotes,
		guard_hits.F1 or 0, guard_hits.F2 or 0,
		tostring(mod.version), mod.settings.latency_ms))
end

local function is_shooting_range()
	local game_mode = Managers.state and Managers.state.game_mode

	return game_mode ~= nil and game_mode:game_mode_name() == SHOOTING_RANGE_MODE
end

local function inventory_view_open()
	return Managers.ui ~= nil and Managers.ui:view_instance(INVENTORY_VIEW_NAME) ~= nil
end

local function local_human_player()
	local player_manager = Managers.player
	local player = player_manager and player_manager:local_player_safe(1)

	if player ~= nil and player:type() == "HumanPlayer" then
		return player
	end

	return nil
end

local function impersonate(player)
	if not is_host() then
		return
	end

	player.remote = true
	player.lag_compensation_rewind_ms = rewind_ms
	player.lag_compensation_rewind_s = rewind_s

	impersonated_player = player
end

local function stop_impersonating()
	local player = impersonated_player

	if player == nil then
		return
	end

	player.remote = nil
	player.lag_compensation_rewind_ms = zero_ms
	player.lag_compensation_rewind_s = zero_s

	impersonated_player = nil
end

local function sync_impersonation()
	if not mod:is_enabled() or mod.settings.latency_ms <= 0 or not is_host() then
		stop_impersonating()
		return
	end

	local player = local_human_player()

	if player == nil then
		stop_impersonating()
		return
	end

	if impersonated_player ~= nil and impersonated_player ~= player then
		stop_impersonating()
	end

	impersonate(player)
end

-- ─────────────────────────────────────────────────────────────────────────────
-- Hooks
-- ─────────────────────────────────────────────────────────────────────────────

mod:hook("PlayerUnitSpawnManager", "owner", function (func, self, unit)
	local owner = self._unit_owners[unit]

	if owner == nil or suppressed_frames > 0 or mod.settings.latency_ms <= 0 then
		return owner
	end

	if owner.remote == nil and owner:type() == "HumanPlayer" then
		impersonate(owner)
	end

	return owner
end)

mod:hook("PlayerUnitSpawnManager", "_spawn", function (func, self, player, position, rotation, ...)
	if player ~= nil and (player == impersonated_player or player == local_human_player()) then
		stop_impersonating()

		if mod.settings.latency_ms > 0 then
			suppressed_frames = SUPPRESSION_FRAMES
		end
	else
		log_guard("F1", player)
	end

	return func(self, player, position, rotation, ...)
end)

mod:hook("FlyingCompanionMovementExtension", "init", function (func, self, ...)
	if mod.settings.latency_ms > 0 then
		stop_impersonating()
		suppressed_frames = SUPPRESSION_FRAMES
	end

	return func(self, ...)
end)

mod:hook(PlayerMovement, "_teleport", function (func, player_unit, position, rotation, ...)
	local spawn_manager = Managers.state and Managers.state.player_unit_spawn
	local player = spawn_manager and spawn_manager:owner(player_unit)

	if player ~= nil and player == impersonated_player and rotation ~= nil then
		player:set_orientation(Quaternion_yaw(rotation), Quaternion_pitch(rotation), 0)
	elseif rotation ~= nil then
		log_guard("F2", player)
	end

	return func(player_unit, position, rotation, ...)
end)

mod:hook_safe("FxSystem", "trigger_vfx", function (self, vfx_name, position, optional_rotation)
	if impersonated_player == nil or vfx_name ~= scope_reflection_vfx_name then
		return
	end

	local wwise_world = self._wwise_world
	local source_id = wwise_world:make_auto_source(position)

	wwise_world:trigger_resource_event(scope_reflection_timing_sfx, source_id, 1)
end)

mod:hook("EffectTemplatesHandler", "_start_template_effect", function (func, self, ...)
	local player = impersonated_player

	if player == nil then
		return func(self, ...)
	end

	player.remote = nil

	local ok, result = pcall(func, self, ...)

	player.remote = true

	if not ok then
		error(result, 0)
	end

	return result
end)

mod:hook(InteracteeExtension, "started", function (func, self, interactor_unit)
	if mod.settings.latency_ms > 0 and is_shooting_range() then
		stop_impersonating()
		suppressed_frames = SUPPRESSION_FRAMES
	end

	return func(self, interactor_unit)
end)

-- ─────────────────────────────────────────────────────────────────────────────
-- Lifecycle
-- ─────────────────────────────────────────────────────────────────────────────

mod.update = function ()
	if suppressed_frames <= 0 then
		return
	end

	if inventory_view_open() then
		suppressed_frames = SUPPRESSION_FRAMES

		return
	end

	suppressed_frames = suppressed_frames - 1

	if suppressed_frames <= 0 then
		sync_impersonation()
	end
end

mod.on_setting_changed = function ()
	refresh_settings()
	sync_impersonation()
end

mod.on_game_state_changed = function (status, state_name)
	host_checked = false
	host_confirmed = false

	if status == "enter" and (state_name == "StateGameplay" or state_name == "GameplayStateRun") then
		sync_impersonation()
		log_remote_census("gameplay enter")
	else
		stop_impersonating()
	end
end

mod.on_enabled = function (initial_call)
	suppressed_frames = 0

	if not initial_call then
		sync_impersonation()
	end
end

mod.on_disabled = function (initial_call)
	if not initial_call then
		stop_impersonating()
	end
end

mod.on_unload = function ()
	log_remote_census("unload")
	stop_impersonating()
end

mod.on_all_mods_loaded = function ()
	mod:info("Realms Latency " .. tostring(mod.version) .. " loaded")
end
