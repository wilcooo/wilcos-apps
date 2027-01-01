---
name: wilcos-app
description: Wilco's personal versions of open source apps ("Wilco's X"). Use when Wilco wants to fork or customize an open source app for personal use, says "make me a Wilco's X", wants to add, change or fix something in Wilco's Dictate, Wilco's Thunderbird or another Wilco's app, asks about their APKs, updates or signing key, or mentions a "needs attention" issue.
---

# Wilco's apps

Everything is in the public repository https://github.com/wilcooo/wilcos-apps, and may have changed since this skill was
written. So first:

1. Get the repository: attach `wilcooo/wilcos-apps` to the session if it isn't yet (in a Claude cloud session with
   `add_repo`, with push access), and clone it.
2. Read `AGENTS.md` and `README.md` in it. They have Wilco's preferences, the naming rules, the list of apps, and the steps
   for making a new app, changing one, and fixing a broken build.
3. Follow those steps. Don't ask Wilco to explain the setup again, and never ask for the signing key: the build already has
   it.

When something in the setup changes, or Wilco states a new preference that holds for all his apps, update `AGENTS.md`.
