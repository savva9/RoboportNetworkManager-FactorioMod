# Roboport Network Manager

<img src="artwork/icon.png" alt="Selected roboport linked to two smaller roboports in orange supply zones" width="112" align="right">

Assign shared robot requests to a whole district in one drag. Then place roboports like power poles to extend your network or fill gaps in the orange supply area.

[Download v1.0.1](RoboportNetworkManager_1.0.1.zip) · [Changelog](RoboportNetworkManager_1.0.1/changelog.txt) · [MIT license](LICENSE)

## Installation

Place `RoboportNetworkManager_1.0.1.zip` in your Factorio 2.1 mods folder and leave it zipped. On Windows, use `%APPDATA%\Factorio\mods`. Restart Factorio and enable **Roboport Network Manager**. Space Age is optional.

Open **Roboport Network Manager** from the shortcut bar using the roboport icon.

![Roboport Network Manager button on the shortcut bar](screenshots/shortcut.png)

![Manager with an existing group selected and smart placement off](screenshots/manager.png)

## Assign a logistic group

![Create group selected with the name field visible](screenshots/new-group.png)

- **Logistic group** — pick an existing group or choose **+ Create group** and enter a **New group name**.
- **Add to existing groups** — check to keep existing groups and requests without adding duplicates. Leave unchecked to replace all manual groups and remove ungrouped requests on selected roboports.
- **Red trash button** — opens a confirmation. **Delete group** clears the group and its requests for the **whole team**, leaving an empty unnamed section. **Back** cancels deletion.
- **Select area** or **E** — take the selection tool. Drag around your roboports, repeat for other areas and press **Q** to finish.
- **Back**, **×** or **Esc** — close the manager without taking the tool. Placement changes take effect immediately.

![Seven roboports highlighted inside the selection rectangle](screenshots/select-area.png)

For example, select these seven roboports and assign **Rail outposts**. Set requests in the shared section on any one of them to update all seven.

## Place roboports like power poles

![Smart placement enabled with both priorities visible](screenshots/priorities.png)

Click **Smart roboport placement** to toggle it on or off. Yellow means on. Choose a **Priority**, close the window and pick up a roboport. **Hold the left mouse button and drag, just like placing power poles.** The priority determines where the next roboport goes.

**Line length** — drag along a railway. Standard roboports can be spaced 50 tiles apart in a straight line. If pole coverage ends at tile 44, the mod places the next roboport there when you reach 50. Without pole coverage, keep the roboport in hand and walk toward the target until it comes within reach.

**Supply coverage** — drag across a gap between two orange supply zones. Even a one-tile gap can trigger placement. In open terrain, the mod places the next roboport when at least 70% of its supply area is new.

## Map settings

![Build range multiplier set to 5 and maximum range set to 150 tiles](screenshots/map-settings.png)

Under **Mod settings → Map**, both values apply to everyone holding a roboport in supply coverage mode.

- **Build range multiplier** — multiplies your usual range, including bonuses from other mods. The default **5×** turns 10 tiles into 50.
- **Maximum build range (tiles)** — caps the boosted range at **150** by default. A higher starting range is preserved.
- **Reset arrow** — restores the default for that setting.

## Source and testing

[Group management](RoboportNetworkManager_1.0.1/control.lua) · [Placement](RoboportNetworkManager_1.0.1/placement.lua) · [Coverage calculation](RoboportNetworkManager_1.0.1/coverage.lua) · [Tests](tests/README.md) · [Mod Portal description](Roboport%20Network%20Manager-Description.md)

Tested on Factorio 2.1.28 with Space Age. Available in English, Russian, German, Spanish, French, Japanese, Polish, Brazilian Portuguese, Ukrainian and Simplified Chinese.

Code is licensed under MIT. The icon and screenshots use Factorio graphics by Wube Software Ltd. Game artwork remains the property of Wube Software Ltd.
