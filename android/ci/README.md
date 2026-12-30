# Signing keys

## Test key

`test-signing.keystore` signs the test APKs that CI builds, so a newer test build installs
over an older one without losing the app's data. It is public on purpose (alias
`androiddebugkey`, passwords `android`, the same convention as Android's debug key).

It must never sign a build that is published to a store or handed out as a release. A
public release needs its own private key, kept out of the repository.

## Private key

CI signs with the owner's private key when the repository has both Actions secrets
`DISCILINE_KEYSTORE_BASE64` (the keystore file, base64) and `DISCILINE_KEYSTORE_PASSWORD`
(alias `disciline`). The keystore is never committed; the owner keeps the only backup.

Android refuses an update signed with a different key: moving from the test key to the
private one needs the app uninstalled first, so export the data before that.
