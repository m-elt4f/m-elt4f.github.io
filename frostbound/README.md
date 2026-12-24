# Frostbound: Trailkeeper

An original 3D snow clearing and outpost building game made in Godot 4.8. This project continues the existing playable prototype and keeps its core save, clearing, building, worker, and progression systems.

## Play on Windows

Run [`builds/windows/FrostboundTrailkeeper.exe`](builds/windows/FrostboundTrailkeeper.exe). The release build embeds the game data and does not require Godot to be installed.

Open the project in Godot 4.8 and press **F5** to run from source. Desktop controls are **WASD** to move, **Space** or **E** to shovel, right mouse drag to orbit, and the mouse wheel to zoom. On touch screens, drag the lower left pad to move, tap **SHOVEL** to clear faster, and use the build/talk buttons. Swipe the open right side to orbit and pinch to zoom.

## Gameplay and art

The loop covers clearing snow to gather timber and ice, building the camp gate and supply shed, upgrading the lodge, raising the ridge lookout, hiring workers, and opening 135 snow patches across the starting trail and two unlockable areas. Snowshoe hares, deer, and a pine wolf inhabit the forest. Progress saves under Godot's `user://trailkeeper_save.json` path.

The visual pass adds a procedural snow shader, packed camp paths, irregular clearable drifts, vertex colored spruce meshes, snow capped boulder meshes, grain shaded timber, a detailed log lodge and supply shed, a lookout tower, falling snow, shovel spray, articulated character motion, warmer lodge lighting, and a responsive portrait HUD. Assets are original project generated meshes and materials. The art direction is deliberately stylized; this is still a prototype rather than a release ready commercial game. Mobile performance has not been measured on an iPhone.

## Screenshots

![Camp and starting trail](artifacts/camp-updated.png)

![Unlocked ridge lookout](artifacts/ridge-lookout.png)

## Smoke checks

Run from the project root:

```powershell
godot --headless --path . --script res://tests/smoke_test.gd
```

The suite currently passes 19 gameplay, wildlife, responsive control, progression boundary, and persistence checks. `tests/preview_ridge.gd` is a screenshot-only scene setup; it does not save a profile.

## iOS build status

Godot 4.8 exports an Xcode project, but its official iOS export documentation requires macOS and Xcode to build and install it. Godot's generated Xcode project includes `Launch Screen.storyboard`.

As of 24 December 2026, xtool's newest 2.0 prerelease is `v2.0.0-beta.5`. It supports Xcode project builds and has added asset/string catalog compilation, but it is still a beta. The documented Linux/WSL gaps include storyboards; Godot's generated launch storyboard makes the WSL route unverified for this project. Linux xtool also needs Swift 6.4, an Apple Xcode download/SDK setup, `usbmuxd`, and USB passthrough to install to a phone. No xtool or Apple SDK credentials were installed here.

A Codemagic macOS M2 worker with Xcode is the most practical remote build route. Codemagic currently lists 250 free macOS M2 build minutes per month for individual accounts. A Godot-specific community workflow exports and signs a Godot iOS project there, but it needs a connected source repository and Apple signing configuration. Nothing has been uploaded or purchased.

For the simplest personal-device install without a paid membership, use a Mac with Xcode, sign in to Xcode using your Apple Account, connect and trust the iPhone, enable Developer Mode, and run the Xcode project to the device. Apple's free Personal Team provisioning lasts 7 days, so the app must be rebuilt and reinstalled after expiry. TestFlight or public distribution requires additional Apple program enrollment.

See [detailed iOS build notes](docs/ios-build-notes.md) for the xtool checks, cloud Mac options, and install steps.

The current machine is Windows 11 Pro with WSL2/Ubuntu, Godot 4.8, and no Xcode or detected iPhone. The Windows game has been built and smoke tested, but the iOS app has not been built, signed, installed, or tested on-device. No soundtrack or sound effects are included because the audio-generation plugin is unavailable in this workspace.
