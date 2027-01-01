# Encrypted 450 GiB Data seed for the Touch ID build

`seed-450g.tar.age` is an age-encrypted tar archive containing the original
`data.dbr` and `inputs.json` from the current installed 450 GiB macOS Data.

- Data seed SHA-256: `3fae7648251764134a834c2f1938730c8eeb1079da678606299de49c4426dd31`
- Encrypted archive SHA-256: `91ea31d85e335e07318eb2eb01ace7fb4c572f68653ee8a1e19166bbb4f49de4`
- age recipient: `age1akyztzp4gnwphve2zwrduectqquepkuwvvvxm8290ne6ysqp2etslelwp3`
- Private key: stored outside this repository in the operator workspace and as the
  GitHub Actions secret `SEED_AGE_KEY` on `journeyaway/sheng-macos-dualboot`.

The `package-touchid-450g.yml` workflow decrypts the archive after restoring any
Actions cache, verifies the plaintext SHA-256 above, and then runs the normal
package workflow with `init_data=false`. The plaintext seed is never committed
and the workflow does not print the private key.

Keep this archive and the `SEED_AGE_KEY` secret together. Without the private key
the archive cannot be restored. Do not delete the original seed copy in
`sheng-macos/deliverables/mafinex-16gb-dualboot-450g/installation-seed-450g/`.
