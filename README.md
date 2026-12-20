# Deepvault

Deepvault is a first-person 3D dungeon game i made in Godot Engine 4.7.

You explore a dark dungeon, fight zombies, avoid traps and collect coins. The goal is to find the secret room with the Legendary Treasure and beat the Brute King boss. You can do either one first, but you need to finish both to win.

## Download

You can grab the Windows build here: [Download Deepvault for Windows](https://github.com/khajahamza930-bit/Deepvault/releases/latest)

1. Download `Deepvault-Windows.zip`

2. Unzip it

3. Open the folder and run `Deepvault.exe`

Works on Windows 10/11 (64-bit).

## Features

* First-person 3D movement in a dark dungeon with audio

* Zombie enemies that roam around and chase you

* Brute King boss fight

* Sword attack and shield block

* Health, energy and torch to manage

* Coins, treasure chests and refill items for health/torch

* Spike traps and blocked-off areas

* Secret door leading to the Legendary Treasure

* Interactive map

* Main menu, pause menu, stopwatch and end screen

## Controls

* `W, A, S, D` - move

* `Mouse` - look around

* `Space` - jump

* `Shift` - sprint

* `Left Click` - sword attack

* `Right Click` - shield block

* `E` - interact

* `F` - toggle torch

* `M` - toggle map

* `Esc` - pause

## Made with

* Godot Engine 4.7

* GDScript

* Jolt Physics

* Forward Plus

* Git & GitHub

## Folder structure

```
Deepvault/
├── Scenes/                   (Menu, main_menu.tscn, zombie.tscn, chest.tscn, etc.)
├── Audio/                    (sound effects and ambience)
├── brackeys_3d_game_assets/  (protocontroller, zombie)
├── main.tscn
├── main.gd
├── zombie.gd
├── dungeon_builder.gd
├── minimap.gd
├── pause_menu.gd
├── spike_trap.gd
├── project.godot
└── README.md

```

## How to run from source

1. Download or clone this repo.

2. Open Godot Engine 4.7 (or newer).

3. Click **Import** and pick `project.godot` from the project folder.

4. Once it loads, press Play. It starts on the main menu.

## Note

This is a personal project i am still working on to practice 3D game dev, GDScript and basic AI. Some things might change as i keep updating it.
