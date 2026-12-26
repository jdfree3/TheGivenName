-- Stands in for the day out in the package Josh installs: the day passed in Given Lab 0.3.9, and its code is a quarter of
-- everything the Lab has to hold in memory. The tests build the Lab with the day still in it (see prebuild.py)
local function no() return nil end
return function(have) return setmetatable(have or {}, { __index = function(_, k) if k ~= 'S' and k ~= 'screen' and k ~= 'begin' and k ~= 'save_size' then return no end end }) end
