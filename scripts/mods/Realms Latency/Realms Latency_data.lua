local mod = get_mod("Realms Latency")

return {
	name = mod:localize("mod_name"),
	description = mod:localize("mod_description"),
	is_togglable = true,
	options = {
		widgets = {
			{
				setting_id = "rl_latency_ms",
				type = "numeric",
				range = {0, 1000},
				default_value = 0,
			},
			{
				setting_id = "rl_diagnostics",
				type = "checkbox",
				default_value = false,
			},
		},
	},
}
