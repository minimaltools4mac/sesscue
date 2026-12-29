# SessCue

**SessCue shows you at a glance which of your Claude and Codex sessions is waiting for you.** Click its card, and the right window comes to
the front.

If you run several sessions at once, you know the problem: one finished ten minutes ago, another is asking for permission, and both are in
windows you can't see right now. SessCue plays a sound and shows you which one needs you.

[Deutsche Fassung](README.de.md)

<p align="center"><img src="bilder/tafel-en.png" width="884" alt="The SessCue board: three sessions waiting for you on the left, working and idle ones on the right"></p>

## What the app does

- **One board for all sessions:** on the left, under *Your turn*, is what's waiting for you. On the right is what's still working or idle.
  Each card shows the project, the name of the session and how long it has been waiting.
- **One click takes you there:** the matching window comes to the front, even if it is down in the Dock. Its edge lights up briefly so you can spot it
  among the others.
- **A sound when you're needed:** when a session is done, has a question, asks for permission or stops with an error. While your microphone
  is on, SessCue stays silent. If you like, a voice tells you which project it is.
- **Claude and Codex:** Claude Code in the terminal and in the Claude app, Codex in the terminal and in the ChatGPT app.
- **A sound and color for each project:** right-click a card to choose them.
- **On an old iPad or iPhone, too:** with the companion app [SessCue Connector](connector/README.md), the board stands on the desk next to
  you, using nothing but the charging cable.
- **English and German,** following the language of your Mac.
- **Free.** The app sends nothing over the internet. Everything stays on your Mac.

## Will it run on my Mac?

Click the Apple logo in the top left corner of your screen, then **About This Mac**.

- Next to **Chip** it must say "Apple", for example "Apple M2". If it says "Processor" and "Intel", SessCue does not run on this Mac.
- Next to **macOS** the number must be 26 or higher. If it is lower, a free update helps, every Mac with an Apple chip can get it: System Settings → General → Software Update. So far, we
  have only tried SessCue with macOS 27.

You also need **Claude Code**, Anthropic's program that lets Claude work on your Mac. **Codex** by OpenAI is optional. SessCue does not show
chats on claude.ai or chatgpt.com in your browser.

## Install

