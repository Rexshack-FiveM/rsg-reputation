# rsg-reputation documentation

> **For FiveM for GTA V Enhanced only.** Nothing here has been tested in game.

## Overview
Reputation is a number of points per character and track. The server owns it: the screen only reads, and every change comes from a server export, a staff command or a commendation. Players never send points.

## Requirements
rsg-core (callbacks, locale, character data, logging) and oxmysql. rsg-target and rsg-anticheat are optional.

## Tracks and levels
- `Config.Tracks`: `citizen`, `business`, `street`, `law` by default. Each has an `icon`, a `leaderboard` flag and `decay = { fall, heal }`. Add a track by adding an entry and the locale keys `track_<id>` and `track_<id>_desc` in all 10 files.
- Points are clamped to `-Config.MaxPoints .. Config.MaxPoints` (5000).
- `Config.Levels`: level numbers -3 to 5 with the points where each starts (-5000, -1000, -500, -100 (level 0, where everyone starts, up to 99), 100, 300, 700, 1500, 3000). Titles are the locale keys `level_<n>` (`level_n1` for -1).
- The levels of a player are also published in the state bag `rsg_rep` (`{ citizen = 1, business = 0, ... }`) so client scripts can read them.

## Perks
`Config.Perks[name] = { track, level }`. A perk is a named yes/no that other scripts check with `HasPerk`; this resource does not give anything itself. The label is the locale key `perk_<name>`. Defaults: `blackmarket` (street 2), `trader` (business 2), `hero` (citizen 3), `deputy` (law 2).

## Server exports
All take the server id except `AddByCitizenId`. Tracks are validated; a player without a loaded character gets `nil` or `false`.
| Export | Returns |
| --- | --- |
| `Get(src, track)` | points |
| `GetLevel(src, track)` | level number |
| `HasLevel(src, track, minLevel)` | true when the level is at least `minLevel` |
| `GetAll(src)` | `{ track = { points, level } }` |
| `HasPerk(src, name)` | true when the perk's level is reached |
| `Add(src, track, amount, reason, by)` | the change that was applied, and the new points |
| `Remove(src, track, amount, reason, by)` | likewise (amount is a positive number) |
| `Set(src, track, points, reason, by)` | true; not limited by the daily budget, for staff tools |
| `AddByCitizenId(citizenid, track, amount, reason, by)` | works on an offline character too (uses the live copy when online) |

`reason` is a short word that is stored and shown in the history (the locale key `reason_<reason>` is used when it exists). `by` defaults to the calling resource.

Event: `rsg-reputation:server:levelChanged (src, track, newLevel, oldLevel)`.

### Limits on Add and Remove
One call changes a track by at most `Config.MaxChange` (100). A character can gain at most `Config.DailyGain` and lose at most `Config.DailyLoss` (250 each) per track in 24 hours; a change is cut down to what is left of the budget. Staff commands and `Set` are never limited. The budget is rebuilt from `rsg_reputation_log` when the character loads, so a restart does not reset it.

## Commendations
`Config.Commend` (`/commend <id>` and the target menu). The server checks that both characters are loaded, that they are not the same person, that they are within `distance` metres (from server-side positions; a request from too far away is reported to rsg-anticheat as `reputation_commend`), the cooldown, `perDay` and `pairHours`. The limits count `actor` in `rsg_reputation_log`, so they survive restarts. Even when the receiver has reached the daily budget the commendation is recorded, so it still counts against the giver.

## Time well spent
`Config.Playtime`: every `minutes` online gives `amount` points in the track (reason `playtime`, under the daily limits).

## Honest work
The player jobs give Citizen points when a piece of work is finished and paid. The amounts are set in each job's own config:
| Job | Points | Reason |
| --- | --- | --- |
| rsg-taxi | 2 per fare or phone booking | `job_taxi` |
| rsg-pizza | 1 per pizza, 2 extra for a load delivered hot | `job_pizza` |
| rsg-newspaper | 2 for a round with half of the papers delivered, 4 with all of them | `job_newspaper` |
| rsg-forklift | 3 per five vans, 1 extra when every van had one kind of goods | `job_forklift` |
| rsg-armouredvan | 1 per delivery, 1 extra for a load that arrived in good condition | `job_armouredvan` |
| rsg-medcourier | 2 for a load with half of it delivered in time, 4 with all of it | `job_medcourier` |
| rsg-bounty | 3 per target handed over alive, 1 extra when unharmed | `job_bounty` |
| rsg-tow | 3 per car, 1 extra when towed carefully | `job_tow` |
| rsg-salvage | 3 per load sold, 1 extra for a full load | `job_salvage` |
| rsg-garbage | 3 per round, 1 extra when at least 90% was sorted right | `job_garbage` |
| rsg-medic | 3 per revived player | `job_medic` |
| rsg-firefighter | 3 per finished call | `job_firefighter` |
| rsg-mechanic | 3 per player's car or workshop car, 2 per breakdown | `job_mechanic` |
| rsg-realestate | 3 per home sold or rented out, also to an AI client; 1 per other viewing | `job_realestate` |
| rsg-police | 3 per callout or player sent to prison, in the `citizen` and `law` tracks | `job_police` |
| rsg-business | 3 per supply run, 1 extra when careful, 2 for stopping a robbery or attack. Goes to the `business` track | `job_bar` |

## Crime
A finished raid in rsg-stashhouse gives 5 `street` points and takes 5 `citizen` points (`Config.Reputation` there). Reason: `crime_stashhouse`.

A finished robbery in rsg-storerobbery gives 2 `street` points and takes 2 `citizen` points (`Config.Reputation` there). Reason: `crime_storerobbery`.

