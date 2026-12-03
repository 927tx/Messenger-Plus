# 📜 Third-Party Notices

Provenance and attributions for third-party ideas, code, and binaries used in
Messenger Plus.

- **Behavioral basis:** Messenger Plus is a clean, from-scratch implementation.
  Every hook was located by static analysis of the real classes shipped in a
  decrypted Messenger IPA, with `radare2`/`r2pipe` and the Ghidra decompiler,
  and cross-checked against those binaries before anything was written. No
  code, string or asset from any third-party binary is included here.
- **Architecture & UI:** The project layout, Core/UI infrastructure (`MSGPPrefs`,
  `MSGPResources`, `MSGPTrace`, the Alert/Toast/Sheet components, the Settings
  screen) and packaging pipeline (`build.py`, `scripts/doctor.py`) are carried
  over from this author's own **[Facebook Plus](https://github.com/shajon-dev/Facebook-Plus)**,
  adapted to Messenger.
- **Compatibility Layer:** The sideloading compatibility layer
  (`src/PluginsInject/`) is copied and derived, via Facebook Plus, from
  **[zxPluginsInject](https://github.com/asdfzxcvbn/zxPluginsInject)**.
- **Symbol Rebinding:** Uses **[fishhook](https://github.com/facebook/fishhook)** for dynamic symbol rebinding.

This project is distributed under the **[GNU General Public License v3.0](LICENSE)**; see the `LICENSE` file for details.
