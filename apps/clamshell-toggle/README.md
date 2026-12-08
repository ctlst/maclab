# Clamshell Toggle

One macOS menu-bar button: click the laptop icon to switch between **On** (prevent system sleep) and **Off** (restore normal sleep behavior).

Download **Clamshell-Toggle-1.1.0.pkg** from the [GitHub release](https://github.com/ctlst/maclab/releases/tag/clamshell-toggle-v1.1.0), install it, then launch **Clamshell Toggle** from Applications. It supports Apple silicon and Intel on macOS 13 or later. The package is unsigned and not notarized. If macOS blocks it, review and build the source instead.

When needed, macOS prompts for administrator authorization to change the sleep setting. The package installs only the app; it adds no background service or passwordless sudo rule. The switch does not change the display timeout or lock settings. **Turn it Off before quitting or carrying the Mac in a bag:** the power setting persists if the app exits while On.

## Build locally

With Xcode or the Command Line Tools installed, run `./build.sh`. The package is written to `dist/`.
