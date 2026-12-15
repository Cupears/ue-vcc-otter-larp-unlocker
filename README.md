# Offline DLC Unlocker for LarpCity

Version-agnostic entitlement unlock for [LarpCity](https://github.com/larpcity/larp): no hash whitelist, no patched `larp.exe`, survives every runner update.

## Documentation

Full write-up with install steps and how to compile from source: **[Live site](https://cupears.github.io/ue-vcc-otter-larp-unlocker/)**

For VODKA, use the [built-in setup](#vodka-build--built-in-setup-windows).

## Quick start

1. Copy `xinput1_4.dll` into your LARP `bin\` folder next to `larp.exe`
2. Create `bin\mods\` and drop `xstore-durables.dll` + `durables.txt` inside
3. Launch the game

**Local AI helped make this project. ChatGPT and Claude were not used.**

The DLLs are statically linked, no runtime needed. Source: [Koscheiles/larp-mod-loader](https://github.com/Koscheiles/larp-mod-loader) (MIT).

## VODKA build — built-in setup (Windows)

VODKA can answer DLC license checks using its built-in `LARP_OWNED` setting. No GitHub plugin or replacement `xinput1_4.dll` is needed for this method. Keep VODKA's own files in place.

1. Open PowerShell and save the IDs for your Windows user. This replaces any existing value of `LARP_OWNED`, so include any other IDs you want to keep.

   ```powershell
   [Environment]::SetEnvironmentVariable("LARP_OWNED", "9PN4LLBR8RCH,9PLVSSH8849X", "User")
   ```

   The first ID is the Ultimate Edition Upgrade and the second is the Vice City Pack. For UE only, use `9PN4LLBR8RCH`.

2. Save your game and close VODKA. Fully exit your launcher, including its tray icon if present. Reopen the launcher and start VODKA so it can inherit the setting.
3. Check the new game log. With AmericasLauncher, look in `%LOCALAPPDATA%\AmericasLauncher\logs\game.log`. Other launchers may show the log in their own log folder or console.

   ```text
   store: durable licence asked store_id=9PN4LLBR8RCH owned=true
   store: durable licence asked store_id=9PLVSSH8849X owned=true
   ```

If the log still shows `owned=false` or an empty `owned=[]`, check whether the launcher overrides the setting. If your VODKA launcher offers Ultimate Edition and Vice City Pack toggles, enable them there and relaunch.

The shops were confirmed working in one VODKA test. A valid license response does not confirm every reward has appeared. The [product listing](https://dbox.tools/store/products/9PN4LLBR8RCH/) lists the Dinka Enduro as one of Jason's safehouse vehicles. Check the safehouse in story mode. The exact delivery conditions were not verified.

To remove the user setting, run the command below, then restart the launcher and VODKA again.

```powershell
[Environment]::SetEnvironmentVariable("LARP_OWNED", $null, "User")
```

---

**Live documentation:** https://cupears.github.io/ue-vcc-otter-larp-unlocker/
