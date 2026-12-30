# For Claude Code, Codex and other coding agents

You are probably here because someone wants to put an old iPad or iPhone to use. This file tells you what you need for that. Talk to them in their
language, in plain words: many are tinkerers, not programmers.

## What is in this repository

| Folder | What it is |
|---|---|
| `connector/` | **SessCue Connector**: puts one HTML page from the Mac on an old iPad or iPhone, through the charging cable only, and reports touches back. Swift, no dependencies. |
| `mac/` | **SessCue**: shows which Claude or Codex session is waiting. One program that uses the Connector. |
| `tafel/` | SessCue's page (`tafel.html`), the best example of a page that looks good from iOS 9 to 26. |

Two things people ask for:

1. **"I want SessCue."** Nothing to build. Point them to [README.md](README.md) (German: [README.de.md](README.de.md)).
2. **"I want something of my own on my old iPad"**, such as buttons for the Mac, readings, a clock. Follow the steps below. You write one page and one
   small program. You normally **don't change** the Connector.

## Ask first

- Which device, and which system version? On the device: **Settings → General → About**. This decides what works, see "Other iOS versions".
- What should it show, and what should a touch do on the Mac?
- Is the Connector already installed? Is SessCue?

## 1. Get the Connector running

Check whether it runs: `pgrep -lf SessCueConnector`. If not:

