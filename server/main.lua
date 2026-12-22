local core = exports['rsg-core']
local DAY = 86400

local trackById, trackList = {}, {}
for _, t in ipairs(Config.Tracks) do trackById[t.id] = t trackList[#trackList + 1] = t.id end

-- Levels sorted by points, lowest first.
local levels = {}
for _, l in ipairs(Config.Levels) do levels[#levels + 1] = l end
table.sort(levels, function(a, b) return a.at < b.at end)

local Cache = {}   -- src -> { cid, name, points = { track = n }, window = { track = { {t, d} } }, minutes = n, stamp = ms }
local board = {}   -- track -> { at, rows }
local askStamp = {}

local function fail(err) return { ok = false, err = err } end
local function clamp(n, lo, hi) return math.max(lo, math.min(hi, n)) end

---------------------------------------------------------------- levels
local function levelAt(points)
    local cur = levels[1]
    for _, l in ipairs(levels) do if points >= l.at then cur = l end end
    return cur
end

local function levelKey(n) return 'level_' .. (n < 0 and ('n' .. -n) or tostring(n)) end

-- Points where the current level starts and where the next one starts (nil at the top).
local function span(points)
    local cur, nxt = levelAt(points), nil
    for _, l in ipairs(levels) do if l.at > cur.at then nxt = l break end end
    return cur, nxt
end

---------------------------------------------------------------- state bag
local function publish(src)
    local c = Cache[src]
    if not c then return end
    local out = {}
    for _, id in ipairs(trackList) do out[id] = levelAt(c.points[id] or 0).level end
    Player(src).state:set('rsg_rep', out, true)
end

---------------------------------------------------------------- database
local function runSql()
    local raw = LoadResourceFile(GetCurrentResourceName(), 'sql/rsg-reputation.sql')
    for statement in (raw or ''):gmatch('[^;]+') do
        if statement:find('%S') then MySQL.query.await(statement) end
    end
end

local function loadPlayer(src, data)
    local cid = data and data.citizenid
    if not cid then return end
    local ci = data.charinfo or {}
    local name = ((ci.firstname or '') .. ' ' .. (ci.lastname or '')):gsub('^%s+', ''):sub(1, 60)
    if name == '' then name = (GetPlayerName(src) or '?'):sub(1, 60) end
    local c = { cid = cid, name = name, points = {}, window = {}, minutes = 0, stamp = 0 }
    for _, row in ipairs(MySQL.query.await('SELECT track, points FROM rsg_reputation WHERE citizenid = ?', { cid }) or {}) do
        if trackById[row.track] then c.points[row.track] = row.points end
    end
    local since = os.time() - DAY
    for _, row in ipairs(MySQL.query.await('SELECT track, delta, created FROM rsg_reputation_log WHERE citizenid = ? AND capped = 1 AND created > ?', { cid, since }) or {}) do
        c.window[row.track] = c.window[row.track] or {}
        local w = c.window[row.track]
        w[#w + 1] = { t = row.created, d = row.delta }
    end
    if core:GetCitizenId(src) ~= cid then return end -- left while the database answered
    Cache[src] = c
    MySQL.update('UPDATE rsg_reputation SET name = ? WHERE citizenid = ?', { name, cid })
    publish(src)
end

AddEventHandler('rsg-core:server:playerLoaded', function(src, data) loadPlayer(src, data) end)
AddEventHandler('rsg-core:server:playerUnloaded', function(src) Cache[src] = nil askStamp[src] = nil end)
AddEventHandler('playerDropped', function() local src = source Cache[src] = nil askStamp[src] = nil end)
AddEventHandler('rsg-core:server:characterDeleted', function(cid)
    MySQL.update('DELETE FROM rsg_reputation WHERE citizenid = ?', { cid })
    MySQL.update('DELETE FROM rsg_reputation_log WHERE citizenid = ? OR actor = ?', { cid, cid })
end)

local function srcOfCitizen(cid)
    for src, c in pairs(Cache) do if c.cid == cid then return src end end
end

---------------------------------------------------------------- the daily budget
local function windowTotals(c, track)
    local w = c.window[track]
    if not w then return 0, 0 end
    local cutoff, gain, loss, keep = os.time() - DAY, 0, 0, {}
    for _, e in ipairs(w) do
        if e.t > cutoff then
            keep[#keep + 1] = e
            if e.d > 0 then gain = gain + e.d else loss = loss - e.d end
        end
    end
    c.window[track] = keep
    return gain, loss
end

---------------------------------------------------------------- core change
local function notifyChange(src, track, applied, before, after)
    if not Config.Notify then return end
    local lb, la = levelAt(before).level, levelAt(after).level
    local title = L(levelKey(la))
    if la > lb then
        exports['rsg-core']:Notify(src, { description = L('rep_up', L('track_' .. track), title), type = 'success', icon = 'star' })
    elseif la < lb then
        exports['rsg-core']:Notify(src, { description = L('rep_down', L('track_' .. track), title), type = 'warn', icon = 'star' })
    elseif math.abs(applied) >= Config.NotifyMin then
        exports['rsg-core']:Notify(src, { description = L('rep_changed', L('track_' .. track), (applied > 0 and '+' or '') .. applied), type = 'info', icon = 'star' })
    end
end

local function discord(src, track, applied, after, reason, by, extra)
    local big = math.abs(applied) >= Config.LogMin
    if not big and not extra then return end
    core:Log('reputation', extra or 'change', {
        src = src, title = extra == 'level' and 'Reputation level changed' or 'Reputation changed',
        level = math.abs(applied) >= Config.LogAlert and 'alert' or (applied > 0 and 'success' or 'warn'),
        fields = {
            { name = 'Track', value = track }, { name = 'Change', value = (applied > 0 and '+' or '') .. applied },
            { name = 'Now', value = tostring(after) }, { name = 'Level', value = tostring(levelAt(after).level) },
            { name = 'Reason', value = tostring(reason) }, { name = 'By', value = tostring(by or '-') },
        },
    })
end

-- Applies a change to an online player's cache and the database. Returns the change that was really applied and the new points.
local function change(src, track, amount, reason, by, uncapped, actor)
    local c = Cache[src]
    if not c or not trackById[track] then return 0 end
    amount = math.tointeger(amount)
    if not amount or amount == 0 then return 0 end
    reason = type(reason) == 'string' and reason:sub(1, 40) or 'other'
    by = type(by) == 'string' and by:sub(1, 40) or (GetInvokingResource() or '')

    local before = c.points[track] or 0
    local applied = amount
    if not uncapped then
        applied = clamp(applied, -Config.MaxChange, Config.MaxChange)
        local gain, loss = windowTotals(c, track)
        if applied > 0 then applied = math.min(applied, math.max(0, Config.DailyGain - gain))
        else applied = -math.min(-applied, math.max(0, Config.DailyLoss - loss)) end
    end
    applied = clamp(before + applied, -Config.MaxPoints, Config.MaxPoints) - before
    if applied == 0 then return 0, before end

    -- Reserve the budget and the cache first, so a second call in the same moment sees it.
    local after = before + applied
    c.points[track] = after
    if not uncapped then
        c.window[track] = c.window[track] or {}
        local w = c.window[track]
        w[#w + 1] = { t = os.time(), d = applied }
    end
    local now = os.time()
    MySQL.insert.await('INSERT INTO rsg_reputation (citizenid, track, points, name, decayed, updated) VALUES (?, ?, ?, ?, ?, ?) ON DUPLICATE KEY UPDATE decayed = IF(points = 0, VALUES(decayed), decayed), points = VALUES(points), name = VALUES(name), updated = VALUES(updated)',
        { c.cid, track, after, c.name, now, now })
    MySQL.insert('INSERT INTO rsg_reputation_log (citizenid, track, delta, points_after, reason, source, actor, capped, created) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
        { c.cid, track, applied, after, reason, by, actor, uncapped and 0 or 1, now })

    publish(src)
    notifyChange(src, track, applied, before, after)
    local lb, la = levelAt(before).level, levelAt(after).level
    if la ~= lb then
        TriggerEvent('rsg-reputation:server:levelChanged', src, track, la, lb)
        if Config.LogLevelChanges then discord(src, track, applied, after, reason, by, 'level') end
    end
    discord(src, track, applied, after, reason, by)
    return applied, after
end

---------------------------------------------------------------- exports
local function onlineOr(src) return Cache[src] end

exports('Get', function(src, track) local c = onlineOr(src) return c and trackById[track] and (c.points[track] or 0) or nil end)
exports('GetLevel', function(src, track) local c = onlineOr(src) if not c or not trackById[track] then return nil end return levelAt(c.points[track] or 0).level end)
exports('HasLevel', function(src, track, minLevel)
    local c = onlineOr(src)
    if not c or not trackById[track] or type(minLevel) ~= 'number' then return false end
    return levelAt(c.points[track] or 0).level >= minLevel
end)
exports('GetAll', function(src)
    local c = onlineOr(src)
    if not c then return nil end
    local out = {}
    for _, id in ipairs(trackList) do local p = c.points[id] or 0 out[id] = { points = p, level = levelAt(p).level } end
    return out
end)
exports('HasPerk', function(src, name)
    local perk = Config.Perks[name]
    local c = onlineOr(src)
    if not perk or not c then return false end
    return levelAt(c.points[perk.track] or 0).level >= perk.level
end)
exports('Add', function(src, track, amount, reason, by) return change(src, track, amount, reason, by, false) end)
exports('Remove', function(src, track, amount, reason, by)
    amount = math.tointeger(amount)
    if not amount then return 0 end
    return change(src, track, -math.abs(amount), reason, by, false)
end)
-- Set is for staff tools; it is not limited by the daily budget.
exports('Set', function(src, track, points, reason, by)
    local c = onlineOr(src)
    points = math.tointeger(points)
    if not c or not trackById[track] or not points then return false end
    change(src, track, clamp(points, -Config.MaxPoints, Config.MaxPoints) - (c.points[track] or 0), reason or 'admin', by, true)
    return true
end)
-- For a character who is offline (or online: the live copy is used then).
exports('AddByCitizenId', function(cid, track, amount, reason, by)
    if type(cid) ~= 'string' or not trackById[track] then return 0 end
    local src = srcOfCitizen(cid)
    if src then return change(src, track, amount, reason, by, false) end
    amount = math.tointeger(amount)
    if not amount or amount == 0 then return 0 end
    amount = clamp(amount, -Config.MaxChange, Config.MaxChange)
    local row = MySQL.single.await('SELECT points FROM rsg_reputation WHERE citizenid = ? AND track = ?', { cid, track })
    local before = row and row.points or 0
    local after = clamp(before + amount, -Config.MaxPoints, Config.MaxPoints)
    if after == before then return 0 end
    local now = os.time()
    MySQL.insert.await('INSERT INTO rsg_reputation (citizenid, track, points, name, decayed, updated) VALUES (?, ?, ?, ?, ?, ?) ON DUPLICATE KEY UPDATE decayed = IF(points = 0, VALUES(decayed), decayed), points = VALUES(points), updated = VALUES(updated)',
        { cid, track, after, '', now, now })
    MySQL.insert('INSERT INTO rsg_reputation_log (citizenid, track, delta, points_after, reason, source, capped, created) VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
        { cid, track, after - before, after, type(reason) == 'string' and reason:sub(1, 40) or 'other', (GetInvokingResource() or ''):sub(1, 40), 1, now })
    return after - before, after
end)

---------------------------------------------------------------- the screen
local function snapshot(c)
    local tracks = {}
    for _, id in ipairs(trackList) do
        local p = c.points[id] or 0
        local cur, nxt = span(p)
        tracks[#tracks + 1] = { id = id, icon = trackById[id].icon, points = p, level = cur.level, title = levelKey(cur.level), from = cur.at, to = nxt and nxt.at or nil,
            nextTitle = nxt and levelKey(nxt.level) or nil, board = trackById[id].leaderboard == true }
    end
    local perks = {}
    for name, perk in pairs(Config.Perks) do
        local lv = levelAt(c.points[perk.track] or 0).level
        perks[#perks + 1] = { name = name, track = perk.track, level = perk.level, levelTitle = levelKey(perk.level), unlocked = lv >= perk.level }
    end
    table.sort(perks, function(a, b) return a.name < b.name end)
    return tracks, perks
end

Callback.register('open', function(src)
    local c = Cache[src]
    if not c then return fail('err_invalid') end
    local tracks, perks = snapshot(c)
    local history = MySQL.query.await('SELECT track, delta, reason, created FROM rsg_reputation_log WHERE citizenid = ? ORDER BY id DESC LIMIT ?', { c.cid, Config.HistoryRows }) or {}
    return { ok = true, tracks = tracks, perks = perks, history = history, name = c.name }
end)

Callback.register('board', function(src, track)
    if not Cache[src] then return fail('err_invalid') end
    local t = type(track) == 'string' and trackById[track]
    if not t or not t.leaderboard then return fail('err_invalid') end
    local now = os.time()
    local b = board[track]
    if not b or now - b.at >= Config.Leaderboard.cacheSeconds then
        b = { at = now, rows = MySQL.query.await('SELECT name, points, citizenid FROM rsg_reputation WHERE track = ? AND points > 0 ORDER BY points DESC LIMIT ?', { track, Config.Leaderboard.rows }) or {} }
        board[track] = b
    end
    local mine = Cache[src].cid
    local rows = {}
    for i, r in ipairs(b.rows) do
        local lv = levelAt(r.points).level
        rows[i] = { name = r.name ~= '' and r.name or '?', points = r.points, level = lv, title = levelKey(lv), me = r.citizenid == mine }
    end
    return { ok = true, rows = rows }
end)

---------------------------------------------------------------- commendations
local function commend(src, targetId)
    local cm = Config.Commend
    if not cm.enabled then return fail('err_invalid') end
    local c = Cache[src]
    if not c then return fail('err_invalid') end
    targetId = math.tointeger(tonumber(targetId))
    local tc = targetId and Cache[targetId]
    if not tc then return fail('err_commend_none') end
    local now = GetGameTimer()
    if askStamp[src] and now - askStamp[src] < cm.cooldown then return fail('err_busy') end
    askStamp[src] = now
    if targetId == src or tc.cid == c.cid then return fail('err_commend_self') end

    local a, b = GetPlayerPed(src), GetPlayerPed(targetId)
    if not a or a == 0 or not b or b == 0 or #(GetEntityCoords(a) - GetEntityCoords(b)) > cm.distance then
        if GetResourceState('rsg-anticheat') == 'started' and a and a ~= 0 and b and b ~= 0 then
            exports['rsg-anticheat']:Flag(src, 'reputation_commend', 'commended someone who is not nearby', 1)
        end
        return fail('err_commend_far')
    end

    local t = os.time()
    local today = MySQL.scalar.await('SELECT COUNT(*) FROM rsg_reputation_log WHERE actor = ? AND reason = ? AND created > ?', { c.cid, 'commend', t - DAY }) or 0
    if today >= cm.perDay then return fail('err_commend_limit') end
    local pair = MySQL.scalar.await('SELECT COUNT(*) FROM rsg_reputation_log WHERE actor = ? AND citizenid = ? AND reason = ? AND created > ?', { c.cid, tc.cid, 'commend', t - cm.pairHours * 3600 }) or 0
    if pair > 0 then return fail('err_commend_pair') end

    -- The log row carries the giver (actor), which is what the daily and pair limits count.
    local applied = change(targetId, cm.track, cm.amount, 'commend', 'commend', false, c.cid)
    if applied == 0 then
        -- The receiver has reached the daily budget: still log the thank you so the limits count it, but give nothing.
        MySQL.insert('INSERT INTO rsg_reputation_log (citizenid, track, delta, points_after, reason, source, actor, capped, created) VALUES (?, ?, 0, ?, ?, ?, ?, 1, ?)',
            { tc.cid, cm.track, tc.points[cm.track] or 0, 'commend', 'commend', c.cid, t })
    end
    exports['rsg-core']:Notify(targetId, { description = L('commended_you'), type = 'success', icon = 'heart' })
    if Config.LogCommend then
        core:Log('reputation', 'commend', { src = src, target = targetId, title = 'Commendation', level = 'info', fields = {
            { name = 'From', value = c.name }, { name = 'To', value = tc.name }, { name = 'Points', value = tostring(applied) } } })
    end
    return { ok = true, name = tc.name }
end

Callback.register('commend', function(src, targetId)
    local res = commend(src, targetId)
    if res and res.ok then exports['rsg-core']:Notify(src, { description = L('commended', res.name), type = 'success', icon = 'heart' }) end
    return res
end)

---------------------------------------------------------------- time well spent
CreateThread(function()
    local p = Config.Playtime
    if not p.enabled then return end
    while true do
        Wait(60000)
        local ids = {}
        for src in pairs(Cache) do ids[#ids + 1] = src end -- change() yields, so do not walk the table itself
        for _, src in ipairs(ids) do
            local c = Cache[src]
            if c then
                c.minutes = c.minutes + 1
                if c.minutes >= p.minutes then
                    c.minutes = 0
                    change(src, p.track, p.amount, 'playtime', 'playtime')
                end
            end
        end
    end
end)

---------------------------------------------------------------- decay
local function decay()
    local d = Config.Decay
    local period = d.Days * DAY
    local now = os.time()
    for _, t in ipairs(Config.Tracks) do
        local fall, heal = t.decay and t.decay.fall or 0, t.decay and t.decay.heal or 0
        if fall > 0 or heal > 0 then
            -- Whole periods since the last time; the clock moves forward by exactly those periods.
            MySQL.update.await([[UPDATE rsg_reputation SET
                points = CASE WHEN points > 0 THEN GREATEST(0, points - ? * FLOOR((? - CAST(decayed AS SIGNED)) / ?))
                              WHEN points < 0 THEN LEAST(0, points + ? * FLOOR((? - CAST(decayed AS SIGNED)) / ?)) ELSE points END,
                decayed = decayed + ? * FLOOR((? - CAST(decayed AS SIGNED)) / ?)
                WHERE track = ? AND points <> 0 AND decayed > 0 AND ? - CAST(decayed AS SIGNED) >= ?]],
                { fall, now, period, heal, now, period, period, now, period, t.id, now, period })
        end
    end
    -- Refresh the live copies from the database.
    local ids = {}
    for src in pairs(Cache) do ids[#ids + 1] = src end
    for _, src in ipairs(ids) do
        local c = Cache[src]
        if c then
            for _, row in ipairs(MySQL.query.await('SELECT track, points FROM rsg_reputation WHERE citizenid = ?', { c.cid }) or {}) do
                if trackById[row.track] then c.points[row.track] = row.points end
            end
            publish(src)
        end
    end
end

CreateThread(function()
    runSql()
    MySQL.update('DELETE FROM rsg_reputation_log WHERE created < ?', { os.time() - Config.HistoryKeepDays * DAY })
    -- Players already online when the resource (re)starts.
    for _, id in ipairs(GetPlayers()) do
        local src = tonumber(id)
        local data = src and core:GetPlayerData(src)
        if data then loadPlayer(src, data) end
    end
    if Config.Decay.enabled then
        while true do
            decay()
            Wait(Config.Decay.CheckMinutes * 60000)
        end
    end
end)

---------------------------------------------------------------- staff commands
local function say(src, msg)
    if src == 0 then print('[rsg-reputation] ' .. msg) else exports['rsg-core']:Notify(src, msg, 'info') end
end
local function allowed(src) return src == 0 or IsPlayerAceAllowed(src, Config.Ace) end
local function auditAdmin(src, action, target, details)
    local name = src == 0 and 'console' or (GetPlayerName(src) or '?')
    MySQL.insert('INSERT INTO rsg_admin_logs (admin, license, action, target, details, created) VALUES (?, ?, ?, ?, ?, ?)',
        { name, src == 0 and 'console' or (GetPlayerIdentifierByType(src, 'license2') or GetPlayerIdentifierByType(src, 'license') or ''), action, tostring(target):sub(1, 120), tostring(details):sub(1, 500), os.time() })
    if Config.LogAdmin then
        core:Log('reputation', action, { src = src > 0 and src or nil, title = 'Admin action: ' .. action, level = 'admin', fields = {
            { name = 'Target', value = tostring(target) }, { name = 'Details', value = tostring(details), inline = false } } })
    end
end

local function target(src, idText)
    local id = math.tointeger(tonumber(idText))
    local c = id and Cache[id]
    if not c then say(src, L('rep_admin_no_player')) return end
    return id, c
end

RegisterCommand('repadd', function(src, args)
    if not allowed(src) then return end
    local id, c = target(src, args[1])
    if not id then return end
    local track, amount = args[2], math.tointeger(tonumber(args[3]))
    if not trackById[track] then return say(src, L('rep_admin_bad_track', tostring(track))) end
    if not amount or amount == 0 then return say(src, L('rep_admin_usage_add')) end
    change(id, track, amount, 'admin', 'admin', true)
    local p = c.points[track] or 0
    say(src, L('rep_admin_done', c.name, L('track_' .. track), tostring(p), L(levelKey(levelAt(p).level))))
    auditAdmin(src, 'reputation:add', c.name, ('%s %+d -> %d'):format(track, amount, p))
end, false)

RegisterCommand('repset', function(src, args)
    if not allowed(src) then return end
    local id, c = target(src, args[1])
    if not id then return end
    local track, points = args[2], math.tointeger(tonumber(args[3]))
    if not trackById[track] then return say(src, L('rep_admin_bad_track', tostring(track))) end
    if not points then return say(src, L('rep_admin_usage_set')) end
    change(id, track, clamp(points, -Config.MaxPoints, Config.MaxPoints) - (c.points[track] or 0), 'admin', 'admin', true)
    local p = c.points[track] or 0
    say(src, L('rep_admin_done', c.name, L('track_' .. track), tostring(p), L(levelKey(levelAt(p).level))))
    auditAdmin(src, 'reputation:set', c.name, ('%s = %d'):format(track, p))
end, false)

RegisterCommand('represet', function(src, args)
    if not allowed(src) then return end
    local id, c = target(src, args[1])
    if not id then return end
    local which = args[2] or 'all'
    if which ~= 'all' and not trackById[which] then return say(src, L('rep_admin_bad_track', tostring(which))) end
    for _, tid in ipairs(trackList) do
        if which == 'all' or which == tid then change(id, tid, -(c.points[tid] or 0), 'admin', 'admin', true) end
    end
    say(src, L('rep_admin_reset', c.name))
    auditAdmin(src, 'reputation:reset', c.name, which)
end, false)

RegisterCommand('repcheck', function(src, args)
    if not allowed(src) then return end
    local id, c = target(src, args[1])
    if not id then return end
    say(src, c.name)
    for _, tid in ipairs(trackList) do
        local p = c.points[tid] or 0
        say(src, L('rep_admin_line', L('track_' .. tid), tostring(p), L(levelKey(levelAt(p).level))))
    end
end, false)
