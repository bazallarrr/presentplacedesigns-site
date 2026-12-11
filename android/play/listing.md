# Dart Face: Google Play store listing text

Copy each block into Play Console > Grow users > Store presence > Main store listing.
Character limits are checked by `python3` (see the bottom of this file); counts are shown in brackets.

## App name (max 30)

```
Dart Face: Pub Darts Games
```
[26]

## Short description (max 80)

```
Swipe to throw! 501, Cricket, Killer and more. Put a photo face on the board.
```
[77]

## Full description (max 4000)

```
Swipe to throw and hear the caller shout "One hundred and eighty!" 🎯

Dart Face is a pub darts game you play with one finger. Flick your dart at the board: the angle of your swipe aims it and the speed sets how high it lands. Then make it personal by putting a see-through photo face on the board, of a friend who's up for a laugh, or yourself!

🎯 REAL-FEEL THROWING
• Swipe-to-throw physics: angle aims, speed sets height
• Bounce-outs and Robin Hoods (yes, a dart in a dart)
• Three difficulty levels: Easy, Pub and Pro, with wind and hand-shake to master

🎤 THE BIG STAGE
• Walk out to a grand-final crowd with Clive the caller
• Hit 140 or 180 and Barney the Badger bursts on to celebrate
• Slow-motion replays of maximums and checkouts

😄 PUT A FACE ON IT
• Pick a photo and it sits see-through on the board
• Photos stay on your phone; nothing is uploaded

🎮 10 GAME MODES
• 10 Rounds: highest score after ten visits
• Fly-By: hit balloons, birds, UFOs, flies and golden stars, but dodge the bombs
• Round the Clock: 1 to 20 in order; doubles jump 2, trebles jump 3
• 501 and 301: Double In, Double Out or Straight Out, with checkout suggestions
• Killer: get your number, become a killer, knock out the others
• Cricket: close 15 to 20 and the bull, then score
• Shanghai: single, double and treble of the same number
• Bob's 27: practise your doubles
• Halve-It: hit the target or lose half your score
• Play legs: best of 1, 3, 5 or 7

👥 FRIENDS AND RIVALS
• Up to 4 named players, pass-and-play on one device
• Computer opponents: Pub Pete, League Lena and Pro Max

🏆 RECORDS AND STATS
• Monthly and yearly top-10 leaderboards plus a hall of fame (kept on this device)
• Stats with 3-dart average, checkout % and a heatmap of where your darts land
• Achievements to unlock
• Caller voice for the big moments

🔒 PRIVATE AND OFFLINE
• Works fully offline: the app has no internet access at all
• No ads, no accounts, no data collected
• Your photos, names and scores never leave your device

Please only use photos of people who are happy to be on your dartboard. Have fun and play nice! 🍻
```

## Notes

- No "best", "#1", "top", "free", price or ranking claims, no keyword lists, no competitor names.
  "top-10 leaderboards" describes an in-app feature, not a ranking claim.
- Do not add any "dartboard your boss / your ex" style lines, here or in screenshots.
- If the app name feels long, `Dart Face` alone (9) is fine too.
- Count check:
  `python3 -c "import re;s=open('android/play/listing.md').read();b=re.findall(r'\`\`\`\n(.*?)\n\`\`\`',s,re.S);print([len(x) for x in b])"`
