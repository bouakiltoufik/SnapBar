<p align="center">
  <img src="docs/images/icon.png" width="128" alt="SnapBar icon">
</p>

<h1 align="center">SnapBar</h1>

<p align="center"><strong>English</strong> · <a href="README.fr.md">Français</a></p>

<p align="center">
  <strong>Select text anywhere on your Mac. The right actions appear.</strong><br>
  Copy, search, translate, fix… and an AI (local or Claude) one click away.<br>
  A window to write and reply, and on-screen text recognition when the text can't be selected.
</p>

<p align="center">
  <img alt="macOS 14+" src="https://img.shields.io/badge/macOS-14%2B-000000?logo=apple&logoColor=white">
  <img alt="Swift 6" src="https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white">
  <img alt="SwiftUI" src="https://img.shields.io/badge/SwiftUI-AppKit-0A84FF">
  <img alt="Apple Silicon and Intel" src="https://img.shields.io/badge/Mac-Apple%20Silicon%20%7C%20Intel-555555">
  <img alt="English and French" src="https://img.shields.io/badge/Languages-English%20%7C%20Fran%C3%A7ais-2D9CDB">
  <a href="../../releases/latest"><img alt="Download" src="https://img.shields.io/badge/Download-DMG-8A5CF6"></a>
</p>

<p align="center">
  <img src="docs/images/hero.png" alt="The SnapBar bar above some selected text">
</p>

> [!NOTE]
> SnapBar follows your Mac's language: it runs in **English** or **French**. The screenshots below show the French interface.

---

## Contents

