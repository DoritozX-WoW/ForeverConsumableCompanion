local env=aura_env
local leaf=WeakAuras.GetData(env.id)
local group=leaf and WeakAuras.GetData(leaf.parent)
local root=group and WeakAuras.GetData(group.parent)
if root then
    local factory=WeakAuras.LoadFunction(root.actions.init.custom,root.id)
    if factory then factory(env,__ROW__,root,factory) end
end
