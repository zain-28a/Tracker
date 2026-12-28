# Test signing key

`test-signing.keystore` signs the test APKs that CI builds, so a newer test build installs
over an older one without losing the app's data. It is public on purpose (alias
`androiddebugkey`, passwords `android`, the same convention as Android's debug key).

It must never sign a build that is published to a store or handed out as a release. A
public release needs its own private key, kept out of the repository.