- [Features](#-features)
- [AI assistant](#-ai-assistant)
- [“Write” window](#️-write-window)
- [Capture text from the screen](#-capture-text-from-the-screen)
- [History](#-history)
- [Keyboard](#️-keyboard)
- [Appearance](#-appearance)
- [Settings](#️-settings)
- [Installation](#-installation)
- [Setting up the AI](#-setting-up-the-ai)
- [Privacy](#-privacy)
- [Building from source](#️-building-from-source)
- [Architecture](#-architecture)

---

## ✨ Features

SnapBar lives in the menu bar. As soon as you select text, in any app, a small floating bar appears right above it, without stealing focus from your app.

| Action | What it does |
|---|---|
| **Copy · Cut · Paste** | The classics, with ⇧ to work in plain text. “Paste” appears as soon as the clipboard contains text. |
| **Search** | Searches the selection with your favorite engine: Google, DuckDuckGo, Bing, Brave, Ecosia, Startpage, Kagi or a custom address. |
| **Translate** | Translates right in the bar with your AI model (⇧: opens Google Translate). |
| **Spelling** | Fixes mistakes with the macOS spell checker, offline. |
| **Open · Email · Define · Finder** | Only appear when they make sense: a link, an email address, a dictionary word, a file path. |
| **AI actions** | Fix, rephrase, professional tone, shorten, translate, summarize, explain, reply… plus your own actions. |
| **Write** | Opens the selection in the [“Write” window](#️-write-window) to rework it. |

Each action only appears when it's useful: “Cut”, for example, only in an editable field. You choose which ones to show, and in what order.

**Other handy details:**
- **Long press** (½ second) in a text field: the bar offers “Paste”.
- **Hold ⌘** while selecting: no bar this time.
- **Shift-click** to extend a selection: the bar appears too.
- **Excluded apps**: the bar doesn't show up automatically in the apps you choose.
- **Compatibility mode**: reads the selection with ⌘C in apps that don't share it (some browsers). Your clipboard is restored right after.

---

## 🤖 AI assistant

The **AI** button opens the AI actions panel. The result **replaces** the selected text directly, or appears in a **card** with “Copy” and “Replace”.

<table>
  <tr>
    <td width="50%"><img src="docs/images/scene-ai.png" alt="AI assistant panel"></td>
    <td width="50%"><img src="docs/images/scene-correct.png" alt="Result card after a correction"></td>
  </tr>
  <tr>
    <td align="center"><sub>The AI panel and its actions</sub></td>
    <td align="center"><sub>Result of “Fix”, ready to replace</sub></td>
  </tr>
</table>

- **📌 Pin** your favorite actions to have them right in the main bar. “Fix” is pinned by default.
- **Create your own actions**: a name, an instruction (“Write a polite reply to this message”), an icon and a color. You also choose whether the result replaces the text or appears in a card.
- **Built-in translation**: translates into the language of your choice, without opening the browser.
- **Reply**: on a selected message, opens the “Write” window with 3 ready-made replies.

<p align="center">
  <img src="docs/images/scene-translate.png" alt="Translation shown in the bar" width="80%">
</p>

---

## ✍️ “Write” window

Press **⌃⌘E** (or the **Write** button in the bar, with text selected): a Spotlight-style window opens at the top of the screen. The app you were in keeps focus: **“Insert”** pastes the result into it.

<p align="center">
  <img src="docs/images/scene-compose.png" alt="Write window with the grid of AI actions" width="80%">
</p>

Three modes, chosen at the top (or with ⇥):

| Mode | What it does |
|---|---|
| **Write** | Type or paste some text, then apply an AI action: Fix (⌘↩), Rephrase, Pro tone, Shorten, translate… (⌘1–9). The final text is shown, with word-by-word **differences** one click away. |
| **Ask** | Ask the AI to draft something (“Write an email to move the meeting to Thursday”), then refine it: warmer, more formal, shorter, in English. |
| **Reply** | Paste a message you received: SnapBar suggests **3 replies** (accept, decline, ask for details). Write in a few words what you want to say (“yes but Monday”) to get 3 variants: short, complete, warm. |

<p align="center">
  <img src="docs/images/scene-reply.png" alt="Three suggested replies to a message" width="80%">
</p>

- The text **streams in** while the AI writes.
- **⌥↩** inserts your text as is, **⇧↩** copies it, **↑** brings back your recent texts.
- In a remote desktop (Windows App, Parallels…), inserting pastes with ⌃V, or types the text key by key if you choose so in the settings.

---

## 📸 Capture text from the screen

When the text can't be selected (a remote desktop like **Windows App**, an image, a protected PDF, a video…), press **⌃⌘T** and draw around the area to read. The text is recognized **on your Mac, offline**, then opens in the “Write” window to be fixed, rephrased or translated.

SnapBar also spots what the capture contains and offers it in one click:

| Spotted | One click… |
|---|---|
| **Table** | copies it for **Excel** (cells land in cells), or opens it as a CSV file |
| **Appointment** | creates the event in **Calendar** |
| **Phone · email · address** | copies it |
| **Case, invoice, order number · IBAN** | copies it |
| **Link** | opens it |

<p align="center">
  <img src="docs/images/scene-extract.png" alt="Information spotted in a capture: table, appointment, address, phone" width="80%">
</p>

---

## 🕘 History

Everything the AI produced (corrections, translations, suggested replies…), from the bar as well as from the “Write” window, ends up in the **history**: **⌘Y**, the clock button in the window, or **History…** in the menu.

<p align="center">
  <img src="docs/images/scene-history.png" alt="History of results with search" width="80%">
</p>

- **Search** the text, the action or the app.
- A click (or ⌘1–9) reopens a result to insert, copy or rework it.
- Kept **only on your Mac** (last 200 results), can be turned off and cleared in the settings.

---

## ⌨️ Keyboard

Three global shortcuts, editable in the settings:

| Shortcut | Opens |
|---|---|
| **⌃⌘P** | The bar, for your selection, driven from the keyboard |
| **⌃⌘E** | The “Write” window |
| **⌃⌘T** | Text capture from the screen |

> [!TIP]
> A mouse with programmable buttons (Logitech Options+, for example) can send one of these shortcuts: one click to open “Write” or start a capture.

### In the bar

<p align="center">
  <img src="docs/images/scene-keyboard.png" alt="Bar driven from the keyboard, first button highlighted" width="80%">
</p>

| Key | In the bar | In the AI panel | On a result |
|---|---|---|---|
| ← → / Tab | Choose an action | Choose an action | — |
| ↑ ↓ | — | Change row (↑ at the top: back) | — |
| ↩ or Space | Run the action | Run the action | ↩: replace (or copy) |
| ⌘C | — | — | Copy the result |
| esc | Close | Back to the bar | Close |

Any other key closes the bar and is sent on to your app, as if nothing happened.

### Modifier keys

Hold a key while clicking a button:

| Action | ⇧ Shift | ⌥ Option |
|---|---|---|
| Copy | Copies as plain text | — |
| Cut | Cuts as plain text | — |
| Paste | Pastes without formatting | — |
| Search | Opens in the background | Searches the exact phrase (“in quotes”) |
| Open (links) | Opens in the background | Copies the links |
| Define | Copies the definition | — |
| Translate | Opens Google Translate | — |
| Spelling | Copies the correction | — |

---

## 🎨 Appearance

- **Theme**: dark, light or automatic. The bar stays readable on a white page as well as on a black one.
- **Size**: small, medium or large.
- **Position**: above or below the text.
- **Menu bar icon**: pick one of 7 designs.

<p align="center">
  <img src="docs/images/scene-light.png" alt="The bar in light theme" width="80%">
</p>

<p align="center">
  <img src="docs/images/menubar-icons.png" alt="The 7 possible menu bar icons" width="70%">
</p>

---

## ⚙️ Settings

Click the SnapBar icon in the menu bar, then **Settings…**

<p align="center">
  <img src="docs/images/settings.png" alt="General, Actions and AI settings tabs">
</p>

- **General**: on/off, launch at login, keyboard shortcuts, “Write” window (default mode, history), text capture (inserting into Windows App), appearance, search engine, translation language, excluded apps.
- **Actions**: which actions to show, their order (drag and drop), pinning AI actions, creating custom AI actions.
- **AI**: choice of engine (local model or Claude), address, model, API key, connection test, waking the model up in advance.

---

## 📦 Installation

1. Download **`SnapBar-x.y.z.dmg`** from the [Releases](../../releases/latest) page.
2. Open the DMG and drag **SnapBar** into **Applications**.
3. Launch SnapBar: its icon appears in the menu bar.
4. Allow SnapBar in **System Settings → Privacy & Security → Accessibility**. This is required to read the selection and paste text.
5. For **Capture text** (⌃⌘T), also allow SnapBar in **Privacy & Security → Screen & System Audio Recording**, then relaunch SnapBar.
6. *(Optional)* Turn on **“Launch SnapBar at login”** in Settings → General.

> [!NOTE]
> SnapBar isn't notarized by Apple yet. The first time you open it, macOS may say the app “can't be verified”. Then **right-click → Open**, or go to **System Settings → Privacy & Security → Open Anyway**.

> [!TIP]
> After an update, if the bar no longer appears or the capture reads nothing, remove SnapBar from the **Accessibility** and **Screen Recording** lists (− button), add it back (+ button), then relaunch SnapBar.

**Requirements:** macOS 14 Sonoma or later, Apple Silicon or Intel Mac.

**Languages:** SnapBar follows your Mac's language: English or French.

---

## 🔌 Setting up the AI

In **Settings → AI**, choose your engine:

### Local model (default)

Any **OpenAI-compatible** server (`/v1/chat/completions`) running on your Mac. Free and private: nothing leaves your machine.

| Server | Address to enter |
|---|---|
| Default | `http://127.0.0.1:8080/v1` |
| Ollama | `http://localhost:11434/v1` |
| LM Studio | `http://localhost:1234/v1` |
| llama.cpp (`llama-server`) | `http://localhost:8080/v1` |

Enter the **model name** and, if your server asks for one, the **API key**. Then click **Test connection**.

Answers stream in as they are written. If your server unloads the model when idle, SnapBar **wakes it up in advance** as soon as you select text or open “Write”, to save the reload time (can be turned off in Settings → AI).

### Claude (Anthropic)

1. Create an API key on [console.anthropic.com](https://console.anthropic.com/settings/keys).
2. Choose **Claude** in Settings → AI, paste the key and click **Save**.
3. Click **Test connection**.

The text is then sent to the Claude API, which is pay-as-you-go.

---

## 🔒 Privacy

- **No telemetry**, no account, no SnapBar server.
- The selected text is sent to the AI **only when you click an AI action** (or Translate), and only to the engine you chose. By default, that's your local model.
- The text is sent as **data to process**, never as an instruction, to limit prompt injection.
- A **screen capture** is read on your Mac (Vision, offline). Only the area you draw around is captured, and SnapBar sends the image nowhere.
- The **history** of results stays in a local file (`~/Library/Application Support/SnapBar/`), and can be turned off and cleared.
- **API keys** are stored in the **macOS keychain**, never in a file.
- When SnapBar has to go through the clipboard, it **restores** its contents right after.

---

## 🛠️ Building from source

**Requirements:** Xcode 26 or later (Swift 6.2), [XcodeGen](https://github.com/yonaskolb/XcodeGen), [xcbeautify](https://github.com/cpisciotta/xcbeautify).

```bash
brew install xcodegen xcbeautify
```

```bash
git clone https://github.com/bouakiltoufik/SnapBar.git
cd SnapBar
xcodegen generate
xcodebuild -scheme SnapBar -configuration Debug -derivedDataPath build build | xcbeautify
open build/Build/Products/Debug/SnapBar.app
```

The Xcode project is generated from `project.yml`: don't edit the `.xcodeproj` by hand, run `xcodegen generate` again.

| Command | Purpose |
|---|---|
| `./scripts/make-dmg.sh` | Builds in Release (universal) and creates `dist/SnapBar-<version>.dmg` |
| `open build/Build/Products/Debug/SnapBar.app --args -SnapBarSnapshots <folder>` | Exports a capture of every screen (design check) |
| `open build/Build/Products/Debug/SnapBar.app --args -AppleLanguages "(en)" -SnapBarSnapshots <folder>` | Same, with the English interface |
| `open build/Build/Products/Debug/SnapBar.app --args -SnapBarDemo ai` | Shows a demo screen (`actions`, `ai`, `result`, `translate`…) |
| `open build/Build/Products/Debug/SnapBar.app --args -SnapBarOCR image.png` | Reads the text of an image and writes `image.png.txt` (text, table, spotted information) |
| `swiftformat .` · `swiftlint lint` | Code formatting and checks |

---

## 🧭 Architecture

A **SwiftUI + AppKit** app in Swift 6, with no external dependencies. Interface strings are written in French and translated into English in `SnapBar/Localizable.xcstrings`.

```
SnapBar/
├── SnapBarApp.swift        Entry point, menu bar menu, demo mode
├── Selection/              Selection detection (mouse, shortcut) and text reading
├── Bar/                    Floating window, state and actions, views, icons
├── Actions/                Action catalog (order, on/off, AI actions, pinning)
├── AI/                     AI clients: OpenAI-compatible local server (streaming) and Claude API
├── Compose/                “Write” window: Write / Ask / Reply modes, history
├── Capture/                Area selection, text recognition (Vision), spotting (table, appointment…)
├── Settings/               General, Actions, AI, About tabs
└── System/                 Settings, global shortcut, keychain, keyboard simulation
```

- The bar is a **non-activating** `NSPanel`: the app where you selected the text keeps focus, which makes it possible to paste or replace right into it.
- The selection is read with the macOS **Accessibility API**, then with ⌘C as a fallback.
- Capture goes through **ScreenCaptureKit** and text recognition through **Vision**, with no network.
- The design uses the native blur (`NSVisualEffectView`), SF Symbols and short animations.

---

<p align="center">
  <sub>Made with ❤️ on a Mac, in SwiftUI.</sub>
</p>
