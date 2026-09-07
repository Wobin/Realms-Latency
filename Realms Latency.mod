return {
	run = function()
		fassert(rawget(_G, "new_mod"), "`Realms Latency` encountered an error loading the Darktide Mod Framework.")

		new_mod("Realms Latency", {
			mod_script       = "Realms Latency/scripts/mods/Realms Latency/Realms Latency",
			mod_data         = "Realms Latency/scripts/mods/Realms Latency/Realms Latency_data",
			mod_localization = "Realms Latency/scripts/mods/Realms Latency/Realms Latency_localization",
		})
	end,
	packages = {},
}
