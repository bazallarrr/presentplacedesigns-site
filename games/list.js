// The list of games in the arcade.
// Used by the menu (index.html) AND the offline cache (sw.js).
// When a game is added or changed: add/update its entry and bump VERSION.
self.ARCADE_VERSION = 26;

self.ARCADE_GAMES = [
  {
    file: "bubble-pop.html",
    name: "Bubble Pop",
    emoji: "🫧",
    colour: "#4FC3F7",
    by: "Starter game",
    added: "2026-11-28"
  },
  {
    file: "unicorn-stars.html",
    name: "Unicorn Stars",
    emoji: "🦄",
    colour: "#AB47BC",
    by: "Made by my daughter",
    added: "2026-11-28"
  },
  {
    file: "space-kitty.html",
    name: "Space Kitty",
    emoji: "🐱",
    colour: "#3949AB",
    by: "Made by my daughter",
    added: "2026-11-28"
  },
  {
    file: "cake-castle.html",
    name: "Cake Castle",
    emoji: "🎂",
    colour: "#E84A72",
    by: "Made by my daughter",
    added: "2026-11-29"
  },
  {
    // grown-ups only: hidden from the menu. Long-press the arcade title to open it.
    file: "dart-face.html",
    name: "Dart Face",
    emoji: "🎯",
    colour: "#5D4037",
    by: "Grown-ups",
    added: "2026-12-07",
    hidden: true
  },
  {
    // family game cast to the TV: hidden from the kids' menu, built as its own app.
    file: "christmas-bingo.html",
    name: "Christmas Bingo",
    emoji: "🎄",
    colour: "#C62828",
    by: "Family",
    added: "2026-12-11",
    hidden: true,
    appOnly: true, // never on the website (so not on the kids' tablet browser): phone app only
    orient: "landscape",
    mic: true
  },
  {
    file: "happy-paws.html",
    name: "Happy Paws",
    emoji: "🐾",
    colour: "#E05A9A",
    by: "Family",
    added: "2026-12-12",
    orient: "any"
  },
  {
    file: "bin-day-hero.html",
    name: "Bin Day Hero",
    emoji: "🚛",
    colour: "#2F9A5C",
    by: "Family",
    added: "2026-12-16",
    orient: "landscape"
  },
  {
    file: "fairview-fixers.html",
    name: "Fairview Fixers",
    emoji: "🔨",
    colour: "#1F6F5C",
    by: "Family",
    added: "2026-12-17",
    hidden: true, // grown-ups' game: hold the arcade title to open it
    orient: "landscape"
  },
  {
    file: "orrible-little-men.html",
    name: "You 'Orrible Little Men!",
    emoji: "🪖",
    colour: "#4F5D2F",
    by: "Family",
    added: "2026-12-28",
    hidden: true, // grown-ups' game
    appOnly: true, // phone app only, never on the website
    orient: "landscape"
  },
  {
    file: "tonys-retirement.html",
    name: "Tony's Retirement Plan",
    emoji: "🔨",
    colour: "#3F7A4A",
    by: "Family",
    added: "2026-12-29",
    hidden: true, // grown-ups' game
    appOnly: true, // phone app only, never on the website
    orient: "landscape"
  }
];
