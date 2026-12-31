<!-- Every picture is a capture of the demo (docs/HOW-IT-WORKS.md), never of a real account. -->

<p align="center">
  <img src="docs/images/icon.png" width="128" alt="Follow Reports app icon">
</p>

<h1 align="center">Follow Reports</h1>

<p align="center"><strong>See who's new and who left on Instagram. Your lists never leave your iPhone.</strong></p>

<p align="center">
It reads your followers, compares them with the last time, and tells you what
changed. You sign in on Instagram's own page, so your password stays yours.
</p>

<p align="center">
  <sub>Free and open source · iOS 26.1 or later · English and Brazilian Portuguese · Not on the App Store yet</sub>
</p>

> [!WARNING]
> Instagram does not allow apps like this one and may limit an account that uses
> it. The app says so before you sign in. Not affiliated with Instagram or Meta.

<br>

<p align="center">
  <img src="docs/images/overview.webp" width="320" alt="The Overview: followers and following, who left and who arrived in the last 30 days">
</p>

<br>

## Who left. Who's new.

Overview counts the last 30 days. Activity goes day by day, with who unfollowed
you and who started following. Tap anyone to open their profile on Instagram.

<div align="center">
<table>
  <tr>
    <td align="center" width="50%"><img src="docs/images/unfollowed.webp" width="280" alt="The list of five people who unfollowed, with a search field"></td>
    <td align="center" width="50%"><img src="docs/images/activity.webp" width="280" alt="Activity: today, five people unfollowed and eight are new; yesterday, two are new"></td>
  </tr>
  <tr>
    <td align="center"><b>By name</b><br><sub>Everyone who left, in one list</sub></td>
    <td align="center"><b>By day</b><br><sub>What each reading found</sub></td>
  </tr>
</table>
</div>

## Both sides of the list.

See who doesn't follow you back, who you don't follow back, and who you follow
each other with. Search finds anyone on either side, by name or username.

<p align="center">
  <img src="docs/images/people.webp" width="480" alt="The People card: 36 not following you back, 96 you don't follow back, 144 you follow each other">
</p>

## First, a full count.

The first reading goes through both lists, page by page. It can take a few
minutes, with the app open. Changes start with the second one, when there is
something to compare. After that, the app reads again when you open it, if the
last reading is more than 12 hours old, or whenever you ask.

Not sure yet? **See an Example**, on the welcome screen, shows the app with made-up
people, before you sign in.

<div align="center">
<table>
  <tr>
    <td align="center" width="50%"><img src="docs/images/welcome.webp" width="280" alt="The welcome screen, which says that using the app could limit your account and offers an example"></td>
    <td align="center" width="50%"><img src="docs/images/first.webp" width="280" alt="The first reading, counting 43 of 420 profiles"></td>
  </tr>
  <tr>
    <td align="center"><b>Sign in</b><br><sub>On Instagram's own page</sub></td>
    <td align="center"><b>First reading</b><br><sub>It counts everyone as it goes</sub></td>
  </tr>
</table>
</div>

## Privacy

There is no server, no account to create and no analytics. Your lists and history
stay in a file on your iPhone, encrypted while it is locked and left out of
backups. The app can't follow, unfollow or post for you: there is no code for it.

It never reads your password. It checks that you are signed in, and never keeps
or sends the session. The [privacy policy](https://colatte.github.io/followreports/privacy/)
has the details. Found a problem? [SECURITY.md](SECURITY.md) says how to
report it in private.

<p align="center">
  <img src="docs/images/privacy.webp" width="480" alt="The Privacy card in Settings: lists stay on this iPhone, you sign in on Instagram's page, the app can't act for you, and the link to the privacy policy">
</p>

## Questions

<details>
<summary><b>Can Instagram limit my account?</b></summary>
<br>

Yes. Instagram does not allow apps like this one, and nothing here can promise it
won't. If it starts limiting access, the app reads nothing for 6 hours, even if
you ask, because insisting may make it worse.

</details>

<details>
<summary><b>Someone left days ago. Why does it say today?</b></summary>
<br>

Instagram doesn't say when it happened, so a change gets the date of the reading
that found it. The app reads only while it is open.

</details>

<details>
<summary><b>Does "Unfollowed You" always mean they unfollowed me?</b></summary>
<br>

It means they are no longer among your followers. Someone you removed looks the
same, and so may someone who blocked you or closed their account.

</details>

<details>
<summary><b>Someone is gone from my followers, but the app doesn't say so.</b></summary>
<br>

Instagram sometimes leaves people out of the list while still counting them. When
that may be the case, the app waits 12 hours and another reading before saying
they left.

</details>

<details>
<summary><b>Someone in "Not Following You Back" does follow me.</b></summary>
<br>

Instagram's list can be shorter than its own count, and whoever it left out looks
like someone who doesn't follow you. The app says above the list how many are
missing. When too many are, it doesn't use the list at all.

</details>

<details>
<summary><b>What happens to my lists when I sign out?</b></summary>
<br>

**Sign Out and Delete Data** erases the lists of every account used on that
iPhone. **Use Another Account** signs out and keeps them for when you come back.

</details>

<details>
<summary><b>It stopped updating.</b></summary>
<br>

Instagram can change its site at any time, and then the app needs a fix. If
instagram.com opens normally in Safari with the same account,
[open an issue](https://github.com/colatte/followreports/issues/new/choose) and
copy the message the app shows.

</details>

## Build from source

There is no version to download yet. You need **Xcode 27** and a simulator with
iOS 26.1 or later; there are no dependencies.

```bash
git clone https://github.com/colatte/followreports.git
cd followreports
open FollowReports.xcodeproj
```

Select the **FollowReports** scheme and press `⌘R`; `⌘U` runs the tests. To see the
app without an Instagram account, add `-demo` to the scheme's launch arguments.
[HOW-IT-WORKS.md](docs/HOW-IT-WORKS.md) explains what is inside, and
[CONTRIBUTING.md](CONTRIBUTING.md) how to send a change.

## License and thanks

Copyright © 2026 Victor, under Colatte. Follow Reports is free software under the
**GNU General Public License v3.0**; see [LICENSE](LICENSE).

The photos in `FollowReports/DesignSystem/Portraits` are not covered by it. They
come from Unsplash under the [Unsplash License](https://unsplash.com/license):

- `cafe.aurora`: [Tsuyoshi Kozu](https://unsplash.com/photos/hSiejE6GM_Y)
- `marina.duarte`: [Deniz Demir](https://unsplash.com/photos/8S_qGinpQ5g)
- `bruna.salles`: [Red Shuheart](https://unsplash.com/photos/jFOaa07bw3I)
- `nina.barros`: [Red Shuheart](https://unsplash.com/photos/uwUTPWII_mY)
- `otto.vilela`: [Andrea De Santis](https://unsplash.com/photos/CuCMdf7DApQ)
- `theo.nogueira`: [Red Shuheart](https://unsplash.com/photos/8Ex0Xheryh0)
- `caio.bastos`: [Neil Gardose](https://unsplash.com/photos/J-bkipovlxM)

<br>

<p align="center">
  <sub>Made by Victor, under <a href="https://colatte.io"><b>Colatte</b></a> · <a href="https://github.com/colatte">github.com/colatte</a></sub>
</p>
