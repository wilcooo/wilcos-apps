# Instructions for AI agents

This repository builds Wilco's personal versions of open source Android apps. Read [README.md](README.md) first for how
it fits together. This file has Wilco's preferences and the steps for the common jobs.

## What Wilco finds important

- **Hands-free.** An app follows its original by itself, and its APK appears under *Releases* in the app's own
  repository. Obtainium installs it. Following new code (not only releases) is deliberate: conflicts show up early.
- **One broken feature never blocks the rest.** Every change is a separate feature. What no longer applies is left out,
  the rest is still released, and an issue says what happened.
- **Next to the original.** Own name and app ID, so the original app can stay installed.
- **Nothing breaks silently.** Scripts fail loudly when the original changed something they rely on. Tests run before
  every release.
- **Plain words.** Wilco reads on a phone: readmes, release notes and messages say what something does for the user,
  not how the code works. Explain limits honestly.
- **Ready for the original.** Features are clean, tested commits that could be proposed to the original. Say in the
  commit message that AI helped.
- **Keep him in the loop, with few questions.** Decide the technical things, explain them briefly, and ask only what
  depends on his taste.

## Names

| What | Rule | Example |
|---|---|---|
| App | `Wilco's <short name>` | Wilco's Dictate |
| Repository | `wilcos-<short name>`, public | `wilcos-dictate` |
| App ID | the original's, plus `.wilco` | `net.devemperor.dictate.wilco` |
| Version | the original's, plus `-wilco.<yyyymmddhh>` | `6.6.0-wilco.2027010116` |

Never change the app ID or the signing key of an app that's in use: it would have to be installed and set up again.
That's why Wilco's Thunderbird still has the app ID `net.thunderbird.android.custom`.

## Make a new Wilco's X

1. **Check the original**: the licence allows it, which branch has the newest code, how it's built, whether it needs API
   keys, or checks its app ID or signature somewhere. Tell Wilco what won't work in his version (purchases, push messages
   and sign-in with Google often don't).
2. **Create the repository**: an empty, public `wilcos-x`. Not with GitHub's *Fork* button: GitHub turns off schedules in
   forks, and a fork can't be separated easily. In a Claude cloud session, Wilco creates it himself from a form
   (`offer_new_repository`); then attach it.
3. **Push the original's branch** to `main`, with its full history.
4. **Add one `infra` commit** (trailer `Custom-Feature: fork-setup`), like in `wilcos-dictate`:
   - `.wilco/app.sh` with `configure_app`, `test_app` and `build_app`. Set the name, app ID and version here with
     `replace` or `sed`, not in a commit, so they never conflict. The APK must be unsigned.
   - `.wilco/features.txt`
   - `.github/README.md`, which GitHub shows instead of the original's readme: what's different, how to install, limits
   - remove the original's workflows, sponsor button and bots
5. **Try it here**: in a clone of the app's repository that has both commits,
   `scripts/build.sh <app> <custom commit> <original commit> <output folder>`. It checks out other commits, so use a
   separate clone.
6. **Add `apps/<app>.env`** to this repository and a row to the table in README.md. Pushing that starts the build.
7. **Check the release** and give Wilco the link to it, and the address to add to Obtainium.

There are no keys to set up: the signing key is in this repository's secrets. Never ask Wilco for it, and never put it
in a chat, a file or an app's repository.

## Add or change a feature

Work in the app's repository, on top of `main`:

1. If `main` is behind the original, first rebase it (see below).
2. Commit the change with a trailer `Custom-Feature: <name>`, and list the name in `.wilco/features.txt`. Put that line in
   the `fork-setup` commit, or in an extra commit with the trailer `Custom-Feature: fork-setup`.
3. Add tests, and add what the feature does to the app's `.github/README.md`, in plain words.
4. Push `main`. The next check builds it within 6 hours. To build right away, run the *Build* workflow here.

## Fix "needs attention"

The issue names the commit and files that conflict. In the app's repository, rebase `main` onto the original's newest
code, solve the conflicts, run the tests, and push with `--force-with-lease`. Every released version stays available
through its tag. The issue closes itself after the next complete build.

## Security

The *build* job runs code from the apps, so it must never get secrets. The *publish* job has the secrets, so it must never
run code from an app. Keep them separate.
