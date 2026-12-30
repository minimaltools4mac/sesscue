# SessCue Connector

**SessCue Connector turns an old iPad or iPhone into a small display for your Mac, using nothing but the charging cable.** Together with
[SessCue](../README.md), it shows which of your Claude and Codex sessions is waiting for you. Tap a card, and the right window comes to the front
on your Mac.

You don't need Wi-Fi, an Apple Account on the device or an app from the App Store. Other programs can show something on it, too, see
[For developers](#for-developers).

[Deutsche Fassung](README.de.md)

## Which devices work?

| System on the device | Tested on | How it starts |
|---|---|---|
| **iOS 9** | iPad (3rd generation), iOS 9.3.6 | its own icon on the Home Screen, fills the whole screen |
| **iOS 16, iPadOS 16** | iPhone 8, iOS 16.1.2 | its own icon on the Home Screen, fills the whole screen |
| **iOS 17, iPadOS 17** | iPad (6th generation), iPadOS 17.7.12 | its own icon on the Home Screen, fills the whole screen |
| **iOS 26, iPadOS 26** | iPad Pro 11″ (1st generation), iPadOS 26.7.5 | its own icon on the Home Screen, fills the whole screen |

You find the number on the device under **Settings** → **General** → **About**, next to "Version", "iOS Version" or
"iPadOS Version".

**If your system isn't in the table, the Connector still tries it:** before version 11 the way it does with iOS 9, from version 11 on the way it does with
iOS 16. The menu says so honestly in a gray line under the device, for example "System 18.2 has not been tested yet". iOS and iPadOS 13 to 15, 18 and anything newer than 26
probably work like 16, 17 and 26, but nobody has tried them here. With iOS 11 to 12.1 it will probably not work, iOS 10 and iOS 12.2 to 12.5 are worth a
try, and with iOS 8 and earlier it may stay at "connecting…". If you try such a system, tell us the device and version in an
[issue](https://github.com/minimaltools4mac/sesscue/issues) and whether it worked, without names or serial numbers.

Your Mac needs an Apple chip and macOS 26 or higher, as for [SessCue](../README.md#will-it-run-on-my-mac). The cable must be able to transfer data.
Some cheap cables only charge.

**It is best to use an old device that you no longer carry around with you.** You will turn on its "Web Inspector". This lets a Mac that the device
trusts look into Safari over the cable, and this is exactly the path the Connector uses.

## Install

Install [SessCue](../README.md) first and keep it open. It provides what appears on the device.

1. Download [**SessCue Connector**](https://github.com/minimaltools4mac/sesscue/releases/latest/download/SessCue-Connector.dmg) and double-click
   **SessCue-Connector.dmg** in the **Downloads** folder.
2. In the small window, drag SessCue Connector onto the **Applications** folder.
3. In the Finder, open the **Applications** folder and double-click SessCue Connector. The first time, your Mac blocks this program, too, because we
   haven't had Apple check it. In the warning, click **Done**, not the blue button. Then open **System Settings** → **Privacy & Security** and click
   **Open Anyway** at the very bottom ([in detail here](../README.md#install), steps 3 and 4).

No window opens. You'll find the Connector at the very top of your screen, on the right near the clock: a small iPad. Click it. For each
connected device, the menu says what to do next.

## Prepare each device (once)

1. **Connect and trust.** Connect the device to your Mac and unlock it. If it asks "Trust This Computer?", tap **Trust** and enter the passcode of the
   device. If it doesn't ask, open the Finder on your Mac, click the device in the list on the left and confirm **Trust** there and on the device. If the device
   isn't in the list, try a different cable.
2. **Turn on Web Inspector.** On the device, tap **Settings** → **Safari** → **Advanced** (iOS 18 or later: **Settings** → **Apps** → **Safari** →
   **Advanced**) and turn on **Web Inspector**.
3. **Stop it from locking by itself.** Tap **Settings** → **Display & Brightness** → **Auto-Lock** → **Never**. Remember what it was
   set to before. In iOS 9, **Auto-Lock** is under **General**.

## Start the display

### iOS and iPadOS 11 or later (tested: 16, 17 and 26)

1. On your Mac, click the small iPad at the top, then **Send Start Icon…** under your device. The device is connected by cable and unlocked. Your Mac
   sends it a profile, which is a small settings file.
2. On the device, open **Settings**, tap **Profile Downloaded** at the top, then **Install**. Follow the instructions on the device. It tells you that the
   profile is not signed, which means it has no verified sender. It only contains the icon. The **SessCue** icon then appears on the Home Screen;
   it replaces one that is already there.
3. Tap the icon. The display appears in full screen, without address bar and tabs, like an app of its own. The next time you connect the device, unlock it
   and tap the icon again.

It also works **without the icon**. You can use both side by side: the display appears wherever you are looking.

1. On the device, open **Safari**, then open a **new tab**.
2. Type exactly `data:,sesscue` into the address bar, with the colon and the comma, without spaces and all in lowercase. The **123** key takes
   you to the colon and the comma. Then tap **Go**. A blank page appears with nothing but the word "sesscue".
3. After a few seconds, the display appears. Leave this tab open. The next time you connect the device, unlock it and bring this tab to the front in
   Safari.

**Why this strange address?** The icon opens exactly this address, and you can also type it yourself. It opens a page that exists only on your device
and that Safari keeps apart from all websites. The Connector only writes there. That way, no website can read along.

### iOS 10 and earlier (tested: 9)

1. On the iPad, open **Safari** and type exactly `about:blank` into the address bar, with the colon, without spaces and all in lowercase. The **.?123**
   key takes you to the colon. Then tap **Go**. The page is empty for a moment, then it shows four steps.
2. Follow the four steps. The name field must say "SessCue". After that, there is a **SessCue** icon on the Home Screen.
3. Tap the icon, and the display appears. From now on, this icon is all you need.

## Good to know

- **Several displays:** if more than one program sends something to the device, swipe left or right with one finger to get to the next display. Start in the
  middle of the screen, because at the edge Safari may go back a page instead.
- **Several devices:** you can connect them all at the same time. Each one remembers where you swiped to: the iPad shows your sessions, for example, and the
  iPhone something else. After the Connector restarts, swipe once again.
- **Goes dark when your Mac does:** when the screens of your Mac turn off, the device turns black, too.
- **Power:** some USB ports deliver so little power that the battery slowly drains despite the cable. If so, connect the device directly to your Mac.
- **Starts by itself:** once you have opened the Connector yourself, SessCue starts it along with itself from then on, and quits it again, too. If you don't
  want that, turn off **Show the board on iPad or iPhone** in SessCue's settings. If you use the Connector without SessCue, click the small iPad at the top,
  then **Open at Login**.

## If something goes wrong

- **"No iPad or iPhone connected by cable" although one is:** unplug the cable and plug it back in. macOS sometimes loses a device when you unplug another
  one. If that doesn't help, try a different cable.
- **"No Connection to the Mac" on the device:** is the Connector still running? Is the cable plugged in? The display comes back by itself.
- **"No App Connected":** open SessCue on your Mac. Is **Show the board on iPad or iPhone** turned on in its settings?
- **"System … has not been tested yet":** the gray line is a note, not an error. We haven't tried the Connector with this version, it tries anyway.
  Go ahead as described above. If the menu stays at "unlock and tap the “SessCue” icon …" although the page is open, or asks for Web Inspector although
  it is on, the Connector doesn't fit this system yet. [Claude Code or Codex](#build-something-of-your-own) can adapt it.
- **"Send Start Icon…" is missing from the menu:** it only appears for iOS and iPadOS 11 or later, once the device trusts your Mac and Web Inspector is
  turned on.
- **"Profile Downloaded" is missing in Settings:** a downloaded profile that you don't install disappears again after a while. Keep the device unlocked and
  click **Send Start Icon…** on your Mac again.
- **The connection drops briefly after sending:** this can happen. It comes back by itself.
- **"Safari cannot open the page", or you see a search:** the colon or the comma is missing from the address you typed, or there is a space in it. Type it
  again.
- **It keeps saying "Connecting to the Mac…":** press the Home button and tap the icon again.
- **The icon shows nothing but the word "sesscue":** the display only comes once the device is connected to your Mac and the Connector is running. Also check
  that the device trusts your Mac and that Web Inspector is turned on. Right after installing the icon it can take a minute or two: some devices
  (here the iPhone 8) drop off the cable for a moment and come back on their own.
- **It still just says "sesscue":** if you typed the address, compare it character by character: `data:,sesscue`. Then look at what the Connector's menu
  on your Mac says.

## Remove

1. On the device, turn Web Inspector off again: **Settings** → **Safari** → **Advanced** (iOS 18 or later: **Settings** → **Apps** → **Safari** →
   **Advanced**). Under **Display & Brightness** (in iOS 9 under **General**), set Auto-Lock again, too, for example to two minutes. Close the tab. In
   iOS 10 and earlier, hold the icon until it wiggles, then tap the ×.
2. If you installed the start icon (iOS 11 or later), remove it on the device through its profile: **Settings** → **General** →
   **VPN & Device Management** → **SessCue** → **Remove Profile**.
3. On your Mac, click the small iPad at the top. If there is a check mark next to *Open at Login*, click it. Open the menu again and click **Quit**.
4. Drag SessCue Connector from the "Applications" folder to the Trash.

The small folder `~/Library/Application Support/SessCue Connector` stays behind. It does no harm.

## Build something of your own

An old iPad on the charging cable can do more than show sessions: buttons for your Mac, readings, a clock, whatever you need. You don't have to write
the program yourself. Tell Claude Code or Codex:

```
Get github.com/minimaltools4mac/sesscue, read AGENTS.md there first, and build something for my old iPad with it.
Ask me which device I have, what it should show and what a touch should do.
```

[AGENTS.md](../AGENTS.md) is written for them. It explains how to bring a page to the device, how to check it and what to watch out for. Your device
runs a system it doesn't work with? They can adapt the Connector to it, too.

<p align="center"><img src="../bilder/beispiel-touchfeld.png" width="435" alt="Eight colored keys that open apps and mute the Mac, with time, processor and battery above"> <img src="../bilder/beispiel-mac.png" width="435" alt="Processor, cores, network, memory and battery of the Mac"></p>

Two tries with nothing but this repository and one request, on a third-generation iPad: the keys on the left were built by Claude Code in six minutes, the readings on the
right by Codex in under nine (shown here with sample values). They are examples, not part of the download. Yours will look the way you ask for it.

## For developers

Any program on the Mac can put a page on the device and is told when someone taps it.

**Try it in the terminal.** Save this page as `page.html`:

```html
<h1 id="t">–</h1><button id="k">OK</button>
<script>
window.show = function (s) { document.getElementById('t').textContent = s.text; };
document.getElementById('k').addEventListener('click', function () {
  window.webkit.messageHandlers.connector.postMessage({clicked: true}); });
</script>
```

The Connector must be running. Then:

```
"/Applications/SessCue Connector.app/Contents/MacOS/SessCueConnector" show page.html
```

After that, enter `{"text":"Hello"}`: every line of JSON goes to the page's `window.show(…)`, anything else is ignored. What the page reports comes out line
by line. Press Ctrl-C to end it.

**From a program:** connect to the Unix socket `~/Library/Application Support/SessCue Connector/socket`. Each message is a 4-byte length (big endian, not
counting the 4 bytes themselves) followed by JSON in UTF-8, at most 1,048,576 bytes. If a message is larger or unreadable, the Connector closes the
connection. It ignores an unknown `type`.

| Direction | Message | Meaning |
|---|---|---|
| Connector → program | `{"type":"hello","app":"sesscue-connector","format":1}` | sent right after you connect, even without a device |
| program → Connector | `{"type":"page","html":"…"}` | the whole page, one file that loads nothing else; send a new one at any time |
| program → Connector | `{"type":"state","state":…}` | any JSON, passed to `window.show(…)`; always complete, not just the change |
| Connector → program | what the page reports | any JSON object, unchanged |

Keep the connection open even if no device is connected: the Connector remembers the page and the latest state. A device shows the
page that was added last. Once someone has swiped on a device, it stays with that choice until the program quits. Only the program visible on a device gets what
is reported there. If the connection drops, reconnect and send the page again.

**The page**

- provides `window.show = function (state) {…}` and reports with `window.webkit.messageHandlers.connector.postMessage({…})`.
- For iOS 9: only ES5.
- Scripts go into `<script>` without `src`. Each one runs in a function of its own once the page is in place. Attach anything that must be reachable from
  outside to `window` explicitly. Use `addEventListener` for buttons instead of `onclick="…"`; there is no `load` event anymore.
- No anchor links (`href="#…"`): they change the address by which the Connector recognizes its page, and the display stops. Use `scrollTop`.
- Swiping sideways switches to the next program. If a part of the page needs it for itself, such as a slider, call `stopPropagation()` on `touchstart` there.
  With `postMessage({connector:'next'})` or `'previous'` the page can switch by itself, too; the program doesn't get this message.

**How it works:** the Connector talks through `usbmuxd` to the service `com.apple.webinspector`, the path that Apple's own Safari uses for its Web Inspector.
Apple does not document it officially and can change it. The Connector only writes to the page `data:,sesscue`, and in iOS 10 and earlier only to an icon
page whose address starts with `data:text/html`, plus the four steps once into a blank Safari page. A `data:` page always has an origin of its own (opaque origin), while a blank page inherits the one of the website that opened its tab. The start icon for iOS 11 or later comes through Apple's profile service over the cable: an unsigned profile that contains nothing but a web clip, which is an icon that opens an address. It opens it in full screen, in the program `com.apple.SafariViewService`; there, too, the Connector only writes to the page `data:,sesscue`, and if that one and one in Safari are open, the program in front gets the display. Any program under your user account may use the socket, other users may not. There is no network code.

**Build from source:** `swift test --package-path connector` and `bash connector/bauen.sh`, result in `connector/build/`.

## License

[MIT](../LICENSE), like SessCue. iPad, iPhone, Safari and iOS belong to their respective owners; the Connector is not affiliated with Apple.