1. **Download and open.** Click [**Download SessCue**](https://github.com/minimaltools4mac/sesscue/releases/latest/download/SessCue.dmg). If Safari
   asks whether you want to allow downloads, click **Allow**. Then open the **Downloads** folder in the Finder (the blue face at the bottom
   of your screen) and double-click **SessCue.dmg**.
2. **Drag it to "Applications".** A small window opens. In it, drag SessCue onto the **Applications** folder with the mouse. That is where the
   apps on your Mac are kept. Then close the small window, and from now on always open SessCue from the "Applications"
   folder.
3. **Open it for the first time.** The first time, your Mac blocks the app. It says that Apple could not verify that it is free of malware
   (harmful software). This doesn't mean that anything bad was found. Apple hasn't looked at the app at all: we haven't sent it
   in, because that costs money and SessCue is a free spare-time project. The complete program code is public here, so anyone can read what the app does. If you
   are unsure, first show this page to someone who knows about computers and whom you trust.
   Now open it: click the blue face at the bottom of your screen. In the window that opens, click **Applications** in the list on the left, then double-click
   SessCue. In the
   message, click **Done**, not the blue button *Move to Trash* (or *Move to Bin*).
4. **Choose "Open Anyway".** Click the Apple logo in the top left corner, then **System Settings**, then **Privacy & Security** on the left.
   Scroll all the way down. Click **Open Anyway** next to SessCue. Another warning with the same meaning appears: click **Open Anyway** there
   too, again not the blue button. If your Mac asks for a password, it is the one you use to log in to your Mac. If you don't see
   the button, double-click SessCue once more as in step 3, then look again.

The board now opens. If any Claude sessions are running, they appear on it after a few seconds. Now you just need to connect it.

## Set it up

1. **Connect Claude Code.** Click the gear in the top right corner of the board. The *Settings* window opens. At the very bottom, click
   **Connect** next to **Claude Code**. It now says "Set up, no events yet". That's normal, and you don't need to restart Claude Code: after your first task, it says
   "Connected" with the time. Only with this connection does SessCue know right away when a session is done, so that it can play its sound.
2. **Connect Codex.** If you don't use Codex, skip this step. Otherwise, in the same window, click **Connect** next to **Codex**. If Codex is running in the terminal, quit it
   and start it again. Codex tells you that there are new "hooks", which are commands that report something, and asks you to review them. They
   come from SessCue. Choose **Trust all and continue**. Also quit and reopen the ChatGPT app.

**How to tell that it works:** open Claude Code as you always do, in the Claude app or in the terminal, and give it a small task, for example "Say
hello". The session, which means this conversation, appears on the board under *Working*. As
soon as it is done, you hear the sound, and it moves to *Your turn*.

## Use it

- **Click a card:** the session's window comes to the front, and the card is marked as seen. In the Claude app and the ChatGPT app, you
  get exactly the right session. In Visual Studio Code, you get the right window if the session's folder is open there. For Codex in the terminal, SessCue
  uses the app where Claude Code last ran. We have tried the terminal inside Visual Studio Code,
  but not yet separate terminal apps.
- **Which sessions the board shows** is up to you: in Settings, at the very top, next to *Show sessions*, choose **Open only**, **Last 24 hours** or **All
  running**. Each choice has a short explanation underneath. You always see what's working or asking for permission. The rest is tucked away at the bottom right in
  the line *more sessions*; click it to unfold them.
- **Show what it's about:** turn this on in Settings, and each card shows one sentence from the latest reply. SessCue only reads it on your Mac
  and doesn't keep it.
- **Full screen:** the board looks good on a second display. At the very top of your screen, on the right in the row with the clock, click
  the SessCue symbol (small stacked rectangles with a little person), then **Full Screen (Esc to Exit)**. The Esc
  key takes you back.
- **Closed the board?** SessCue keeps running and still plays its sound. Double-click SessCue in the "Applications" folder, and the board is back. If
  nothing happens, double-click it again.
- **Always there:** click the SessCue symbol at the top, then **Open at Login**. Otherwise, open SessCue yourself after restarting your Mac.

## What the app may do, and why

SessCue needs no special permissions: no screen recording, no access to your microphone, camera or keyboard. macOS tells every app whether the
microphone is on; SessCue cannot listen in.

- **Connect** adds a command to the settings of Claude Code and Codex that tells SessCue: "Session X is done". It writes the time, the session's
  ID and its folder to a file on your Mac. Only if you turn on *Show what it's about* does it also put the latest reply there briefly; SessCue reads
  and deletes it. Before SessCue changes the settings, it saves a copy in the same folder.
  **Disconnect** removes the entry again.
- **Reading:** SessCue looks up which sessions are running, what they are called and which folder they work in. For Codex, it also
  searches the conversation file for the status; nothing from it is shown or stored.

## Good to know

- **Tested** on a MacBook Pro with M5 Max and macOS 27.3, with Claude Code 2.1 and Codex 0.172 in Visual Studio Code, the Claude app and the
  ChatGPT app. We have not tried other Macs or macOS 26 yet.
- **The sound** comes about six seconds after Claude asks for permission. We have not yet tested it for multiple-choice questions and errors in daily use.
- **Codex and permissions:** after you allow Codex to do something, *Needs your approval* can stay for up to half a minute. Codex does not report
  that you agreed.
- **Closing a terminal with Codex:** the card disappears after about a minute.
- **After an update** of Claude Code, Codex or the apps, cards may be missing. SessCue reads information that is not officially documented. In that
  case, only a new version of SessCue helps.

## If something goes wrong

- **I can't find SessCue:** there is no icon in the Dock, the row of apps at the bottom. Double-click SessCue in the "Applications" folder, and the board opens. If
  nothing happens, double-click it again. The symbol is at the very top of your screen, on the right in the row with the clock: small stacked rectangles with a little person.
- **There is no sound:** click the gear. Does it say "Connected" with a time next to *Claude Code*? Is *Chime when a session needs you* on? If the
  screen is off or the microphone is on, SessCue is silent on purpose.
- **Codex cards are missing or stay "Idle":** repeat step 2 under "Set it up".
- **A session is missing:** look under *more sessions* at the bottom right, or set *Show sessions* to **All running**.
- **"SessCue is damaged":** move SessCue and "SessCue.dmg" to the Trash, then download the app again.

## Remove

1. Double-click SessCue in the "Applications" folder, click the gear in the top right corner of the board, then **Disconnect** next to *Claude Code*, and next to *Codex* if you connected it.
   Do this first, or Claude Code and Codex keep writing events to a file for SessCue, even after you delete it.
2. Click the SessCue symbol at the top of your screen. If there is a check mark next to *Open at Login*, click it. Open the menu again and click
   **Quit**.
3. Drag SessCue from the "Applications" folder to the Trash, along with **SessCue.dmg** from the "Downloads" folder.

A small folder with the times of the latest events and the copy of the settings stay behind. Neither does any harm; "For experts" says where they are.

## For experts

- **Where the information comes from:** `claude agents --json` and `~/.claude/sessions`; for Codex `~/.codex/thread-writer-locks`,
  `~/.codex/state_*.sqlite` and the session files, all read-only. The hooks are in `~/.claude/settings.json` (Notification, Stop, StopFailure,
  UserPromptSubmit) and `~/.codex/hooks.json` (UserPromptSubmit, PermissionRequest, Stop, Interrupt). The script behind them is
  [`meldung.sh`](mac/hook/meldung.sh).
- **Network:** SessCue talks to the Connector through a Unix socket on the same Mac.
- **Not checked by Apple:** the app is ad-hoc signed, not notarized and not in the App Store.
- **Deleting leftovers:** the folder `~/Library/Application Support/SessCue`, the copies `~/.claude/settings_backup_sesscue_*.json` and
  `~/.codex/hooks_backup_sesscue_*.json`, and the settings with `defaults delete io.github.sesscue`.
- **Trademarks:** Claude and Claude Code belong to Anthropic, Codex and ChatGPT to OpenAI, iPad and iPhone to Apple. SessCue is an independent
  project and not affiliated with any of them.

### Build from source

You need Xcode or the Command Line Tools (`xcode-select --install`).

```
swift test --package-path mac
bash mac/bauen.sh
```

The app and the DMG end up in `mac/build/`. Code comments are in German.

## Build something of your own

An old iPad on the charging cable can do more than show sessions: buttons for your Mac, readings, a clock, whatever you need. You don't have to write
the program yourself. Tell Claude Code or Codex:

```
Get github.com/minimaltools4mac/sesscue, read AGENTS.md there first, and build something for my old iPad with it.
Ask me which device I have, what it should show and what a touch should do.
```

[AGENTS.md](AGENTS.md) is written for them. It explains how to bring a page to the device, how to check it and what to watch out for.

<p align="center"><img src="bilder/beispiel-touchfeld.png" width="435" alt="Eight colored keys that open apps and mute the Mac, with time, processor and battery above"> <img src="bilder/beispiel-mac.png" width="435" alt="Processor, cores, network, memory and battery of the Mac"></p>

Two tries with nothing but this repository and one request, on a third-generation iPad: the keys on the left were built by Claude Code in six minutes, the readings on the
right by Codex in under nine (shown here with sample values). They are examples, not part of the download. Yours will look the way you ask for it.

## Feedback

Found a bug, or tried it on another Mac? Please open an [issue](https://github.com/minimaltools4mac/sesscue/issues) with your Mac model, macOS version and
the version of Claude Code or Codex. You need a free GitHub account for this. Please blur the names of projects and sessions in screenshots first.
SessCue is a spare-time project, so we can't promise response times.

## License

[MIT](LICENSE): free to use, change and share. Provided as is, without warranty.
