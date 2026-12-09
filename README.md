> **This is a fork of [prashantgupta24/automatic-mouse-mover](https://github.com/prashantgupta24/automatic-mouse-mover) that builds a native Universal macOS app (Apple Silicon `arm64` + Intel `x86_64`).**
>
> The upstream release ships an Intel-only binary, which runs on Apple Silicon only through Rosetta. Apple is ending Rosetta support for regular apps with macOS 28 ([Apple support article](https://support.apple.com/en-us/102527)), so this fork builds both architectures into one app, removes the unused Intel-only notification helper, updates Go and all dependencies, and code-signs the bundle.

# Presenting the minimalistic Automatic-Mouse-Mover(AMM) app!

[![version][version-badge]][releases] [![Go Report Card](https://goreportcard.com/badge/github.com/prashantgupta24/automatic-mouse-mover)](https://goreportcard.com/report/github.com/prashantgupta24/automatic-mouse-mover) [![godoc-badge][godoc-badge]][godoc-link] [![codecov](https://codecov.io/gh/prashantgupta24/automatic-mouse-mover/branch/master/graph/badge.svg)](https://codecov.io/gh/prashantgupta24/automatic-mouse-mover)

Ever felt the need to keep your machine awake without actually having to move the mouse pointer manually at regular intervals? **Well, not anymore!**

Introducing the simplest app that has the sole purpose of **moving your mouse pointer at regular intervals so that your machine is kept awake!** And best of all, it works **ONLY** when you are not working, so be rest assured that the mouse won't start moving on its own without the machine actually being idle.

**Table of contents**

<!-- @import "[TOC]" {cmd="toc" depthFrom=2 depthTo=6 orderedList=false} -->

<!-- code_chunk_output -->

- [How it's different from other apps](#how-its-different-from-other-apps)
- [How I use it](#how-i-use-it)
  - [Work from home benefit](#work-from-home-benefit)
- [Demo](#demo)
- [How to install](#how-to-install)
  - [Install from binary](#install-from-binary)
  - [Install from source](#install-from-source)
  - [Code signing](#code-signing)
- [Granting access for moving the mouse cursor](#granting-access-for-moving-the-mouse-cursor)
  - [After installing or updating: re-grant Accessibility](#after-installing-or-updating-re-grant-accessibility)
- [How it works](#how-it-works)

<!-- /code_chunk_output -->

## How it's different from other apps

The main difference between this app and other apps is that this app **keeps your machine awake**, whereas other apps keep your machine from going to sleep. Let me explain.

If you use a messaging app like Slack, they are programmed to automatically change your status to `Away` when you don't interact with your machine for a certain amount of time. Apps which keep your machine from going to sleep will not be able to stop that. This app will prevent that, since **it is actively keeping your machine awake by moving the mouse pointer**.

**This comes very close to simulating an actual user using the machine, which the other apps cannot do.**

So if you want something that will keep your mac awake as long as you don't manually put it to sleep, then this is for you!

## How I use it

I always have this app working in the background for me whenever I work from home, so that I can take a break from work, strech my legs, go for a short walk, come back and still have my slack open and set to active! (not having to type in my password every time is awesome, for machines without fingerprint sensors anyway).

Also if I need to go out for longer, I just close the lid, and off goes my mac to sleep!

### Work from home benefit

Since this app actively keeps your machine awake, your messaging app will never go on idle and put your status as `Away`.

## Demo

You just click on `Start`, and AMM will take care of moving your mouse whenever it feels that the system has been left idle for a minute. It's as simple as this.

![](https://github.com/prashantgupta24/automatic-mouse-mover/blob/master/resources/amm-demo.gif)

## How to install

### Install from binary

1. Download the latest `amm.zip` from this fork's [releases](../../releases) page (the upstream releases are Intel-only), unzip it, and copy the .app to your `Applications` folder like any other application. You can also build the zip yourself with `make zip` (see below).

1. Since the application is not notarized, macOS blocks the first launch. On macOS 15 and later, try to open it once, then go to **System Settings → Privacy & Security** and click **Open Anyway**. On older macOS, right click the .app and choose Open.

1. You will see a scary message that warns you about all the bad things that the app can do to your computer. If you are paranoid (fair enough, you don't really know me that well) then you can skip to the section which builds the app from source. That way you can see what exactly the app does (You can check that the application makes no connections to the internet whatsoever).

1. In case you do trust me, once you click on `Open`, you might encounter an initial `Access request` which I've discussed in the next section.

### Install from source

Requirements: a Mac running macOS 13 (Ventura) or later, [Go](https://go.dev/dl/) 1.26 or later, and the Xcode command line tools (`xcode-select --install`), which provide `clang`, `lipo` and `codesign`.

```sh
git clone <this fork's URL>
cd automatic-mouse-mover
make
```

`make` builds the app twice with cgo enabled, once for `GOARCH=arm64` and once for `GOARCH=amd64`, merges the two binaries into one Universal binary with `lipo -create`, puts it in `bin/amm.app`, signs it, checks the architectures and opens the `bin` folder. Copy `amm.app` to your `Applications` folder.

Other targets:

| Command | What it does |
|---|---|
| `make build` | Build and sign `bin/amm.app` without opening Finder |
| `make verify` | Print `lipo -info`, `file` and the code signature of the app |
| `make zip` | Build, then package `bin/amm.zip` for sharing |
| `make test` | Run the tests |

A successful build ends with:

```
Architectures in the fat file: ./bin/amm.app/Contents/MacOS/amm are: x86_64 arm64
OK: Universal binary (arm64 + x86_64)
```

In Finder, **Get Info** on `amm.app` now shows **Kind: Application (Universal)**, and on Apple Silicon it runs natively without Rosetta.

**Troubleshooting:** an error like `'CGDisplayCreateImageForRect' is unavailable: obsoleted in macOS 15.0` comes from the old upstream dependencies (`kbinani/screenshot` via robotgo rc2). This fork's `go.mod` no longer uses them; make sure you are on this fork's code and build with `make`, which also sets `MACOSX_DEPLOYMENT_TARGET`.

### Code signing

By default the app is signed ad-hoc (`codesign --force --deep --sign -`), which is enough to run it on your own Mac. The identity is a Makefile variable, so a Developer ID certificate can be used for distribution and notarization:

```sh
make build SIGN_IDENTITY="Developer ID Application: Your Name (TEAMID)" SIGN_FLAGS="--options runtime --timestamp"
```

## Granting access for moving the mouse cursor

While starting the app, you might see a message like the one below or an error stating `Mouse pointer cannot be moved`.

![](https://github.com/prashantgupta24/automatic-mouse-mover/blob/master/resources/request.jpg)

Don't worry, it's nothing sinister, it's just that Mac doesn't allow apps to gain accessibility to the computer by default (even standard apps like Automator, Firefox etc. who might want to access some features need to go through the same process).

In order to resolve this error you need to:

> Go to System Settings -> Privacy & Security -> Accessibility (System Preferences -> Security & Privacy -> Privacy -> Accessibility on older macOS) and allow the `amm` app to gain access.

If you still see the error, try to quit and start the app again (the age-old way of fixing everything).

### After installing or updating: re-grant Accessibility

macOS ties the Accessibility permission to the app's code signature. Every new build has a new signature, so after installing this version, or replacing an older `amm.app` (including the upstream Intel build), the old permission no longer applies and the mouse will not move. To fix it:

1. Quit AMM.
2. Open **System Settings → Privacy & Security → Accessibility**.
3. Select **amm** in the list and remove it with the **−** button.
4. Start AMM again, click **Start**, and allow access when asked (or add `amm.app` with the **+** button and switch it on).

## How it works

Every 60 seconds, AMM uses [Activity tracker](https://github.com/prashantgupta24/activity-tracker) to track the various changes that happened in your system during that time, like cursor movement, mouse clicks, screen changes etc. Whenever `AMM` detects a change in the system, it knows that the system is busy and will not do anything. If not, it moves the mouse cursor ever so slightly, enough to keep your Mac awake for eternity.

> All code is public and open-sourced so no worrying if there's nefarious intention involved in recording your activity or not.

## Credits

- **Original app:** [Prashant Gupta](https://github.com/prashantgupta24) and the contributors to [automatic-mouse-mover](https://github.com/prashantgupta24/automatic-mouse-mover).
- **Dependency refresh for current macOS:** the [tmuplayer33/amm](https://github.com/tmuplayer33/amm) fork.
- **Universal (Apple Silicon + Intel) edition:** Mahdi Keshavarz, working together with Claude (Anthropic) in December 2026.

[version-badge]: https://img.shields.io/github/release/prashantgupta24/automatic-mouse-mover.svg
[releases]: https://github.com/prashantgupta24/automatic-mouse-mover/releases
[godoc-badge]: https://img.shields.io/badge/godoc-reference-blue.svg
[godoc-link]: https://godoc.org/github.com/prashantgupta24/automatic-mouse-mover/pkg/mousemover
