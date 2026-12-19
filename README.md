![Example](demo.png)

## Update
Please update the Sims2UIFramework to the latest version.

## Requirements

- The Sims 2 Legacy Collection / Ultimate Collection
- [TS2 Extender](https://github.com/LazyDuchess/TS2-Extender)
- [Sims2UIFramework](https://github.com/0catt/Sims2UIFramework) 0.4.8 or newer

Sims2RPC and `TS2Hook.dll` are not supported.

## Installing

Install TS2 Extender and Sims2UIFramework first. Then copy the `Lua` and `Downloads` folders from the zip into your game's folder in Documents:

- Legacy Collection: `Documents\EA Games\The Sims 2 Legacy\`
- Ultimate Collection: `Documents\EA Games\The Sims™ 2 Ultimate Collection\`

`sims2calendar_SeasonLength7_OPTIONAL.package` inside `Downloads` makes every season 7 days long. Delete it if you don't want that, or if you already use another season length mod.

## Opening the calendar

Click the calendar icon on the mod bar or press `Ctrl + M`. You can also type `calendar` in the cheat console.

## Troubleshooting

These cheats are ment to help use for reporting back issues or unstuck the calendar, in case something goes wrong

- `calendarreport` Saves a report to the log in `Lua\Sims2Calendar\logs\calendar.log`
- `calendarreset` resets the calendar state to "unstuck" it
- `calendarclear` removes all planned events and vacations
There is also buttons available in the mod bar settings, just open `Lua\Sims2UIFramework\modsettings.ini` and set this under `[sims2calendar]`:

```ini
troubleshooting = true
```

If the line isn't there, add it, or open the mod settings in game and save once.


## Known Issues

If you are experiencing bugs <b>not mentioned below</b>, please open a issue. Make sure you include screenshots, the calendar log from `Lua\Sims2Calendar\logs\calendar.log` & Sims2UIFramework.log

- If you are using TS2Hook.dll it breaks the modbar and may cause other unexpected issues, remove it before you report any issues.
- The sims filtering on the window where you select which sims to invite to a party or "trip planning" is currently not working.
- When booking a trip, the "When" section is currently useless. The trip will be scheduled for the day you selected on the calendar.


## AI Usage

- Same as Sims2UIFramework, see its [AI Policy](https://github.com/0catt/Sims2UIFramework/blob/master/ai-policy.md)

## Contribution & Reporting

Please open any bug reports or contact me directly if you find any issues with the mod. Paste screenshots and logs when possible. Thanks

## Permissions

Please don't reupload Sims2Calendar or share changed versions without asking me first. Translations and add-ons are welcome, just ask.

## Credits

- **TS2 Extender** (https://github.com/LazyDuchess/TS2-Extender) by the Amazing LazyDuchess ♥.
- **Sims2UIFramework** (https://github.com/0catt/Sims2UIFramework).
- **SimPE**, used to create and edit the calendar's `.package` file.
- **Lua 5.0**, Copyright © 1994–2006 Lua.org, PUC-Rio, released under the MIT license. The calendar runs on the game's own copy of Lua. Lua is not included in this project.
- **The Sims 2** is a trademark of Electronic Arts Inc. The party planning reuses the game's own phone party behaviours, and the icons come from the game's files.
- Special thanks to my friend [@vida](https://www.instagram.com/_vida__art_) for making the UI elements for the calendar, like the season icons & the UI recoloring

Sims2Calendar is a fan-made mod and is not affiliated with or endorsed by Electronic Arts or Maxis.
