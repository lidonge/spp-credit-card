# Contributing

Thanks for helping. Please keep changes small and focused.

## Build and test

Build and run the tests with the commands in the [README](README.md#status).
They need the [S++ Basic SDK](https://github.com/lidonge/spp-basic) CLI (`BASIC_CLI_JAR`):

| Target | Command |
| --- | --- |
| Native Java | `scripts/build-test.sh` |
| Spring Boot with MyBatis (H2) | `scripts/build-test-spring.sh` |
| TypeScript (needs PostgreSQL 16) | `scripts/build-test-ts.sh` |

CI runs all of them on every pull request.

## Rules

- **Synthetic data only.** Never commit real card numbers, CVVs, personal data
  or anything from a real system. Use clearly fake values in fixtures.
- **Business `.spp` changes need tests.** Add or update `.spptest` cases
  under `spp/tests` and keep all three targets green.
- Install the pre-push hook with `scripts/install-hooks.sh`.
- Keep documentation concise.

## Licence

By contributing you agree that your work is licensed under the
[Apache License 2.0](LICENSE). A `Signed-off-by:` line (DCO style,
`git commit -s`) is welcome but optional.
