# Changelog

## 0.2.7
- New: after you roll Need or Greed on a Corruptor's Scourgestone, the "are you sure" question is
  answered yes for you. Only that item; everything else still asks, and it never rolls for you. On
  unless you turn it off under "Loot rolls" in /lyr (or type /lyr stone).

## 0.2.6
- New: the coin can bounce. Tick "Bounce the coin" in /lyr (or type /lyr bounce). Off unless you
  turn it on.

## 0.2.5
- New: pick the reminder's sound. In /lyr, the button under "Sound when it comes up" goes to the
  next sound with each click and plays it: Raid warning, Auction house opens, Auction house closes,
  Gold coins, Coin purse, Quest complete.
- Fixed: the once per boss per day list is now kept by the character itself, so two characters
  whose names start the same no longer share one list.

## 0.2.4
- Each character gets one Real per boss per day, so the reminder now comes once per boss per day:
  kill the same boss again the same day and it stays quiet.
- That is kept for each character on its own. Another character of yours is still reminded.

## 0.2.3
- Fixed: the reminder came late for a boss whose fight the game names differently from the boss
  (Kirtonos the Herald, whose fight is just "Kirtonos"): it only came up once the loot window was
  open. A shortened name now counts as the listed boss, so the reminder is up when the boss dies.
  The same for a fight spelled a little differently ("Ras Frostwhisperer" for Ras Frostwhisper).

## 0.2.2
- The reminder now knows which bosses hold a Real: the 79 on Forever's own list. A boss that is not
  one of them (Quartermaster Zigris, for one) no longer brings the reminder up at all.
- Sunken Temple is watched too.
- Should the list ever miss a boss, nothing is lost: a Real seen in a loot window brings the
  reminder up on the spot, and that boss is remembered from then on.

## 0.2.1
- A boss that turns out to have no Real no longer leaves the reminder up: when you open that boss's
  corpse and there is no Real in it, the reminder goes away by itself.

## 0.2.0
- First public version.
- After a boss that drops a Tarnished Undermine Real dies, a glowing reminder with the Real's own
  picture and "LOOT YOUR REAL" sits in the middle of your screen, with the boss's name and a sound.
- It goes away when the Real reaches you: taken from the loot window, announced by the game, or
  counted in your currency.
- A boss you already looted today does not remind you again until the daily reset.
- Works in Blackrock Depths, Blackrock Spire, Dire Maul, Scholomance, Stratholme, Shaper's Terrace
  and Blackmaw Hold, and in any other dungeon once you have looted a Real there.
- Clicks pass through the reminder, so it never blocks looting a corpse behind it. The small line
  under it puts it away for today (right-click), or for good for that boss (shift + right-click).
- A small options window on /lyr: size, position, sound.
