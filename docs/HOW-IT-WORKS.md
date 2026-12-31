# How it works

For whoever changes the code. What people need to know is in the [README](../README.md).

## A reading

`WebSessionInstagramSource` opens instagram.com and then the person's profile, out of
sight, and takes the name and the counts from what the page loads. It calls the site's
undocumented web endpoints for the lists from inside that page, so the browser attaches
the session by itself. The lists are asked for with `no-store`, which keeps them out of
the browser's cache. The page is closed when the reading ends.

`SnapshotReader` walks both lists with a second between pages. It refuses a list that is
more than 2% short of Instagram's own count (or 3 people, on a small account), because
comparing it would report people as gone who never left.

`AccountArchive` compares each reading with the previous one. When someone is missing but
Instagram may still be counting them, it waits 12 hours and another reading before saying
they left.

## When a reading fails

When Instagram limits access, the app reads nothing for 6 hours, whatever the account.
After a request for verification, an unexpected answer, a list that came back short or
lists it could not save, it stops trying by itself for as long, but the person still can.

The 6 and the 12 hours are our choice; Instagram does not say how long.

Instagram can change its site at any time, and then readings stop.
[INSTAGRAM.md](INSTAGRAM.md) says how to find what changed.

## The example and the demo

**See an Example**, on the welcome screen, shows the app with made-up people, for whoever
wants to look before signing in, Apple's reviewers included. It is a second `AppModel`,
with a source and a store of its own, so it never touches a real session or list. Someone
real may have the username of a made-up person, so tapping one does not open Instagram.

A Debug build launched with `-demo` shows the same people without the example's notice.
Add `-first` to start from the first reading, or `-fail` and one of these to see that failure:
`signedOut`, `verification`, `rateLimited`, `offline`, `unexpected`, `incomplete` or
`unreadable`.

The pictures in the README and on the site are captures of the demo, in `docs/images`.

## The site and the privacy policy

GitHub Pages serves this folder, from `main`, at https://colatte.github.io/followreports/.
The app links to the policy, and so will the App Store, so its two addresses must not
change: `privacy/` and `pt-br/privacy/`.

A change in what the app keeps, sends or deletes changes the policy too, in both
languages, with a new date at the top.
