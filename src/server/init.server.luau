
local serverFolder = script

-- Loading modules
for _, mod: ModuleScript in serverFolder:GetDescendants() do
    if mod:IsA("ModuleScript") then
        local success, rMod = pcall(function()
            return require(mod)
        end)

        if success then
            if rMod.init then
                rMod.init()
            end
        else
            warn("Could not require: "..mod.Name)
            warn(rMod) -- Error message
        end
    end
end