# Loot Your Real

A small addon for **WoW Forever** (game version 1.60.x, interface `16001`).

When a boss that drops a **Tarnished Undermine Real** dies, a glowing reminder appears in the middle
of your screen and stays there until the Real is yours. No more leaving a dungeon and realising you
never looted it.

## What it does
- **A reminder you can't miss:** the Real's own picture with a pulsing glow, "LOOT YOUR REAL", the
  boss's name, and a warning sound.
- **Gone when you loot:** it disappears the moment the Real reaches you.
- **Once a day per boss:** a boss you already looted today does not remind you again until the
  daily reset.
- **Never in the way:** clicks pass through it, so you can loot a corpse standing behind it.
- **Several bosses:** if more than one Real is waiting, it names the latest and shows how many more.

## Where it works
Blackrock Depths, Blackrock Spire, Dire Maul, Scholomance, Stratholme, Sunken Temple, Shaper's
Terrace and Blackmaw Hold. If you ever loot a Real in another dungeon, that dungeon is remembered and
reminds you from then on.

It knows the 79 bosses that hold a Real on Forever, so a boss without one stays quiet. If a listed
boss has none for you this time, the reminder goes away by itself when you open its corpse. You can
also send it away yourself:
- **right-click** the small line under the reminder to put it away for today;
- **shift + right-click** it to never be reminded about that boss again.

## Commands
- `/lyr` opens the options: size, position, bounce, sound and which sound.
- `/lyr test` shows the reminder for a few seconds.
- `/lyr move` unlocks it to drag; again to lock.
- `/lyr sound` turns the sound on or off.
- `/lyr bounce` makes the coin bounce, or stops it.
- `/lyr stone` turns the automatic yes for Corruptor's Scourgestone rolls on or off.
- `/lyr reset` puts it back in the middle and forgets the bosses you skipped.

## Install
Unzip into `World of Warcraft\_forever_\Interface\AddOns` so that you have
`Interface\AddOns\LootYourReal\LootYourReal.toc`, then restart the game.

## License
See `LICENSE`. Made by Tk Deadeye.
