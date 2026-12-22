<p align="center">
  <img src="art/mark.svg" width="72" alt="">
</p>
<h1 align="center">HUSHLINE</h1>
<p align="center">
  <strong>Three relays. One way out. Every shot gives you away.</strong><br>
  A single-player, top-down stealth shooter for Windows.
</p>
<p align="center">
  <a href="https://godotengine.org/download/archive/4.5.1-stable/"><img alt="Godot 4.5.1" src="https://img.shields.io/badge/Godot-4.5.1-478CBF?style=flat-square&amp;logo=godotengine&amp;logoColor=white"></a>
  <a href="https://github.com/kasuken/Hushline/releases"><img alt="Windows x64" src="https://img.shields.io/badge/Windows-x64-0B131B?style=flat-square"></a>
  <img alt="Single player" src="https://img.shields.io/badge/Mode-Single_player-CAFF51?style=flat-square&amp;labelColor=0B131B">
</p>
<p align="center">
  <a href="#play">Play</a> &nbsp; / &nbsp;
  <a href="#maps">Maps</a> &nbsp; / &nbsp;
  <a href="#controls">Controls</a> &nbsp; / &nbsp;
  <a href="#run-from-source">Run from source</a> &nbsp; / &nbsp;
  <a href="https://github.com/kasuken/Hushline/issues">Report a bug</a>
</p>

![Hushline mission selection with Black Dock, Switchyard and Core Nine](docs/screenshots/mission-select.png)

## Play

Download `Hushline-Windows-x64.zip` from [Releases](https://github.com/kasuken/Hushline/releases), extract it and run **Hushline.exe**. No installer or Godot editor is needed. If there isn't a release yet, [run from source](#run-from-source).

Choose a map and hit **Deploy**. Find the three gold diamonds on your minimap, hold **E** at each relay, then return to the **EXFIL** circle where you started. You can finish without firing a shot.

- **Watch the corners.** Aim to light up a lane. Outside your cone, a small halo reveals nearby threats while the rest of the map stays dim. Walls, furniture and closed doors block both sight and bullets.
- **Hide and ambush.** Crate stacks, lockers, server racks and desks form tight corners. Wait behind one, let a patrol walk past, then strike before it turns.
- **Doors are loud.** Tap **E** beside a sliding door to open or close it. Every slide carries: guards within earshot radio in and come to check the door. A red ping means a guard just opened one near you.
- **Listen for movement.** Red rings reveal nearby footsteps. A rising radio chirp means a guard heard you. A sharp double chirp means you've been spotted.
- **Choose when to go loud.** Running draws nearby patrols. Gunshots carry farther. Hold **Shift** to sneak past.
- **Beat your time.** Each map saves your fastest successful extraction locally.

### Lockdown

The third relay trips the alarm. Guards move **45% faster**, spot you from farther away and hunt you even if you sneak. Break their line of sight and head for the green EXFIL circle.

Watch the red security doors on the minimap. You have **two seconds** before the first reinforcements enter, including red-armored heavies with twice the health. More waves follow every 15 seconds, with up to two arrivals on Black Dock, three on Switchyard and four on Core Nine.

Stay inside the green EXFIL circle for **five uninterrupted seconds** to escape. You can move and shoot while the ring fills. Stepping outside resets the countdown.

<details>
<summary>See a security door open on Black Dock</summary>

![A red-armored heavy enters through a security door as the Lockdown warning directs the player to extraction](docs/screenshots/lockdown.png)

</details>

> [!TIP]
> A green medical kit restores up to 40 health when you walk over it. Leave it in place if you're at full health.

## Maps

| 01 &nbsp; Black Dock | 02 &nbsp; Switchyard | 03 &nbsp; Core Nine |
| :--- | :--- | :--- |
| [![A guard turns to investigate after the player slides the warehouse door open](docs/screenshots/black-dock.png)](docs/screenshots/black-dock.png) | [![Sneaking from a workshop bench corner behind an unaware guard](docs/screenshots/switchyard.png)](docs/screenshots/switchyard.png) | [![A guard opens a server room door while the player waits beside a rack](docs/screenshots/core-nine.png)](docs/screenshots/core-nine.png) |
| **Standard · 10 guards** | **Veteran · 13 guards** | **Elite · 16 guards** |
| Weave between container rows, a crate-filled warehouse and the dockmaster's office. | Time your crossings over exposed tracks between sheds and a control building. | Slip through tight corridors linking server rooms, pump stations and the reactor hall. |

## Controls

| Action | Keyboard and mouse |
| :--- | :--- |
| Move / sneak | <kbd>W</kbd> <kbd>A</kbd> <kbd>S</kbd> <kbd>D</kbd> / hold <kbd>Shift</kbd> |
| Aim / fire | Mouse / hold left click |
| Reload | <kbd>R</kbd> or empty the magazine |
| Disable a relay | Hold <kbd>E</kbd> for one second |
| Open / close a door | Tap <kbd>E</kbd> beside it |
| Pause / resume | <kbd>Esc</kbd> |
| Toggle sound / fullscreen | <kbd>M</kbd> / <kbd>F11</kbd> |
| Toggle reduced motion (steady alarm lights, no camera shake) | <kbd>F8</kbd> |
| Select map / deploy | <kbd>1</kbd> <kbd>2</kbd> <kbd>3</kbd> / <kbd>Enter</kbd> |
| Open the field manual | <kbd>F1</kbd> on the map screen |

## Run from source

Install [Godot 4.5.1 Standard](https://godotengine.org/download/archive/4.5.1-stable/) and Git. The game uses GDScript, so you don't need the .NET edition.

```powershell
git clone https://github.com/kasuken/Hushline.git
cd Hushline
```

Import `project.godot` in the Godot project manager, open it and press **F5**. If the editor is on your `PATH` as `godot`, you can also run:

```powershell
godot --headless --import
godot
```

Start with [mission.gd](scripts/mission.gd) for map layouts, doors and combat, [patrol.gd](scripts/patrol.gd) for guard behavior, [field.gd](scripts/field.gd) for sightlines and [arena.gd](scripts/arena.gd) for the map art. [game.gd](scripts/game.gd) handles input, menus and the HUD.

<details>
<summary><strong>Build and release for Windows</strong></summary>

Install the matching **4.5.1 export templates** from Godot's **Editor → Manage Export Templates** menu. From the project root:

```powershell
New-Item -ItemType Directory -Force build
godot --headless --export-release "Windows Desktop"
```

The [export preset](export_presets.cfg) embeds game data in `build\Hushline.exe`.

The [release workflow](.github/workflows/release.yml) publishes a ZIP, a SHA-256 checksum and generated release notes when a new tag points to a commit in `main`'s history. Tags on unmerged commits are skipped. To publish a new version, replace the example version with an unused tag:

```powershell
git fetch origin main
git tag -a v0.1.0 origin/main -m "Hushline v0.1.0"
git push origin refs/tags/v0.1.0
```

To test packaging without publishing, select **Actions → Windows release → Run workflow** on `main`.

</details>

---

Built with [Godot Engine](https://godotengine.org/license/). Typography: [Barlow and Barlow Condensed](art/OFL.txt).
