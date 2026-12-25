# rsg-reputation

> **For FiveM for GTA V Enhanced only.** Not tested on a live server.

A player reputation system. Every character has a standing in four tracks (Citizen, Trader, Street, Law). Points decide a level from Despised to Legendary, levels unlock perks that other scripts can check, and the screen shows your standing, history and the leaderboard.

- Type **/reputation** to open your standing: points, level, progress to the next level, perks and your latest changes.
- **Commend** a player standing near you with **/commend <id>** (or hold the target key on them and choose "Commend") to give them a little Citizen reputation. Limits stop farming: 3 people a day, the same person once a day.
- Honest work earns Citizen reputation: taxi fares, pizza deliveries, towed cars, salvage dives, garbage rounds, revived players, repaired cars, sold homes, licensed hunting (rsg-hunting), licensed fishing (rsg-fishing) and police work (which also counts for the law track) (rsg-taxi, rsg-pizza, rsg-tow, rsg-salvage, rsg-garbage, rsg-medic, rsg-mechanic, rsg-realestate, rsg-police). Work for a player owned bar earns reputation in the business track (rsg-business).
- Crime raises Street reputation and costs Citizen reputation: stash house raids (rsg-stashhouse), store robberies (rsg-storerobbery), security vans (rsg-securityvan), cars stolen to order (rsg-cartheft), cars taken apart in the chop shop (rsg-chopshop), the casino heist (rsg-casinoheist), the jewel store heist (rsg-jewelheist), the Paleto Bay bank heist (rsg-paletoheist), making drugs (rsg-drugs) selling to street dealers (rsg-streetdealer) and poaching (rsg-hunting).
- Online time earns a little Citizen reputation. Points slowly drift back towards zero (good names fade if not kept up, bad names are forgotten).
- Staff: **/repadd**, **/repset**, **/represet** and **/repcheck** (permission `rsg.admin`).
- Other scripts give or take reputation with the server exports (see DOCS.md), for example `exports['rsg-reputation']:Add(src, 'business', 5, 'delivery')`.

## Install
1. Requires rsg-core and oxmysql. Add `ensure rsg-reputation` to server.cfg after them.
2. The tables `rsg_reputation` and `rsg_reputation_log` are created automatically on start. To import them by hand, use `sql/rsg-reputation.sql`.
3. Edit `shared/config.lua` for tracks, levels, perks, daily limits, decay, playtime, commendations and logging.

Language: `setr rsg_locale "en"` (en, de, el, es, fr, ja, nl, pl, pt-br, ro).

See DOCS.md for details.

## Discord log
Uses the shared webhook system of rsg-core, channel `reputation`. Set `set rsg_webhook_reputation "https://discord.com/api/webhooks/..."` (or the default `set rsg_webhook`) in server.cfg. Nothing is sent until a webhook is set.
Logged: a track reaching a new level (`Config.LogLevelChanges`), any single change of at least `Config.LogMin` points (alert level from `Config.LogAlert`), commendations (`Config.LogCommend`) and staff commands (`Config.LogAdmin`, also written to `rsg_admin_logs`).

## Target
With rsg-target running, hold the target key (Left Alt), aim at another player and choose "Commend". `/commend <id>` always works.

## 1.2.4: fixes

- A player who leaves while their reputation loads no longer stays in memory under a server id that is used again.

## 1.2.14: fixes

- Code cleaned up.

## Support
- https://buymeacoffee.com/rexshack
- https://rexshack.tebex.store

## Notifications (1.1.0)
Messages to the player now use rsg-core's notification system (needs rsg-core 2.11.0 or newer): each one has a type (info, success, warning or error) and, where it helps, an icon, and players can review them with `/notifications` or silence the quiet ones with `/dnd`. No settings or behaviour changed.

## 1.2.24: fixes
- A key bound to the reputation page no longer opens it while you type on another page.

## 1.2.25: gangs
Winning a hit for rsg-gangs gives 2 `street` points and takes 2 `citizen` points; winning a takeover gives 5 and takes 5 (`crime_gangs`). Set in `Config.Reputation` there.

## 1.2.26: fishing
Every 4th fish caught with a licence in rsg-fishing gives 1 `citizen` point, and so does letting a protected fish go. Reason: `job_fishing`. Keeping a protected fish takes 2 `citizen` points and gives 1 `street` point. Reason: `crime_poaching`. Set in `Config.Reputation` there.
