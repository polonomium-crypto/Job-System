
local clientFolder = script

-- Loading modules
for _, mod: ModuleScript in clientFolder:GetDescendants() do
    if mod:IsA("ModuleScript") then
        local rMod = require(mod)
        if rMod.init then
            rMod.init()
        end
    end
end