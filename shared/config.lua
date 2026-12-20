Config = {}

-- Reputation is a number of points per track. Points are clamped to -MaxPoints .. MaxPoints and decide the level (Config.Levels).
-- Other resources change it with the server exports (see DOCS.md): Add, Remove, Set, Get, GetLevel, HasLevel, HasPerk, GetAll.
Config.MaxPoints = 5000

-- The tracks. id is the key used by exports and the database; the player-facing text is the locale keys track_<id> and track_<id>_desc.
-- icon is one of: users, coins, mask, shield (drawn by the screen). leaderboard = true lists the top players of the track.
-- decay: points lost per Config.Decay.Days when positive (use it or lose it), and points regained per period when negative (people forget).
Config.Tracks = {
    { id = 'citizen',  icon = 'users',  leaderboard = true,  decay = { fall = 10, heal = 15 } },
    { id = 'business', icon = 'coins',  leaderboard = true,  decay = { fall = 10, heal = 15 } },
    { id = 'street',   icon = 'mask',   leaderboard = false, decay = { fall = 15, heal = 10 } },
    { id = 'law',      icon = 'shield', leaderboard = false, decay = { fall = 10, heal = 20 } },
}

-- Levels: the highest entry whose points are reached. The title is the locale key level_<n> (negative numbers use level_n<number>).
-- Level 0 is where everybody starts. Other resources check levels with HasLevel(src, track, level).
Config.Levels = {
    { level = -3, at = -5000 }, -- at is where a level starts, so this one covers everything below -1000
    { level = -2, at = -1000 },
    { level = -1, at = -500 },
    { level = 0,  at = -100 },
    { level = 1,  at = 100 },
    { level = 2,  at = 300 },
    { level = 3,  at = 700 },
    { level = 4,  at = 1500 },
    { level = 5,  at = 3000 },
}

-- Perks are named flags other resources can check with HasPerk(src, name). They only say who qualifies; the resource that asks decides
-- what it gives (a shop opening a hidden stock, a job that needs trust). The label is the locale key perk_<name>.
Config.Perks = {
    blackmarket = { track = 'street',   level = 2 },
    trader      = { track = 'business', level = 2 },
    hero        = { track = 'citizen',  level = 3 },
    deputy      = { track = 'law',      level = 2 },
}

-- Safety limits for resources that give reputation. A change is cut down to what is left of the daily budget of that track;
-- the reason 'admin' (staff commands) is never limited.
Config.MaxChange = 100  -- most one call can change a track
Config.DailyGain = 250  -- most a character can gain in a track in 24 hours
Config.DailyLoss = 250  -- most a character can lose in a track in 24 hours

-- Points move towards zero over time (see decay in Config.Tracks). Checked every CheckMinutes; a period is Days long.
Config.Decay = { enabled = true, Days = 7, CheckMinutes = 30 }

-- Time well spent: online time earns a little reputation.
Config.Playtime = { enabled = true, minutes = 60, track = 'citizen', amount = 2 }

-- Commendations: a player thanks someone nearby (/commend <id>, or the target menu on a player).
Config.Commend = {
    enabled = true,
    track = 'citizen',
    amount = 5,
    distance = 6.0,   -- metres between the two players (checked on the server)
    perDay = 3,       -- how many people one character can commend per 24 hours
    pairHours = 24,   -- the same person can be commended again after this many hours
    cooldown = 5000,  -- ms between two attempts
}

Config.Command = 'reputation'   -- opens the screen (false for none)
Config.OpenKey = false          -- a key mapping such as 'F7' (players can rebind it), or false
Config.UseTarget = true         -- rsg-target on players for "Commend" (needs rsg-target running)
Config.Ace = 'rsg.admin'        -- permission for /repadd, /repset, /represet and /repcheck

Config.Notify = true            -- tell the player when a track changes
Config.NotifyMin = 1            -- smallest change that is announced (level changes always are)
Config.HistoryRows = 15         -- history lines in the screen
Config.HistoryKeepDays = 30     -- older history is deleted when the resource starts
Config.Leaderboard = { rows = 10, cacheSeconds = 60 }

-- Discord log (rsg-core webhook channel "reputation").
Config.LogLevelChanges = true   -- a track reaching a new level
Config.LogMin = 50              -- log any single change of at least this many points
Config.LogAlert = 250           -- changes this big get the alert level
Config.LogCommend = true
Config.LogAdmin = true          -- staff commands (also written to rsg_admin_logs)
