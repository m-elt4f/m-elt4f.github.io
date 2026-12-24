# iOS build investigation

Checked 24 December 2026 for the current Frostbound: Trailkeeper Godot 4.8 project.

## Project compatibility

Godot's iOS exporter produces an Xcode project and emits a `Launch Screen.storyboard` reference and `UILaunchStoryboardName`. Godot's official export guide says the iOS export/build flow requires macOS and Xcode. [Godot iOS export guide](https://docs.godotengine.org/en/4.8/tutorials/export/exporting_for_ios.html) · [Godot 4.8 iOS exporter](https://github.com/godotengine/godot/blob/4.8-stable/platform/ios/export/export_plugin.cpp)

The newest xtool 2 release found is `v2.0.0-beta.5`, released 21 December 2026. Xcode project/workspace building arrived in v2, and beta.5 adds asset and string catalog compilation. The project support is still prerelease. The v2.0.0-beta.1 release note explicitly listed storyboards as unsupported on Linux/WSL; beta.5's changelog does not announce storyboard support. This leaves the Godot launch-screen storyboard as a concrete, unverified WSL build blocker even though asset catalog support has improved. [xtool releases](https://github.com/xtool-org/xtool/releases)

The xtool Linux/WSL installation guide calls for Swift 6.4, an Xcode download from Apple's developer site, `usbmuxd`, and USB passthrough to a connected iPhone. No xtool, Xcode SDK, USB relay, or iPhone was available in this Windows session. [xtool Linux/Windows setup](https://github.com/xtool-org/xtool/blob/main/Documentation/xtool.docc/Installation-Linux.md)

## Build and install routes

| Route | What it enables | Cost and limits |
| --- | --- | --- |
| Mac with Xcode | Export from Godot, sign, and run directly on the connected iPhone. This is the shortest route to an actual device test. | A free Apple Personal Team can run a personal device build. Apple says its provisioning expires after 7 days, so the app needs periodic rebuilding and reinstalling. [Apple account overview](https://developer.apple.com/help/account/basics/about-your-developer-account/) · [Run on a device](https://help.apple.com/xcode/mac/current/en.lproj/dev5a825a1ca.html) |
| Codemagic macOS M2 worker | Remote Mac build with Xcode installed; a community Godot pipeline describes exporting and signing from Codemagic. | The current individual plan includes 250 macOS M2 minutes per month. A signed device package needs the project's Apple signing setup; source code and signing assets would have to be placed in the service. No project or credentials were uploaded. [Codemagic pricing](https://docs.codemagic.io/billing/pricing/) · [Godot iOS workflow](https://sabinayo.github.io/codemagic-godot-pipeline/workflows/ios-workflow.html) |
| GitHub Actions macOS runner | Automated Xcode build on a hosted Mac runner. | It needs a configured repository workflow and signing assets for device distribution. It is more setup than needed for a one-off personal install. [GitHub macOS runner update](https://blog.github.com/changelog/2026-02-26-macos-26-is-now-generally-available-for-github-hosted-runners/) |
| MacinCloud | Remote Mac session with Xcode, suitable for a manual Xcode export/build. | Paid hosted Mac plan; no plan was selected or purchased. [MacinCloud Xcode](https://www.macincloud.com/pages/xcode.html) |
| xtool on WSL | Xcode-project build/install tools from Linux, with a direct USB-connected phone after setup. | Not recommended for this project until storyboard support is confirmed. Requires Apple SDK acquisition, Linux toolchain setup, Apple account setup, and USB pass-through. xtool 2 remains beta. |

## Recommended path

For a first install on the user's own iPhone, use a Mac with Xcode and Godot 4.8 export templates. Export the Godot iOS preset, open the generated Xcode project, choose a unique bundle ID and the user's Personal Team, then connect/unlock/trust the iPhone, enable Developer Mode, and press Run in Xcode. Apple notes that device apps require signing/provisioning; its Personal Team provisions expire after 7 days. [Apple Xcode device deployment](https://help.apple.com/xcode/mac/current/en.lproj/dev5a825a1ca.html) · [Apple Personal Team limits](https://developer.apple.com/help/account/basics/about-your-developer-account/)

If no Mac can be accessed, Codemagic is the best remote route to evaluate first because it has a Godot-specific iOS workflow and a free monthly M2 allowance. Before using it, review the source repository transfer and signing-secret requirements. For repeat distribution through TestFlight or the App Store, Apple Developer Program enrollment is needed. A paid cloud Mac or paid Apple membership must be approved before purchase.

## Current state

- Windows 11 Pro, Godot 4.8, and Ubuntu on WSL2 are available. Swift, xtool, and `usbmuxd` are not installed in the WSL distro.
- No Xcode, xtool install, iPhone connection, iOS export preset, signing certificate, provisioning profile, or Apple Team ID was available in this project session.
- The Windows game is built and tested. An iOS binary has not been built, signed, installed, or performance tested.

## Actions that need the user

- Provide or use access to a Mac, or approve transferring this project to a cloud Mac/CI service.
- Sign in to Xcode directly with the user's Apple Account and accept Apple's terms there. No Apple ID password should be given to Codex.
- Connect and trust the iPhone and enable Developer Mode for an Xcode device install.
- Approve any paid cloud Mac, paid build usage beyond a free allowance, or Apple Developer Program membership.
