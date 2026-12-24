# itzomaworktime

![This plugin does not watch you. No monitoring, no tracking, no analytics. The self-control must come from you.](assets/disclaimer.svg)

> [!IMPORTANT]
> **It trusts you.** This plugin does not check if you really work. It does not monitor your screen, your apps or your
> activity. It has no tracking and no analytics. It only knows which button you clicked, and if the screen is locked,
> the screensaver is on or the computer sleeps.
>
> Thus you must be honest with yourself. If you click "I am already working", then work. The plugin gives you the push.
> The self-control must come from you.

A bar plugin for [Omarchy](https://omarchy.org) that stops you from wasting time.

You get 15 minutes to relax. Then the full screen flashes and a loud voice or alarm tells you to go to work.
You cannot skip the flash. There is no off button.

> **Warning:** This plugin flashes bright colors on the full screen. Do not use it if flashing light can cause you
> to have a seizure.

## What it does

A 15-minute countdown starts when you sign in. The bar shows the time that is left. Click it to see three buttons:

| Button | Result |
|---|---|
| **I am already working** | The countdown stops for 1 hour. Click again to go back to 1 hour. |
| **I am playing game** | You get 1 hour. You can add time, up to 2 hours of play in a row. |
| **Just 15 more minutes** | You get more time. You can click it one time in each countdown. |

A small label shows when 1 minute is left. At zero, the screen flashes for 12 seconds. Then a new countdown starts.

The timer gets stricter if you ignore it:

- Each new countdown is shorter: 15, then 10, then 5 minutes. Then it starts again at 15.
- Each "more minutes" click gives less time: 15, then 10, then 5 minutes.
- If you ask for more minutes, you get no warning before the flash.
- After 2 hours of play, the game button stops. Work for one full hour to get it back.

One full hour of work sets everything back to the start.

The timer pauses when the screen is locked, when the screensaver is on, and when the computer sleeps.

## Examples

**You doomscroll and ignore it.**
You sign in at 9:00. The screen flashes at 9:15. You continue to doomscroll. It flashes again after 10 minutes, and then
after 5 minutes.

**You ask for more time.**
There are 3 minutes left. You click "Just 15 more minutes". Now you have 18 minutes. The button is off until the next
countdown, and the next click gives only 10 minutes.

**You work.**
You click "I am already working". Nothing disturbs you for 1 hour. Then a 15-minute countdown starts. If you still
work, click the button again.

**You try to cheat with games.**
You play for 2 hours. You click "work" and then "game" again. The game button stays off, because the plugin counts the
minutes that you played.

**You go to lunch.**
You lock the screen for 45 minutes. When you come back, you get a new 15-minute countdown.

## Install

```bash
omarchy plugin add https://github.com/Y14C/itzomaworktime.git --enable
```

The sound needs `mpv` and `wpctl`.

The plugin runs inside the Omarchy shell. Read the code before you install it.

**Do you use an AI agent?** Tell it to read [AGENT-SETUP.md](AGENT-SETUP.md) and to install the plugin for you.

## The six lines

The plugin selects one line at random for each flash. You see the line and you hear it. The voice says it two times.
No line comes back until you get all six.

| Line | Sound file in `sounds/` |
|---|---|
| Get to work, GI. You need to make money, GI. | `line-1-get-to-work-gi.mp3` |
| You are losing this war, GI. The feed is winning. | `line-2-you-are-losing-this-war-gi.mp3` |
| Nobody pays you to scroll, GI. Go back to your desk. | `line-3-nobody-pays-you-to-scroll-gi.mp3` |
| How much more time do you want to waste, GI? It's limited, GI. | `line-4-how-much-more-time-do-you-want-to-waste-gi.mp3` |
| Your rivals are working, GI. Are you? | `line-5-your-rivals-are-working-gi.mp3` |
| The feed has no end, GI. But your life does, GI. | `line-6-the-feed-has-no-end-gi.mp3` |

The voice is made with AI. No person said these lines.

If your sound is off, the plugin plays at 50% and then sets your volume back.

## Use your own voice

Record a line and save it in `~/.local/share/sounds/itzomaworktime/`. Start the file name with the number of the line,
for example `line-1.mp3`. Keep it shorter than 6 seconds. The plugin uses your file and not the supplied file.

To change the text, edit `i18n/en.json`. Then run `omarchy restart shell`.

## How it works

| File | Function |
|---|---|
| `Rules.js` | The rules of the timer. Change the times here. |
| `Brain.qml` | Counts the time, finds out if you are away, and draws the flash. |
| `BarWidget.qml` | The icon in the bar and the card with the buttons. |
| `sound.sh` | Plays the sound and controls the volume. |
| `i18n/en.json` | All the text. |
| `sounds/` | The six voice files. |

The plugin keeps its state in one small file in `$XDG_RUNTIME_DIR`. It does not use the network.

## License

Open source, with the [MIT license](LICENSE).
