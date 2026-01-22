--[[
#mod registration
[modreg]
type=hybrid
API=3
id=squadbinds
version=0.1.0
name=Hired Squadron Mission Bindings
author=Luxen
path=squadron binds.lua

#vfs file details
[metadata]
description=This plugin allows the user to issue direct commands to their hired squadrons from the orion mission tree. This is a concept version of the plugin.
owner=squadbinds|0.1.0
type=lua
created=2025-08-17
]]--

--check if an LME provider exists
local lme_flag = false
if isdeclared("lib") and type(lib) == "table" and lib[0] == "LME" then
	lme_flag = true
end

local config, private, public

--Obtain the active path for this instance of ACAM
local local_path = "plugins/squadron binds/" --expected default

if lme_flag then
	--LME exists, use its path check (LME API v3.12.x+)
	local_path = lib.get_path() or local_path
end

local local_ver = gkini.ReadString2("modreg", "version", "1.0.0", local_path .. "squadron binds.lua")
local local_standalone = (local_path == "plugins/squadron binds/") and "YES" or "NO"

--console print shortcut with light formatting
local cp = function(msg, lv)
	console_print("[squadbinds] " .. tostring(msg))
end

if lme_flag then
	--replace with LME logging (stored per-mod, view history in-game)
	cp = function(msg, lv)
		lib.log_error("[squadbinds] " .. tostring(msg), lv or 1, "squadbinds", local_ver)
	end
end

cp("squadbinds v" .. local_ver .. " is operating out of " .. local_path)

local config, private, public

--babel management
local update_class, babel, ref_key
local babel_func = function()
	local valid_ver = lib.get_latest("babel", "1.0.0", "2.9.9") --get valid babel version
	if (valid_ver == "?") then
		return
	end
	
	babel = lib.get_class("babel", valid_ver) --get babel class
	ref_key = babel.register(local_path .. "lang/", {'en', 'es', 'fr', 'pt'})
		--obtain reference key, used to interact with our shelf of translations in babel
	
	private.bstr = function(id, val) 
		--babel string lookup from active language (if supported) or return default
		return babel.fetch(ref_key, id, val)
	end
	
	--external mods can add new translations
	public.add_translation = function(path, lang_code)
		babel.add_new_lang(ref_key, path, lang_code)
	end
	
	--push changes to class (translates certain CCD1 values)
	update_class()
end

config = {
	echo = "YES", --sending chat reads back action to player for feedback
}

public = {
	path = local_path,
	version = local_ver,
	standalone = local_standalone,
	
	CCD1 = true,
	commands = {
		"oshelp",
		"osfirefree",
		"osdefend",
		"osjump",
		"ospark",
		"osfollow",
	},
	manifest = {
		local_path .. "main.lua",
		local_path .. "squadron binds.lua",
	},
	
	set_config = function(cfg, val)
		if not config[cfg] then --don't allow arbitrary config values
			return
		end
		
		if not val then --return current config value
			return config[cfg]
		end
		
		--pass to config
		config[cfg] = tostring(val)
	end,
	save_config = function()
		for k, v in pairs(config) do
			gkini.WriteString("squadbinds", k, tostring(v))
		end
	end,
	load_config = function()
		for k, v in pairs(config) do
			config[k] = gkini.ReadString("squadbinds", k, tostring(v))
		end
	end,
}

public.load_config()

private = {
	path = local_path,
	version = local_ver,
	standalone = local_standalone,
	cp = cp,
	
	bstr = function(id, val) --temporary, replaced by babel (if LME and babel exist)
		return val
	end,
	
	load_module = function(file_path, optional_flag)
		--good lord making this work in a hybrid mod is visual pain
		local valid_file_path = "modules/" .. file_path
		if lme_flag then
			valid_file_path = lib.find_file(private.path .. "modules/" .. file_path)
		end
		
		if valid_file_path then
			cp("executing module " .. valid_file_path)
			
			local load_status, file_f = pcall(loadfile, valid_file_path)
			
			if not load_status then
				local errmsg = "failed to load module " .. valid_file_path .. ": " .. file_f
				if optional_flag then
					cp(errmsg)
				elseif lme_flag then
					error(errmsg)
				else
					cp(errmsg)
					return false
				end
			end
			
			local run_status, run_err = pcall(file_f, public, private, config)
			if not run_status then
				local errmsg = "failed to execute module " .. valid_file_path .. ": " .. run_err
				if optional_flag then
					cp(errmsg)
				elseif lme_flag then
					error(errmsg)
				else
					cp(errmsg)
					return false
				end
			end
		else
			local errmsg = "failed to find a module " .. file_path
			if optional_flag then
				cp(errmsg)
			elseif lme_flag then
				error(errmsg)
			else
				cp(errmsg)
				return false
			end
		end
	end,
}

