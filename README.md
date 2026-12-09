# Offline DLC Unlocker for LarpCity

Version-agnostic entitlement unlock for [LarpCity](https://github.com/larpcity/larp): no hash whitelist, no patched `larp.exe`, survives every runner update.

## Documentation

Full write-up with install steps and how to compile from source: **[Live site](https://cupears.github.io/ue-vcc-otter-larp-unlocker/)**

## Quick start

1. Copy `xinput1_4.dll` into your LARP `bin\` folder next to `larp.exe`
2. Create `bin\mods\` and drop `xstore-durables.dll` + `durables.txt` inside
3. Launch the game

**Local AI helped make this project. ChatGPT and Claude were not used.**

The DLLs are statically linked, no runtime needed. Source: [Koscheiles/larp-mod-loader](https://github.com/Koscheiles/larp-mod-loader) (MIT).

---

**Live documentation:** https://cupears.github.io/ue-vcc-otter-larp-unlocker/
