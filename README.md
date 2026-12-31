# Follow Reports

See who follows and unfollows you on Instagram, on your iPhone and nowhere else.

<p align="center">
  <img src="docs/images/overview.jpg" width="30%" alt="The Overview: followers and following, who left and who arrived in the last 30 days">
  <img src="docs/images/activity.jpg" width="30%" alt="Activity: who unfollowed and who started following, day by day">
  <img src="docs/images/first.jpg" width="30%" alt="The first reading, counting 272 of 420 profiles">
</p>

- **No server.** Lists and history are kept in a file on the device, encrypted
  while it is locked and left out of backups. The app never writes the photos in
  your lists to disk, and clears what Instagram's page cached when a reading ends.
- **No password.** You sign in on Instagram's own page. The app never reads the
  password. It checks that a session cookie exists, and never keeps or sends it.
- **Read-only.** There is no code here to follow, unfollow or post.

> [!WARNING]
> Instagram does not allow apps like this one and may limit an account that uses
> it. The app says so before signing in. Not affiliated with Instagram or Meta.

## What the lists mean

- **A change is dated by the reading that found it.** Instagram does not say when
  it happened. The app reads only while it is open: by itself when the last
  reading is more than 12 hours old, or when you ask.
- **"Unfollowed you" means no longer in your followers.** Someone you removed
  looks the same, and so may someone who blocked you or closed their account.
- **Some are confirmed later.** When someone is missing but Instagram still
  counts them, the app waits 12 hours and another reading before saying they left.
- **"Not following you back" can be wrong about a few people.** Instagram's list
  can be shorter than its own count. The app says so above the list, and refuses
  a list that is more than 2% short (or 3 people, on a small account).

## Your data

"Sign Out and Delete Data" erases the lists of every account used on the iPhone.
"Use Another Account" signs out and keeps them.

## Run

There is no version to download yet. You need Xcode 27 and an iOS 26.1 or later
simulator; there are no dependencies.

```bash
git clone https://github.com/colatte/followreports.git
cd followreports
open FollowReports.xcodeproj
```

Launch a Debug build with `-demo` to see it with made-up people, and
add `-first` to start from the first reading. `-fail` followed by `signedOut`,
`verification`, `rateLimited`, `offline`, `unexpected`, `incomplete` or `unreadable` shows that
failure. [CONTRIBUTING.md](CONTRIBUTING.md) has the checks to run before a change.

## How it works

`WebSessionInstagramSource` opens instagram.com and then the person's profile, out
of sight, and takes the name and the counts from what the page loads. It calls the
site's undocumented web endpoints for the lists from inside that page, so the
browser attaches the session by itself. The page is closed when the reading ends.
`SnapshotReader` walks both lists with a second between pages and refuses a list
that came back short, because comparing it would report people as gone who never
left. `AccountArchive` compares each reading with the previous one.

When Instagram limits access, the app reads nothing for 6 hours, whatever the
account. After a request for verification, an unexpected answer, a list that came
back short or lists it could not save, it stops trying by itself for as long, but
the person still can. The 6 hours are our choice;
Instagram does not say how long.

Instagram can change its site at any time, and then readings stop.
[docs/INSTAGRAM.md](docs/INSTAGRAM.md) says how to find what changed.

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