The first deal with each dealer a day in rsg-streetdealer gives 2 `street` points and takes 2 `citizen` points (`Config.Reputation` there). Reason: `crime_streetdealer`.

Every full round of a drug lab (rsg-drugs: 9 beds of weed, 2 tanks of meth, 4 tables of cocaine or 3 batches of acid) gives 2 `street` points and takes 2 `citizen` points (`Config.Reputation` there). Reason: `crime_drugs`.

A finished robbery in rsg-securityvan gives 5 `street` points and takes 5 `citizen` points (`Config.Reputation` there). Reason: `crime_securityvan`.

A car handed in with rsg-cartheft gives 3 `street` points and takes 3 `citizen` points (`Config.Reputation` there). Reason: `crime_cartheft`. Its premium cars need `street` level 1.

Everybody who is paid for a heist with rsg-casinoheist gets 15 `street` points and loses 15 `citizen` points (`Config.Reputation` there). Reason: `crime_casinoheist`. The leader needs `street` level 1.

Everybody who is paid for jewels with rsg-jewelheist gets 8 `street` points and loses 8 `citizen` points (`Config.Reputation` there). Reason: `crime_jewelheist`.

Everybody who is paid for the Paleto Bay bank heist (rsg-paletoheist) gets 10 `street` points and loses 10 `citizen` points, once per heist (`Config.Reputation` there). Reason: `crime_paletoheist`.

## Decay
`Config.Decay` (`Days`, `CheckMinutes`) and `decay = { fall, heal }` per track. Every `Days` days, positive points fall by `fall` and negative points rise by `heal`, never past zero. Whole missed periods are applied together, based on the `decayed` column; the clock of a row starts when it first leaves zero. Online players are refreshed after each pass.

## Screen
`/reputation` (`Config.Command`, optional key `Config.OpenKey`). Standing (cards with level, points and progress, then perks), History (`Config.HistoryRows`), Leaderboard (tracks with `leaderboard = true`, cached for `Config.Leaderboard.cacheSeconds`). Gains show a `+`, losses a `-` and use teal and orange, never colour alone. Push-to-talk keeps working while it is open.

## Staff commands
Permission `Config.Ace` (`rsg.admin`; the server console always works).
- `/repadd <id> <track> <amount>`: add or take (negative) points.
- `/repset <id> <track> <points>`: set points.
- `/represet <id> [track]`: reset one track or all.
- `/repcheck <id>`: show all tracks.
Each change is written to `rsg_admin_logs` and the Discord channel (`Config.LogAdmin`).

## Database
`rsg_reputation (citizenid, track, points, name, decayed, updated)` and `rsg_reputation_log (id, citizenid, track, delta, points_after, reason, source, actor, capped, created)`. Created on start; `sql/rsg-reputation.sql` is the manual import (also run by the txAdminRecipe). History older than `Config.HistoryKeepDays` is deleted on start. Rows are deleted when a character is deleted (`rsg-core:server:characterDeleted`).

## Security
- Every change happens on the server; the NUI callbacks only open the screen and read the leaderboard (server callbacks are rate limited by rsg-core).
- Track names, amounts and ids are validated; changes are clamped; the daily budget is reserved before the database write so two calls at once cannot both pass.
- Per-player state is cleared on `playerDropped` and `rsg-core:server:playerUnloaded` (Enhanced reuses server ids).

## Discord log
Channel `reputation`: `set rsg_webhook_reputation "..."`. Events: `level`, `change` (at least `Config.LogMin`), `commend`, and the staff actions `reputation:add`, `reputation:set`, `reputation:reset`. Switches: `Config.LogLevelChanges`, `Config.LogMin`, `Config.LogAlert`, `Config.LogCommend`, `Config.LogAdmin`.

## Known limitations
- Untested in game. The rsg-target player option assumes `onSelect` receives the targeted ped as `data.entity`.
- The leaderboard shows the character name stored with the points; names of characters that never logged in since the resource was added are empty.
- Only the jobs below give reputation so far. Wire other resources with `Add` and `Remove`.

## 1.2.4: fixes

- A player who leaves while their reputation loads no longer stays in memory under a server id that is used again.

## 1.2.14: fixes

- Code cleaned up.

## 1.2.20: hunting
An animal skinned with a licence in rsg-hunting gives 1 `citizen` point, a perfect hide 1 more. Reason: `job_hunting`. Without a licence it takes 2 `citizen` points and gives 1 `street` point. Reason: `crime_poaching`. Set in `Config.Reputation` there.

## 1.2.21: chop shop
A car taken apart completely in rsg-chopshop gives 3 `street` points and takes 3 `citizen` points (`Config.Reputation` there). Reason: `crime_chopshop`.

## Support
- https://buymeacoffee.com/rexshack
- https://rexshack.tebex.store

## Notifications (1.1.0)
Messages to the player now use rsg-core's notification system (needs rsg-core 2.11.0 or newer): each one has a type (info, success, warning or error) and, where it helps, an icon, and players can review them with `/notifications` or silence the quiet ones with `/dnd`. No settings or behaviour changed.

## 1.2.22: weapons plant
A delivery for rsg-weaponplant gives 2 `citizen` points (`job_weaponplant`). Robbing its van gives 3 `street` points and takes 3 `citizen` points, once for each van (`crime_weaponrun`). Set in `Config.Reputation` there.

## 1.2.23: import and export company
A finished trip for rsg-importexport gives 2 `citizen` points (`job_importexport`), at most once every 10 minutes. Set in `Config.Reputation` there.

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

## 1.3.3: car wash
A pickup job for rsg-carwash gives 2 `citizen` points (`job_carwash`). Having $1,000 or more of dirty money washed gives 1 `street` point and takes 1 `citizen` point (`crime_carwash`), at most once an hour. Set in `Config.Reputation` there.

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
