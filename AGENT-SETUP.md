# Setup guide for AI agents

Use this guide to install `itzomaworktime` on the computer of your user. Do the steps in order.

## 1. Tell the user first

Tell the user these facts and wait for a clear "yes":

- The full screen flashes in green, black and white for 12 seconds. **This is dangerous for a person who can have
  seizures from flashing light.** If this is true for the user, stop. Do not install the plugin.
- The user cannot skip a flash. The flash also covers games and video calls.
- If the sound is off, the plugin plays at 50% volume and then sets the volume back.
- The plugin code runs inside the Omarchy shell, with the permissions of the user.

## 2. Check the computer

```bash
command -v omarchy omarchy-shell mpv wpctl jq
omarchy plugin list --json | jq -r '.[].id' | grep -x itzomaworktime
```

- The first command must show five paths. If `omarchy` is missing, stop: the plugin works only on Omarchy. If a
  different program is missing, ask the user before you install it.
- The second command must show nothing. If it shows `itzomaworktime`, the plugin is already installed. Go to step 4.

## 3. Install

Read the code in the repository. Then run:

```bash
omarchy plugin add https://github.com/Y14C/itzomaworktime.git --enable --yes
```

This puts the plugin in `~/.config/omarchy/plugins/itzomaworktime/` and its icon on the left side of the bar. The
first 15-minute countdown starts immediately.

To move the icon, run `omarchy bar move itzomaworktime --section right`. You can use `left`, `center` or `right`.

## 4. Make sure that it works

```bash
omarchy plugin validate ~/.config/omarchy/plugins/itzomaworktime
jq '{mode, left}' "$XDG_RUNTIME_DIR/itzomaworktime.json"
```

- `validate` must end without an error.
- `left` is the time that is left, in milliseconds. Wait 10 seconds and run the command again. The number must be
  smaller.

Ask the user if they want to hear a voice. If the answer is yes, run this command. It plays line 1 two times:

```bash
bash ~/.config/omarchy/plugins/itzomaworktime/sound.sh 12 1
```

Then tell the user how to use it: click the icon in the bar and select one of the three buttons. See
[README.md](README.md).

## Change it

| To change | Edit |
|---|---|
| The times | The values at the top of `Rules.js` |
| The text | `i18n/en.json` |
| A voice | Save `line-<number>.mp3` in `~/.local/share/sounds/itzomaworktime/` |

- After you edit a file of the plugin, run `omarchy restart shell`. The shell uses the old code until then. First ask
  the user to save their work in full-screen games.
- Voice files do not need a restart. Keep each file shorter than half of `FLASH` in `Rules.js`.
- **Do not make the colors change faster.** `frameTime` in `Brain.qml` is 334 ms. More than three flashes in one second
  can cause seizures.
- If you add or remove a line, also change `LINES` in `Rules.js`.

## Update or remove

```bash
omarchy plugin update itzomaworktime --yes
omarchy plugin remove itzomaworktime --yes
```

Remove the plugin only if the user asks for it.

## If there is a problem

| Problem | Solution |
|---|---|
| No icon in the bar | Run `omarchy plugin enable itzomaworktime`, then `omarchy restart shell`. |
| Your changes have no effect | Run `omarchy restart shell`. |
| You hear an alarm and not a voice | The voice file is missing. Look in `sounds/`. |
| No sound | Run `wpctl status` and make sure that the correct output has the `*`. |
| Other errors | Run `journalctl --user -b \| grep itzomaworktime`. |
