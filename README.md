# Wilco's apps

Open source Android apps, changed to my liking. Each app is named **Wilco's X**, installs next to the original, follows
the original's newest code by itself, and has its APK under *Releases* in its own repository. This repository builds,
signs and publishes them.

| App | Repository | Original | Built by |
|---|---|---|---|
| Wilco's Dictate | [wilcos-dictate](https://github.com/wilcooo/wilcos-dictate) | [Dictate Keyboard](https://github.com/DevEmperor/DictateKeyboard) | this repository |
| Wilco's Thunderbird | [thunderbird-android-custom](https://github.com/wilcooo/thunderbird-android-custom) | [Thunderbird](https://github.com/thunderbird/thunderbird-android) | itself (made before this repository) |

**A new app:** tell an AI agent "make me a Wilco's X". It should read [AGENTS.md](AGENTS.md), which has the steps and my
preferences. Claude finds it through the skill in [skills/wilcos-app](skills/wilcos-app/SKILL.md).

**On the phone:** add the app's repository to [Obtainium](https://github.com/ImranR98/Obtainium) once, and it installs
every update.

**When something breaks:** an issue named *Wilco's X needs attention* is opened here. The last release keeps working.
Three times a week an AI check-up looks for these issues and fixes them. It only asks me something if a feature can't stay
the way it was. I can also ask an agent to do it right away.

## How it works

Every 6 hours, [the build](.github/workflows/build.yml) compares each app in [`apps/`](apps) with its original. If
either has new code, it applies my commits onto the newest original, runs the tests, and publishes the signed APK.
GitHub can't tell us when somebody else's repository changes, which is why it checks by the clock. To build right away,
use *Run workflow* on the [Build page](https://github.com/wilcooo/wilcos-apps/actions/workflows/build.yml).

## The secrets

They're in this repository's [Actions secrets](https://github.com/wilcooo/wilcos-apps/settings/secrets/actions), once
for all apps, so a new app needs no keys. Nobody can read them back, also not agents; only the publish job uses them, and
that job never runs code from an app.

| Secret | What it is |
|---|---|
| `WILCO_KEYSTORE_BASE64` | The signing key file (PKCS #12), as base64 |
| `WILCO_KEYSTORE_PASSWORD` | Its password |
| `WILCO_KEY_ALIAS` | The name of the key in the file |
| `WILCO_RELEASE_TOKEN` | A fine-grained GitHub token that may write *Contents* in all my repositories, for publishing releases |

**Keep a backup of the key file and its password outside GitHub.** Android only accepts updates signed with the same
key. Without it, every app has to be uninstalled and set up again.
