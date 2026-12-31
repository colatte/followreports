# Follow Reports

See who follows and unfollows you on Instagram, on your iPhone and nowhere else.

- **No server.** Lists and history are kept in a file on the device, encrypted
  while it is locked and left out of backups. The app never writes the photos in
  your lists to disk.
- **No password.** You sign in on Instagram's own page. The app never reads the
  password, and never copies the session cookie out of the browser storage.
- **Read-only.** There is no code here to follow, unfollow or post.

Instagram does not allow apps like this one and may limit an account that uses
it. The app says so before signing in. Not affiliated with Instagram or Meta.

## Run

Needs Xcode 27 and an iOS 26.1 or later simulator. No dependencies.

```bash
xcodebuild -project FollowReports.xcodeproj -scheme FollowReports -destination 'platform=iOS Simulator,name=iPhone 18 Pro' test
```

```bash
xcrun swift-format lint -s -r -p FollowReports FollowReportsTests
```

Launch a Debug build with `-demo` to see it with made-up people, and
add `-first` to start from the first reading. `-fail` followed by `signedOut`,
`verification`, `rateLimited`, `offline`, `unexpected`, `incomplete` or `unreadable` shows that
failure. The unit tests also run on made-up people, never on a signed-in account.

## How it works

`WebSessionInstagramSource` opens the person's profile on instagram.com out of
sight and takes the name and the counts from what the page loads. It calls the
site's undocumented web endpoints for the lists from inside that page, so the
browser attaches the session by itself. The page is closed when the reading ends.
`SnapshotReader` walks both lists one page per second and refuses a list that
came back short, because comparing it would report people as gone who never
left. `AccountArchive` compares each reading with the previous one. When someone
is missing but Instagram's own count did not drop to match, the app waits for a
second reading before saying they left.

When Instagram limits access, the app reads nothing for 6 hours, whatever the
account. After a request for verification, an unexpected answer, a list that came
back short or lists it could not save, it stops trying by itself for as long, but
the person still can. The 6 hours are our choice;
Instagram does not say how long.

A change is dated by the reading that found it. Instagram does not say when it
happened.

## License

Follow Reports is free software under the GNU General Public License v3.0; see
[LICENSE](LICENSE).

The photos in `FollowReports/DesignSystem/Portraits` are not covered by it. They
come from Unsplash under the [Unsplash License](https://unsplash.com/license):

- `cafe.aurora`: [Tsuyoshi Kozu](https://unsplash.com/photos/hSiejE6GM_Y)
- `marina.duarte`: [Deniz Demir](https://unsplash.com/photos/8S_qGinpQ5g)
- `bruna.salles`: [Red Shuheart](https://unsplash.com/photos/jFOaa07bw3I)
- `nina.barros`: [Red Shuheart](https://unsplash.com/photos/uwUTPWII_mY)
- `otto.vilela`: [Andrea De Santis](https://unsplash.com/photos/CuCMdf7DApQ)
- `theo.nogueira`: [Red Shuheart](https://unsplash.com/photos/8Ex0Xheryh0)
- `caio.bastos`: [Neil Gardose](https://unsplash.com/photos/J-bkipovlxM)
