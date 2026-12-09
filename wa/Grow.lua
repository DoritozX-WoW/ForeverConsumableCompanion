function(positions,regions)
    for i,child in ipairs(regions) do
        local state=child.region.state
        if state and state.fccX and state.fccY then
            positions[i]={state.fccX,state.fccY}
        else
            -- The host may request preview positions before the first TSU update.
            positions[i]={(i-(#regions+1)/2)*46,0}
        end
    end
end
