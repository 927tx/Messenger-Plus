# test/

Local-only workspace for building, signing, and testing on a device. Only this
file is published; everything else in this folder is git-ignored.

Expected contents (all local):

- `com.facebook.Messenger.ipa`: a decrypted Messenger IPA to inject into.
- `certificate/`: the signing identity (`.p12`) and provisioning profiles.
- `*.deb`: debug companion packages a `--debug` build injects alongside the tweak.
- Helper scripts for signing, installing, and capturing device screenshots.

See the repository `README.md` and the `Makefile` for the build commands.