update_class = function()
	local class = {
		description = private.bstr(-1, "This plugin allows the user to issue direct commands to their hired squadrons from the orion mission tree. This is a concept version of the plugin."),
	}

	class.smart_config = {
		title = private.bstr(-1, "Hired Squadron Binds"),
		cb = function(id, val)
			if config[id] then
				config[id] = tostring(val)
				gkini.WriteString("squadbinds", id, tostring(val))
				return
			end
			
			if id == "bindaction" then
				gkinterface.BindCommand(gkinterface.GetInputCodeByName("1"), "osfirefree")
				gkinterface.BindCommand(gkinterface.GetInputCodeByName("2"), "osdefend")
				gkinterface.BindCommand(gkinterface.GetInputCodeByName("3"), "osjump")
				gkinterface.BindCommand(gkinterface.GetInputCodeByName("4"), "ospark")
				gkinterface.BindCommand(gkinterface.GetInputCodeByName("5"), "osfollow")
			end
		end,
		spacer = {
			type = "spacer",
		},
		bindmsg = {
			type = "text",
			alignment = "right",
			display = private.bstr(-1, "The button below will bind this plugin's commands to keyboard buttons 1-5 for you.")
		},
		bindaction = {
			type = "action",
			display = "",
			align = "center",
			[1] = private.bstr(-1, "use default binds"),
		},
		echo = {
			type = "toggle",
			display = private.bstr(-1, "Read back actions as feedback?"),
			[1] = config.echo,
		},
		"echo",
		"spacer",
		"bindmsg", "bindaction",
	}

	for k, v in pairs(class) do
		public[k] = v
	end

	lib.set_class("squadbinds", local_ver, public)
end

--this is where we'd begin loading functional modules, but this is a concept version, all code is local

local readback = {
	false, false,
	"Fire at will",
	"Defend me",
	"Jump to my position",
	"Park",
	"Follow me",
}

local mission_chat = function(response)
	if config.echo == "YES" then
		print("\127AAAAAATelling hired squadron to " .. (readback[response] or "ERROR"))
	end
	SendChat(tostring(response), "MISSION", nil)
end

RegisterUserCommand("oshelp", function()
	print("\127AAAAAASquadron binds:")
	print("\tosfirefree: Squadron, fire at will")
	print("\tosdefend: Squadron, defend me")
	print("\tosjump: Squadron, jump to my position")
	print("\tospark: Squadron, power down") --why is this 'power down' in the mission?
	print("\tosfollow: Squadron, follow me")
	print("")
	print("\tosecho: toggle the read-back of commands when sent")
	print("\t\tcurrent state: " .. config.echo)
end)

--no commands 1-3
RegisterUserCommand("osfirefree", function() mission_chat(3) end)
RegisterUserCommand("osdefend", function() mission_chat(4) end)
RegisterUserCommand("osjump", function() mission_chat(5) end)
RegisterUserCommand("ospark", function() mission_chat(6) end)
RegisterUserCommand("osfollow", function() mission_chat(7) end)
--no command 8
--9 ends mission

RegisterUserCommand("osecho", function()
	if config.echo == "YES" then
		config.echo = "NO"
	else
		config.echo = "YES"
	end
	gkini.WriteString("squadbinds", "echo", config.echo)
	print("\127AAAAAAsquadbind echo: " .. config.echo)
end)

RegisterEvent(function() print("\127AAAAAAsquadbinds is ready; use /oshelp to see commands to bind") end, "PLAYER_ENTERED_GAME")

if lme_flag then
	update_class()

	lib.require({{id = "babel", version = "1.0.0", ver_max = "2.9.9"}}, babel_func)
end