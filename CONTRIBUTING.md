# Contributing

Bugs and ideas go in an [issue](https://github.com/colatte/followreports/issues/new/choose).
Talk an idea through there before writing code. Security problems go in private:
see [SECURITY.md](SECURITY.md).

## What does not fit

The app has no server, never reads the password and never acts on the account. A
change that breaks one of these is not accepted, however useful.

## Before a pull request

[HOW-IT-WORKS.md](docs/HOW-IT-WORKS.md) explains a reading and the demo. You need Xcode 27. CI runs these same checks, and then a Release build:

```bash
xcrun swift-format lint -s -r -p FollowReports FollowReportsTests
```

```bash
xcodebuild -project FollowReports.xcodeproj -scheme FollowReports -destination 'platform=iOS Simulator,name=iPhone 18 Pro' test
```

`xcrun swift-format format -i -r -p FollowReports FollowReportsTests` fixes the format.
Compiler warnings are errors.

- **Never test against Instagram.** The tests use made-up answers, and `-demo` shows
  the whole app with made-up people. A real reading counts against a real account.
- **Never paste real data** in a test, an issue or a screenshot: usernames, ids,
  photos, cookies.
- **Histories already saved must still open.** They are the one thing people cannot
  get back. When what `AccountArchive` saves changes, add the new file to
  `opensWhatEarlierVersionsSaved` and keep the old ones passing.
- **Text goes in `Localizable.xcstrings`**, in English and Brazilian Portuguese.

## Branches

- `main` is what people see first. It changes with a release, and before the first
  one it follows `dev`.
- `dev` is where work comes together. Branch from it and open the pull request to it.
- Name the branch for what it does: `feature/`, `fix/`, `docs/` or `chore/`, then a
  few words with hyphens.

Both only change through a pull request with `Build & test` green. Merges are merge
commits, never squashed, so the commits should tell the change: `fix: say why the
list is short`. The settings behind this are in [.github/settings.sh](.github/settings.sh).

## Releases

1. On `release/X.Y.Z`, from `dev`, raise `MARKETING_VERSION` and
   `CURRENT_PROJECT_VERSION`, and merge it into `dev`.
2. Open a pull request from `dev` to `main` listing the issues it closes: GitHub
   closes them only when they reach `main`.
3. Tag the merge on `main` as `vX.Y.Z`, then bring `main` back to `dev` with a pull request.

## License of what you send

Contributions are licensed under the [GPL-3.0](LICENSE), like the rest of the app. The
App Store has terms of its own, which may conflict with the GPL, so the app can only be
there if whoever wrote it allows that. By opening a pull request you state that:

- you wrote the change, or have the right to send it under these terms;
- besides the GPL-3.0, you give Colatte, which owns the app, and whoever publishes it
  on Colatte's behalf, a perpetual, irrevocable, worldwide, non-exclusive and
  royalty-free permission to use, change and distribute your contribution as part of
  Follow Reports under other terms too, including on the App Store and in paid versions.

You keep the copyright to what you write. The permission is only for them: anyone else
who distributes the app follows the GPL-3.0.
