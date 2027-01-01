--!nonstrict
-- Keeps the mod going after an error. VISE takes a handler out for good when an error ends it, and also when one call does more than
-- 120,000 steps. The second can't be caught: each further step of that call ends it again. So the same work has several handlers: when one is
-- gone, the next goes on. Added for Leonida Collectibles.
local stay = {}

-- count: how many handlers there are for run (VISE takes 8 of a kind). told(why, left): the work ended with an error; left: how many handlers
-- are left when it was the limit, nil when the same one goes on. Returns what each of the handlers calls: step(number of the handler, ...).
function stay.over(count, run, told)
    local turn, why, ended = 1, nil, false
    return function(n, ...)
        if n ~= turn then
            return
        elseif ended then
            ended = false
            told(why, count - n)
        end
        local ok, said = pcall(run, ...)
        if ok then
            return
        end
        turn, why, ended = n + 1, said, true -- nothing but this before the next call: after the limit, that one ends this handler
        told(said, nil)
        turn, ended = n, false
    end
end

return stay
