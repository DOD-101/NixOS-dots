-- luacheck: ignore hl

-- Return the serial of the first OpenRazer device of the given type
-- ("keyboard", "mouse", "mousemat", ...), or nil if none is found or the
-- daemon isn't running. Uses busctl (systemd) via io.popen; no Lua deps.
-- Call at config load time only, not from bind or hl.on callbacks.
local function razer_serial(device_type)
	-- Returns all quoted strings from a busctl reply, e.g. `as 2 "A" "B"` -> {"A", "B"}
	local function busctl(path, iface, method)
		local p =
			io.popen(string.format("timeout 1 busctl --user call org.razer %s %s %s 2>/dev/null", path, iface, method))
		if not p then
			return {}
		end
		local out = p:read("*a") or ""
		p:close() -- exit status is unreliable inside Hyprland, so ignore it
		local t = {}
		for s in out:gmatch('"([^"]*)"') do
			t[#t + 1] = s
		end
		return t
	end

	for _, serial in ipairs(busctl("/org/razer", "razer.devices", "getDevices")) do
		if serial:match("^[%w_%-]+$") then -- serials go into a shell command
			local dtype = busctl("/org/razer/device/" .. serial, "razer.device.misc", "getDeviceType")[1]
			if dtype and dtype:lower() == device_type:lower() then
				return serial
			end
		end
	end
end

local mouse_serial = razer_serial("mouse")

if not mouse_serial then
	hl.notification.create({
		text = "Failed to get a serial number for your razer mouse."
			.. "\nIf you have no razer devices connected disable the razer nixos module.  ",
		timeout = 5000,
		icon = "Warning",
	})

	return
end

local function set_dpi()
	hl.exec_cmd(
		"busctl call --user org.razer /org/razer/device/"
			.. mouse_serial
			.. " razer.device.dpi setDPI qq $(config-store toggle dpi) $(config-store get dpi --value-only)"
	)
end

local function set_scroll_mode()
	hl.exec_cmd(
		"busctl call --user org.razer /org/razer/device/"
			.. mouse_serial
			.. " razer.device.scroll setScrollMode y $(config-store toggle scroll_mode)"
	)
end

hl.on("hyprland.start", function()
	-- we invert the value and alternate since we use toggle directly after
	hl.exec_cmd("config-store set scroll_mode --value 1 --alternate 0")
	hl.exec_cmd("config-store set dpi --value 1500 --alternate 3200")
	set_scroll_mode()
	set_dpi()
end)

hl.bind("SHIFT + CTRL + ALT + F2", set_scroll_mode)
hl.bind("SHIFT + CTRL + ALT + F3", set_dpi)
