# Game design

A rough outline that grows bit by bit.

## Idea
A multi-platform game for learning and improving at chess. It plays like the old GBA monster-collecting RPGs: the player explores a pixel-art world, but battles are chess games with the normal rules of chess.

## Look and feel
This is the most important requirement: it must look and feel like a GBA RPG.
- 240x160 pixels, scaled only by whole numbers
- 16x16 tiles, top-down view, small colour palettes
- Step-by-step movement on a grid in four directions
- Text box at the bottom, menus with a cursor, short fades and battle transitions
- Playable with D-pad, A, B, L, R, Start and Select
- Own names, art and music. Nothing is taken from Pokémon or Nintendo

## World
- **Trainers:** many difficulty levels. The first ones are very easy, later ones get harder step by step.
  On routes they challenge the player on sight. After a loss the player can go on, and come back for another game.
- **Arenas:** extra hard leaders. Each is weak to certain openings, one for each colour, which the player can learn shortly before the arena. A win gives a badge. The first arena is in Rookford. Its leader Torva is weak to the Scotch Game and the Scandinavian Defence. The second one is in Bishops Bay, where Marisol is weak to the King's Gambit and the Slav Defence. The third one is in Knightholm, where Solveig is weak to the English Opening and the King's Indian Defence.
- **Teachers:** people around the map who teach openings and strategies. All teachers of openings look the same, so the player knows them at once.
- **School:** the fixed place to learn mating patterns and the special moves: castling, en passant and promotion. The coach in the chess club teaches them.
- **Puzzles:** challenges that give money or random items.
- **Side missions:** optional tasks away from the story. In a cave on Route 1 the player pushes stones, answers riddles and solves a chess puzzle to rescue a dog. It walks behind the player from then on.
- **Shop:** sells surprise packs, battle items and three random cosmetics that change every day. Higher rarities cost more. The first shop is in Pawnfield.

## Items
- **Coins:** won games give a random number of coins. All trainers of an area give the same, later areas give more, and arena leaders give the most. Each puzzle gives coins once, and more if it takes more moves. Losses cost nothing.
- **Bag:** in the start menu. It shows the coins and items. Items are files in `src/items/`.
- **Surprise packs:** give a random new cosmetic when the player opens them in the bag.
- **Key items:** open doors and new regions, and are earned at certain points of the story. The first one is the letter of the talent scout, earned with the win against Vera.
- **World map:** a present of the teacher after the win against Vera. In the bag the player puts it on Select, which opens it. Cities are squares and routes are lines, and unknown places are grey. The places are files in `src/world_map/places/`.
- **Cosmetics:** chess pieces, board styles and clothing accessories in different rarities. They only change the look. Wins and puzzles give one at random, stronger opponents more often. The player never gets one twice and uses them in the bag, one of each kind.
- **Battle items:** help in games, but not in lessons and puzzles. Start opens the menu with them. An item that cannot help is not used up.
  - **Drawback:** takes back the last move of the player and the answer to it.
  - **Hint:** the engine shows the best move.
  - **Spyglass:** shows the biggest threat, which is the best move of the opponent if it were their turn.
  - **X-ray goggles:** colour each square by who reaches it with more pieces, and show how many. They work until the player moves.
  - **Smelly cheese:** the opponent plays its next move carelessly.
  - **Lucky coin:** a win gives twice the coins.

## Chess engine
The game uses its own engine, written in GDScript on top of the rules in `src/chess/`. It plays the opponents and gives the hints.
- Opponents come in tiers: beginner, novice, club, expert and master. A tier is a file in `src/chess/opponents/`.
- Each move takes a random time, up to 5 seconds for the master. Quick moves are more often mistakes, slow ones are better.
- The tiers are fixed points. A trainer can have its own file with values in between, so the game gets harder step by step. The best friend is far below the beginner.
- Openings are files in `src/chess/openings/`. Each belongs to white or black. An opponent plays its own ones, and walks into those it is weak against when the player uses them. After such an opening it says a line and plays worse for the rest of the game.
- The player gets white or black at random, unless the opponent has a fixed colour. As black, the player sees the board turned around.
- The last move is always marked. On their turn, the player looks at earlier positions with L and R.
- An opponent who is far behind may give up before a move. The chance is almost zero for a missing bishop or knight, and grows with every further piece.
- Opponents react when they lose or win a piece for free. Most share the lines in `src/chess/lines.tres`. Pip, Vera and the leaders have their own ones in `src/chess/lines/`.
- It runs on every platform without native builds.
- It can play as weakly as a beginner, make human-like mistakes and be weak against certain openings.
- It will not reach the strength of Stockfish. If it gets too slow or too weak, its slow parts can move to native code.
- Stockfish is not used. Its GPL licence affects distribution and app stores.

## Story
1. **Small town.** The player's best friend tells them about a game called chess and plays against them. The friend is really bad, which motivates the player to get into it. The friend is called Pip. The story goes on after the first win against Pip. Then Pip goes home, and turns up near the end of every route to ask for another game. Pip gets stronger each time.
2. **School days.** Each day has one class, such as maths or chemistry. Answering 3 simple questions passes it. Then comes the chess club, where the player freely learns openings or plays other students. There is one match per day. After it the player can go to bed, which starts the next day.
3. **Discovery.** This repeats until the player beats Vera, the best player in school. A talent scout notices, and the world opens up.
4. **Journey.** Trainers, cities and arenas. The letter of the scout opens the gate in the east of Pawnfield, which leads to Route 1 and the city Rookford. Each badge opens the gate to the next route. Route 2 leads to Bishops Bay, a harbour with its own shop. Route 3 leads into the snow, to Knightholm.
5. **Championship.** The final competition against the best chess player.

## Saving
The player picks keys and gamepad buttons in the start menu, and moves and resizes the touch buttons there. These are settings of the device, like the language, and not part of the saved game.

The player saves in the start menu, and there is one saved game. Saves of old versions must keep working while the story and the world grow. The rules for this are in [SAVES.md](SAVES.md).
