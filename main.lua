if type(lib) == "table" and lib[0] == "LME" then
	local my_path = lib.get_path() or "plugins/squadron binds/"
	
	if not lib.is_exist(my_path .. "squadron binds.lua") then
		lib.register(my_path .. "squadron binds.lua")
	end
else
	dofile("squadron binds.lua")
end