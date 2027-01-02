# rsg-reputation

> **For FiveM for GTA V Enhanced only.** Not tested on a live server.

A player reputation system. Every character has a standing in four tracks (Citizen, Trader, Street, Law). Points decide a level from Despised to Legendary, levels unlock perks that other scripts can check, and the screen shows your standing, history and the leaderboard.

- Type **/reputation** to open your standing: points, level, progress to the next level, perks and your latest changes.
- **Commend** a player standing near you with **/commend <id>** (or hold the target key on them and choose "Commend") to give them a little Citizen reputation. Limits stop farming: 3 people a day, the same person once a day.
- Honest work earns Citizen reputation: taxi fares, pizza deliveries, newspaper rounds, forklift work, armoured van and medicine deliveries, bounties, towed cars, salvage dives, garbage rounds, revived players, fire department calls, repaired cars, sold homes, licensed hunting (rsg-hunting), licensed fishing (rsg-fishing) and police work (which also counts for the law track) (rsg-taxi, rsg-pizza, rsg-newspaper, rsg-forklift, rsg-armouredvan, rsg-medcourier, rsg-bounty, rsg-tow, rsg-salvage, rsg-garbage, rsg-medic, rsg-firefighter, rsg-mechanic, rsg-realestate, rsg-police). Work for a player owned bar earns reputation in the business track (rsg-business).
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

## 1.2.27: Kortz Center heist
Everybody who is paid for a heist with rsg-kortzheist gets 15 `street` points and loses 15 `citizen` points (`Config.Reputation` there). Reason: `crime_kortzheist`. The leader needs `street` level 1.

## 1.3.0: firefighter job
History text for `job_firefighter` (rsg-firefighter) in all ten languages.

## 1.3.1: getaway driver
A thief brought to the safehouse with rsg-getaway gives 3 `street` points and takes 3 `citizen` points; driving a player away from a store robbery gives 1 and takes 1 (`Config.Reputation` and `Config.StoreDriver` there). Reason: `crime_getaway`. Its hot jobs need `street` level 1.

## 1.3.2: newspaper round and forklift jobs
History texts for `job_newspaper` (rsg-newspaper) and `job_forklift` (rsg-forklift) in all ten languages.

## 1.3.4: weed shop
A delivery round for rsg-weedshop gives 2 `citizen` points (`job_weedshop`). Selling 20 or more bags without papers there at once gives 1 `street` point and takes 1 `citizen` point (`crime_weedshop`), at most once an hour. Set in `Config.Reputation` there.

## 1.3.5: helicopter tours
A finished tour for rsg-helitours gives 2 `citizen` points (`job_helitours`). Set in `Config.Reputation` there.

## 1.3.6: armoured van and medicine courier jobs
History texts for `job_armouredvan` (rsg-armouredvan) and `job_medcourier` (rsg-medcourier) in all ten languages.

## 1.3.7: weapon smuggling
Every weapon sold to the buyer of rsg-smuggling gives 1 `street` point and takes 1 `citizen` point (`Config.Reputation` there). Reason: `crime_smuggling`. Its bigger drops need `street` level 1 and 2.

## 1.3.8: street races
Finishing an illegal street race of rsg-races with two or more racers gives 1 `street` point and takes 1 `citizen` point (`Config.Reputation` there). Reason: `crime_race`. The other races change nothing.

## 1.3.9: fix
The standing and ranking pages no longer show the word "null" when there are no perks or rankings to show.

## 1.3.10: outdoor weed
Every plant harvested in rsg-outdoorweed gives 1 `street` point and takes 1 `citizen` point (`Config.Reputation` there). Reason: `crime_outdoorweed`.

## 1.3.11: ATM robberies
Money brought away in rsg-atmrobbery gives 3 `street` points and takes 3 `citizen` points (`Config.Reputation` there). Reason: `crime_atmrobbery`.

## 1.3.12: bounty hunting job
Targets handed over alive in rsg-bounty give 3 `citizen` points, 1 more when unharmed (`Config.Reputation` there). Reason: `job_bounty`. Dangerous contracts need citizen level 1.

## License
Copyright (C) 2026 RexShack. Released under the [GNU General Public License v3.0](LICENSE) (GPLv3).
