# Deepvault

## Download

[Download Deepvault for Windows](https://github.com/khajahamza930-bit/Deepvault/releases/latest)

### Installation

1. Download `Deepvault-Windows.zip`.
2. Extract the ZIP file.
3. Open the extracted `Deepvault` folder.
4. Run `Deepvault.exe`.

**Platform:** Windows 10/11 (64-bit).

A small first-person 3D dungeon game made with **Godot 4.7**. Explore a stone hall and two side rooms, collect coins, and run from the zombies.

> Add a screenshot or GIF here, for example: `![Gameplay](screenshots/gameplay.png)`

## About the game

You wake up inside an old dungeon. A big hall with a pillar in the middle leads to two side rooms, one with a wooden floor and one with barrels and a gold chest. Coins are hidden around the building, and zombies are guarding each area. If a zombie catches you, the screen shows **YOU DIED** and the level restarts.

## Features

- A dungeon built from modular wall, floor and ceiling pieces: a main hall and two side rooms
- Warm torch lighting, banners, a sword and shield, tables, chairs, barrels and crates
- Collectable coins and a gold chest, with a live counter on the screen
- Zombies with idle and running animations that chase you when you get close
- A "YOU DIED" screen and automatic restart
- Wall collision, so you can't walk through the walls

## Controls

| Key | Action |
| --- | --- |
| W A S D | Walk |
| Mouse | Look around |
| Space | Jump |
| Esc | Free the mouse |

## How to play

1. Walk through the hall and into the side rooms through the doorways.
2. Pick up every coin and open the gold chest by walking into it.
3. Stay away from the zombies. If one reaches you, you die.

## Run the project

1. Install [Godot 4.7](https://godotengine.org/download) (the standard version).
2. Download or clone this repository.
3. Open Godot, click **Import**, and choose the `project.godot` file.
4. Press **F5** to play.

```
git clone https://github.com/khajahamza930-bit/Deepvault.git
```

## Project structure

```
main.tscn        The dungeon scene
main.gd          Coin counter and game logic
ceiling.gd       Builds the ceiling tiles when the game starts
coin.gd          Coins and the gold chest pickup
zombie.gd        Zombie movement, chasing and the death screen
zombie_anim.gd   Plays the zombie idle and run animations
```

## Built with

- [Godot Engine](https://godotengine.org/) 4.7 and GDScript

## Credits

Add the names of the asset creators and their licences here. Check each licence before you publish the repository.

- Dungeon models (walls, floors, ceiling, pillar, props): _Brackeys' 3D game assets, creator and link_
- Zombie model and animations: _creator and link_
- First-person controller (Proto Controller): _creator and link_
- Sounds and music, if any: _creator and link_

## Author

Made by **Hamza**.

## Licence

Add your licence here, for example MIT for the code. Keep the licences of the assets you used.
