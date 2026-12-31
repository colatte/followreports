# When Instagram changes

The app reads pages and endpoints that Instagram does not document, so they change
without notice. This is how to find what broke. Everything that knows their shape
is in `FollowReports/Sources/Instagram`; a fix should not need to leave it.

## Is it Instagram or the account?

Open instagram.com in Safari with the same account. If it asks for a login, a code
or to wait, it is the account, and the app is right to stop.

Do not keep trying: each try is a real reading and may get the account limited.

## Read the log

With the iPhone connected, filter Console by the subsystem `com.colatte.followreports`.
A reading that works logs `home`, then `profile`, then one `list` per page. The first
line that is wrong or missing says where to look. The log never says who the account is.

| What the log or the app shows | What likely changed | Where |
| --- | --- | --- |
| `home`: status 200, account not found | How the home page names the signed-in account | `ProfilePageScript.account` |
| `profile`: status 200, counts not found | The names of the two counts, or the request that brings them | `ProfilePageScript` |
| `home` or `profile`: status 429 | A real limit, or the site's queries being refused | Compare with Safari |
| `list`: status 200, then "didn't load as expected" | The fields of a list | `PagePayload` in `InstagramTranslation` |
| `list`: status 429 at once, while Safari works | The endpoint was retired, or wants another header | `script` and `webAppID` in `WebSessionInstagramSource` |
| `list`: another status | The path or the headers | `page` and `script` in `WebSessionInstagramSource` |
| Lists always short | How the next page is asked for | `next_max_id` in `InstagramTranslation`, `max_id` in `page` |
| Signed out right after signing in | The names of the cookies | `signedInAccountID` |
| The sign-in page stops halfway | A step on another domain | `InstagramHost.allowedDomains` |

A 429 is not always a limit: the endpoint that used to give the account answers
every web session with an empty one.

## Fix it with a test

Copy the shape of the new answer into `InstagramEdgeTests`, with made-up names and
ids, and see the test fail before changing the code. Then do one reading with an
account of your own.