- **Ready-made:** the download in [connector/README.md](connector/README.md#install). SessCue itself isn't needed for something of your own.
- **Or build it** (Apple chip, macOS 26 or higher). It needs Apple's Command Line Tools (`xcode-select --install`), not Xcode, and takes about a minute:

  ```
  bash connector/bauen.sh
  ditto "connector/build/SessCue Connector.app" "/Applications/SessCue Connector.app"
  open "/Applications/SessCue Connector.app"
  ```

Ask before you replace a copy that is already in "Applications".

Then the person prepares the device once: trust the Mac, turn on Web Inspector, turn off Auto-Lock, open the page. Walk them through
[Prepare each device](connector/README.md#prepare-each-device-once) and [Start the display](connector/README.md#start-the-display) one step at a time.
Only they can do this. A small iPad in the Mac's menu bar shows the state of each device.

The device needs no Wi-Fi. For an old device without security updates, airplane mode is the better choice.

## 2. Write the page and the program

Put both in a folder of their own, for example `my-panel/`. This pair works as it stands. Start with it, get it onto the device, then build on it.

`my-panel/page.html`

```html
<!doctype html>
<html><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, user-scalable=no">
<style>
*{box-sizing:border-box;margin:0;padding:0}
body{background:#0b0d10;color:#eef1f4;font-family:-apple-system,"Helvetica Neue",sans-serif;padding:20px;-webkit-user-select:none}
#top{font-size:34px;font-weight:700;margin-bottom:20px}
.row{display:-webkit-flex;display:flex;-webkit-flex-wrap:wrap;flex-wrap:wrap}
.key{width:200px;height:130px;margin:0 14px 14px 0;padding:18px;font-size:25px;font-weight:700;border-top:5px solid;border-radius:6px;
  cursor:pointer;-webkit-tap-highlight-color:rgba(0,0,0,0);touch-action:manipulation}
.key span{display:block;margin-top:6px;font-size:16px;font-weight:400;opacity:.75}
.pink{background:#ff2e93;border-color:#ffa6d2}
.blue{background:#1b62bd;border-color:#7fc0ff} .orange{background:#e07b00;border-color:#ffcf6b} .purple{background:#7a45e0;border-color:#c9abff}
.teal{background:#0b9396;border-color:#7deeea} .red{background:#d22f2b;border-color:#ff9a94} .off{background:#23272e;border-color:#4a525c;color:#a3acb7}
.on,.pressed{border:5px solid #39ff14;padding:18px 13px}
</style></head><body>
<div id="top">–</div>
<div class="row">
<div class="key orange" data-id="calculator">Calculator<span>open</span></div>
<div class="key pink" data-id="notes">Notes<span>open</span></div>
</div>
<script>
function report(m){window.webkit.messageHandlers.connector.postMessage(m);}
window.onerror=function(text,file,line){report({error:String(text),line:line});};
window.show=function(s){try{                    // the Connector swallows errors in here, so report them yourself
  document.getElementById('top').textContent=s.clock+'  ·  load '+s.load;
}catch(e){report({error:'show: '+e});}};
var keys=document.querySelectorAll('.key');
for(var i=0;i<keys.length;i++)(function(k){k.addEventListener('click',function(){
  k.classList.add('pressed');setTimeout(function(){k.classList.remove('pressed');},250);
  report({press:k.getAttribute('data-id')});},false);})(keys[i]);
report({ready:true,width:window.innerWidth,height:window.innerHeight,agent:navigator.userAgent});
</script></body></html>
```

`my-panel/panel.py`

```python
#!/usr/bin/env python3
import json, os, pathlib, socket, struct, subprocess, threading, time

SOCKET = pathlib.Path.home() / "Library/Application Support/SessCue Connector/socket"
PAGE = pathlib.Path(__file__).with_name("page.html")
ACTIONS = {                                     # the page only sends a name, the commands stay here
    "calculator": ["open", "-a", "Calculator"],
    "notes": ["open", "-a", "Notes"],
}

def send(s, message):
    data = json.dumps(message).encode()         # at most 1 MB
    s.sendall(struct.pack(">I", len(data)) + data)

def receive(s):
    def read(n):
        data = b""
        while len(data) < n:
            part = s.recv(n - len(data))
            if not part: raise ConnectionError("Connector closed the connection")
            data += part
        return data
    return json.loads(read(struct.unpack(">I", read(4))[0]))

def state():
    return {"clock": time.strftime("%H:%M"), "load": round(os.getloadavg()[0], 1)}

def feed(s):
    while True:
        try: now = state()
        except Exception as e: print("state failed:", e, flush=True); now = None
        try:
            if now: send(s, {"type": "state", "state": now})   # always the complete state, not just what changed
        except OSError: return
        time.sleep(2)

def run():
    with socket.socket(socket.AF_UNIX) as s:
        s.connect(str(SOCKET))
        receive(s)                              # {"type": "hello", …}
        send(s, {"type": "page", "html": PAGE.read_text(encoding="utf-8")})
        threading.Thread(target=feed, args=(s,), daemon=True).start()
        while True:
            m = receive(s)
            print(m, flush=True)
            command = ACTIONS.get(m.get("press"))
            try:
                if command: subprocess.Popen(command)
            except OSError as e: print("action failed:", e, flush=True)

while True:
    try: run()
    except OSError as e: print("not connected, trying again:", e, flush=True)
    time.sleep(3)
```

Start it with `python3 my-panel/panel.py`. **It must keep running when your own session ends:** start it detached (`nohup … &`) and check with `pgrep` afterwards, or put
the command into a `Start.command` file (`chmod +x`) that the person double-clicks. Any language that can open a Unix socket will do. The messages are in
[For developers](connector/README.md#for-developers).

## 3. Check it, don't assume it

- **`{'ready': True, 'width': 1024, …}` in the output is the proof:** this message comes from the device itself. Without it, nothing is on the
  screen. One line arrives per device, again after each reconnect. An iPad from iPadOS 13 on calls itself a
  Mac in `agent`; tell the devices apart by their size.
- **`{'error': …}`** is a JavaScript error on the device. An error while the script starts, or a syntax error, reports nothing: then `ready` is missing. So put
  `report({ready:…})` last, check the script on the Mac first, and remember that Mac Safari accepts far more than iOS 9 does.
- **You can't see the device.** Have the person look, or ask for a photo. Ask them to touch every key once, and watch the output.
- To see the layout on the Mac, render the page at the sizes from the `ready` messages, with a `window.webkit` stub and a sample `show({…})` call. A `WKWebView` and
  `takeSnapshot` in 20 lines of Swift do it reliably; headless Chrome often hangs and can't get as narrow as a phone. Don't spend long on it, a photo is quicker.

## Rules for the page

- **One file.** No external scripts, styles, fonts or pictures; embed pictures as `data:` URLs. At most 1 MB.
- **iOS 9 to 12: only ES5.** No `let`, `const`, arrow functions, template strings, `fetch`, `Promise` helpers. In CSS no grid and no `gap`; write flexbox with
  and without `-webkit-`. If in doubt, copy what `tafel/tafel.html` does.
- Scripts go into `<script>` without `src`, and each runs in a function of its own. Attach what must be reachable from outside to `window`.
- `addEventListener` instead of `onclick="…"`. There is no `load` event. Touch targets at least 60 points high.
- Keys react to `click`, never to `touchstart` or `touchend`: swiping sideways switches to the next program, and a key must not fire on the way. A slider, or anything
  else that is dragged sideways, calls `stopPropagation()` on `touchstart`.
- No links like `href="#…"`, no change of `location`: the Connector recognizes its page by the address and would lose it.
- Nothing survives a reconnect: the page is written anew. Keep everything worth remembering in your program.

## Make it look good

- **Use color.** Give every key a color of its own, as a filled area and not just as a thin line or an icon, and keep it: people find a key by its color long
  before they read it. The colors in the template go well together on black.
- **Show the state.** The glowing neon green outline (`on`) means: this is on right now. `off` turns a key gray, red means "muted" or "stopped".
- Fill the screen. Large type, few words, readings as big numbers with a bar or a curve next to them. The device stands an arm's length away.

## What to know about the Connector

- **Several programs side by side:** the person swipes left or right on the device to get from one to the next, SessCue included. Tell them. So don't put everything
  on one page: a second program with a page of its own is often simpler.
- **Which one is visible:** the one that sent its first page last. Once someone has swiped on a device, it stays with that choice until that program quits. So if `ready` is
  missing from a device, first have the person swipe there.
- **Each device has its own choice,** the iPad your keys and the iPhone your readings, for example. Your page still has to fit every device: check `window.innerWidth`.
- **SessCue on the same Mac** goes well together with it. After a restart of the Mac, chance decides which one comes first, a swipe fixes that. If SessCue started the
  Connector, it also quits it when SessCue quits. For a device that isn't meant to depend on SessCue, turn off **Show the board on iPad or iPhone** in SessCue's settings, open the
  Connector once more and turn on **Open at Login** in its menu.
- When the Mac's screens turn off, the device goes black. If the Mac stops sending, the device says so after about 15 seconds. Both come by themselves.

## Safety

- The page sends names, never commands. Never run text that comes from the page.
- Show text from outside (mail, names, messages) with `textContent`, never `innerHTML`. Otherwise that text could press keys.
- The keys also work while the Mac is locked. Whoever can touch the device can press them.
- Don't build a key that approves something nobody has read, such as a permission request of a coding agent. Bring its window to the front instead.
- Keys that delete, send or lock something should ask first or need a second touch.
- Never reset, update or sign in on the device without being asked. An update usually can't be undone, and old apps may be gone for good.
- The person's data stays on the Mac. Don't add a network connection unless they want one.

## Start it automatically

When it works and the person wants it, stop the copy you started by hand and install a LaunchAgent in `~/Library/LaunchAgents` (`RunAtLoad`, `KeepAlive`, absolute
paths, `StandardOutPath` for the messages). Keep the folder out of Documents, Desktop and Downloads, where macOS blocks background programs. `/usr/bin/python3` needs the
Command Line Tools. Tell them how to remove it. Some actions make macOS ask for permission once
(controlling other apps, microphone, calendar); say so beforehand. Apple's Shortcuts are a good way to reach lights, Focus and much more:
`shortcuts run "Name"`.

## Other iOS versions

Tried on real devices: **iOS 9.3.6, iOS 16.1, iPadOS 17.7 and iPadOS 26.7**. The Connector tries every other version too, and its menu adds a gray line under the
device, "System 18.2 has not been tested yet" (with the device's version). If that attempt fails, adapting it is the interesting part, and it needs the person and the
device at hand.

There are two ways to talk to the Web Inspector. In the code, `alt` (German for "old") chooses between them: `Geraet.sprechweise(_:)` in
`connector/Sources/Kabel/Geraet.swift`, called in `verbinde()`. A major version below 11 gets the old way, 11 and later the new one.

| | `alt == true` (up to iOS 10, tried: 9) | `alt == false` (from iOS 11, tried: 16, 17, 26) |
|---|---|---|
| Messages | wrapped in `WIRFinalMessageKey` / `WIRPartialMessageKey` | not wrapped |
| Commands | sent directly | wrapped in `Target.sendMessageToTarget` |
| Page it writes to | icon on the Home Screen, `data:text/html…` in `com.apple.webapp` | exactly `data:,sesscue`, opened by the full-screen Home Screen icon or in a Safari tab |

From iOS 11 on the icon's web clip has `FullScreen: true` (`Profil.swift`), so its page runs in `com.apple.SafariViewService` (`Programme.vollbild`), not in
Safari. The check for the address is the same for both (`Programme.ziele`, `Seite.istUnsere`, `Seite.geprueft`). If both have the page open, the one in
front takes over (`Geraet.uebernimmt`, `Programme.istVorn`, from `WIRIsApplicationActiveKey == 2`).

What other projects report and we have **not** tried: the first change came with iOS 11, the second with iOS 12.2. So iOS 10 is probably like iOS 9, iOS 13 to 15,
18 and anything after 26 like iOS 16 (26 itself is tried), and iOS 11 to 12.1 needs a mix. For a mix, or if the page has to be a different one, split `alt` into
its three parts, one per row of the table (`Inspektor.verpacke`, `Geraet.befehl` and `rechne`, `Programme.ziele` with `Seite.istUnsere`).

If the attempt fails:

1. Look at `Geraet.sprechweise(_:)` (the rule: `haupt < 11` gives `alt`) and change `alt` for that version. Build, quit the running Connector, start the new one.
   Once it works, add the major version to the list of tried versions there.
2. Which page can it use? Have the person type `data:,sesscue` into a new Safari tab (the menu item **Send Start Icon…** is offered from iOS 11 on, once the device
   trusts the Mac and Web Inspector is on; its icon opens the same address, in full screen on the versions tried). If a page with just the word "sesscue"
   appears, use that way. If not, try the icon way of iOS 9 (`erklaere` in
   `Geraet.swift`, `Startseite.swift`).
3. The Connector's menu shows how far it gets, in plain sentences: *connecting…* → *doesn't trust this Mac yet* → *turn on Settings → Safari (iOS 18 or later:
   Apps → Safari) → Advanced → Web Inspector* → *unlock and tap the “SessCue” icon (not there yet? “Send Start Icon…” or a new Safari tab with data:,sesscue)* →
   *showing the display*. It also asks for Web Inspector if the device hangs up twice before saying anything, which a wrong `alt` might cause as well, although
   Web Inspector is on. Very old systems (iOS 8 and earlier) may stay at *connecting…*.
4. If it stops at "unlock and tap the “SessCue” icon …" although the page is open, print what `verarbeite` receives in `Geraet.swift`. A page list without your
   address means a wrong address, a list with it but no answer means the wrong way of talking. This is what to expect from iOS 11 to 12.1, which needs the mix
   described above.
5. If it works, please tell us in an [issue](https://github.com/minimaltools4mac/sesscue/issues) which device and version it was. Ask the person first, and
   leave out names and serial numbers.

## If you change the Connector or SessCue

- `swift test --package-path connector` and `swift test --package-path mac` must pass; `bash connector/bauen.sh` and `bash mac/bauen.sh` build app and DMG.
- Names and comments in the code are German. Text for people exists in German and English: `t("deutsch", "english")`.
- `connector/Sources/Naht` holds the seam between both halves, `Kabel` the cable and Web Inspector side, `Anschluss` the socket side.
- **Don't loosen the check for the address** (`Seite.istUnsere`). A blank page such as `about:blank` inherits the origin of the website that opened it, which
  could then read along. `data:,sesscue` always has an origin of its own. This holds for Safari and `com.apple.SafariViewService` alike; the latter also shows
  web pages inside other apps.
- Only one program at a time can talk to a page through the Web Inspector. If a second one holds it, the device stays at "Connecting to the Mac…".
