<p align="center">
  <img src="docs/images/icon.png" width="128" alt="SnapBar icon">
</p>

<h1 align="center">SnapBar</h1>

<p align="center"><strong>English</strong> · <a href="#-version-française">Français</a></p>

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
  <a href="LICENSE"><img alt="MIT License" src="https://img.shields.io/badge/License-MIT-22C55E"></a>
  <a href="../../releases/latest"><img alt="Download" src="https://img.shields.io/badge/Download-DMG-8A5CF6"></a>
</p>

<p align="center">
  <img src="docs/images/en/hero.png" alt="The SnapBar bar above some selected text">
</p>

> [!NOTE]
> SnapBar follows your Mac's language: it runs in **English** or **French**.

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
- [License](#-license)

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
    <td width="50%"><img src="docs/images/en/scene-ai.png" alt="AI assistant panel"></td>
    <td width="50%"><img src="docs/images/en/scene-correct.png" alt="Result card after a correction"></td>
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
  <img src="docs/images/en/scene-translate.png" alt="Translation shown in the bar" width="80%">
</p>

---

## ✍️ “Write” window

Press **⌃⌘E** (or the **Write** button in the bar, with text selected): a Spotlight-style window opens at the top of the screen. The app you were in keeps focus: **“Insert”** pastes the result into it.

<p align="center">
  <img src="docs/images/en/scene-compose.png" alt="Write window with the grid of AI actions" width="80%">
</p>

Three modes, chosen at the top (or with ⇥):

| Mode | What it does |
|---|---|
| **Write** | Type or paste some text, then apply an AI action: Fix (⌘↩), Rephrase, Pro tone, Shorten, translate… (⌘1–9). The final text is shown, with word-by-word **differences** one click away. |
| **Ask** | Ask the AI to draft something (“Write an email to move the meeting to Thursday”), then refine it: warmer, more formal, shorter, in English. |
| **Reply** | Paste a message you received: SnapBar suggests **3 replies** (accept, decline, ask for details). Write in a few words what you want to say (“yes but Monday”) to get 3 variants: short, complete, warm. |

<p align="center">
  <img src="docs/images/en/scene-reply.png" alt="Three suggested replies to a message" width="80%">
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
  <img src="docs/images/en/scene-extract.png" alt="Information spotted in a capture: table, appointment, address, phone" width="80%">
</p>

---

## 🕘 History

Everything the AI produced (corrections, translations, suggested replies…), from the bar as well as from the “Write” window, ends up in the **history**: **⌘Y**, the clock button in the window, or **History…** in the menu.

<p align="center">
  <img src="docs/images/en/scene-history.png" alt="History of results with search" width="80%">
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
  <img src="docs/images/en/scene-keyboard.png" alt="Bar driven from the keyboard, first button highlighted" width="80%">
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
  <img src="docs/images/en/scene-light.png" alt="The bar in light theme" width="80%">
</p>

<p align="center">
  <img src="docs/images/menubar-icons.png" alt="The 7 possible menu bar icons" width="70%">
</p>

---

## ⚙️ Settings

Click the SnapBar icon in the menu bar, then **Settings…**

<p align="center">
  <img src="docs/images/en/settings.png" alt="General, Actions and AI settings tabs">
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

## 📄 License

SnapBar is open source, under the [MIT License](LICENSE): you can use, modify and share it freely, as long as you keep the license notice.

---

<p align="center">
  <sub>Made with ❤️ on a Mac, in SwiftUI.</sub><br>
  <sub><a href="#-version-française">Version française ↓</a></sub>
</p>

<br>

---
---

## 🇫🇷 Version française

<details>
<summary><strong>Cliquer ici pour afficher la version française</strong></summary>

<br>


<p align="center">
  <img src="docs/images/icon.png" width="128" alt="Icône de SnapBar">
</p>

<p align="center"><a href="#contents">English</a> · <strong>Français</strong></p>

<p align="center">
  <strong>Sélectionne du texte n'importe où sur ton Mac. Les bonnes actions apparaissent.</strong><br>
  Copier, chercher, traduire, corriger… et une IA (locale ou Claude) à portée de clic.<br>
  Une fenêtre pour rédiger et répondre, et la lecture du texte de l'écran quand on ne peut pas le sélectionner.
</p>

<p align="center">
  <img alt="macOS 14+" src="https://img.shields.io/badge/macOS-14%2B-000000?logo=apple&logoColor=white">
  <img alt="Swift 6" src="https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white">
  <img alt="SwiftUI" src="https://img.shields.io/badge/SwiftUI-AppKit-0A84FF">
  <img alt="Apple Silicon et Intel" src="https://img.shields.io/badge/Mac-Apple%20Silicon%20%7C%20Intel-555555">
  <img alt="Français et anglais" src="https://img.shields.io/badge/Langues-Fran%C3%A7ais%20%7C%20English-2D9CDB">
  <a href="LICENSE"><img alt="Licence MIT" src="https://img.shields.io/badge/Licence-MIT-22C55E"></a>
  <a href="../../releases/latest"><img alt="Télécharger" src="https://img.shields.io/badge/T%C3%A9l%C3%A9charger-DMG-8A5CF6"></a>
</p>

<p align="center">
  <img src="docs/images/hero.png" alt="La barre SnapBar au-dessus d'un texte sélectionné">
</p>

> [!NOTE]
> SnapBar suit la langue de ton Mac : **français** ou **anglais**.

## Sommaire

- [Fonctionnalités](#-fonctionnalités)
- [Assistant IA](#-assistant-ia)
- [Fenêtre « Écrire »](#️-fenêtre--écrire-)
- [Capturer le texte de l'écran](#-capturer-le-texte-de-lécran)
- [Historique](#-historique)
- [Au clavier](#️-au-clavier)
- [Apparence](#-apparence)
- [Réglages](#️-réglages)
- [Installation](#-installation-1)
- [Configurer l'IA](#-configurer-lia)
- [Confidentialité](#-confidentialité)
- [Compiler depuis les sources](#️-compiler-depuis-les-sources)
- [Architecture](#-architecture-1)
- [Licence](#-licence)

---

## ✨ Fonctionnalités

SnapBar vit dans la barre des menus. Dès que tu sélectionnes du texte, dans n'importe quelle app, une petite barre flottante apparaît juste au-dessus, sans voler le focus à ton app.

| Action | Ce qu'elle fait |
|---|---|
| **Copier · Couper · Coller** | Les classiques, avec ⇧ pour travailler en texte brut. « Coller » apparaît dès que le presse-papiers contient du texte. |
| **Rechercher** | Cherche la sélection avec ton moteur préféré : Google, DuckDuckGo, Bing, Brave, Ecosia, Startpage, Kagi ou une adresse perso. |
| **Traduire** | Traduit directement dans la barre avec ton modèle IA (⇧ : ouvre Google Traduction). |
| **Orthographe** | Corrige les fautes avec le correcteur de macOS, hors ligne. |
| **Ouvrir · E-mail · Définition · Finder** | Apparaissent seulement quand ça a du sens : un lien, une adresse e-mail, un mot du dictionnaire, un chemin de fichier. |
| **Actions IA** | Corriger, reformuler, ton pro, raccourcir, traduire, résumer, expliquer, répondre… plus tes propres actions. |
| **Écrire** | Ouvre la sélection dans la [fenêtre « Écrire »](#️-fenêtre--écrire-) pour la retravailler. |

Chaque action n'apparaît que lorsqu'elle est utile : « Couper », par exemple, seulement dans un champ modifiable. Tu choisis lesquelles afficher, et dans quel ordre.

**Autres détails pratiques :**
- **Appui long** (½ seconde) dans un champ de texte : la barre propose « Coller ».
- **⌘ maintenu** pendant la sélection : pas de barre cette fois.
- **Maj-clic** pour étendre une sélection : la barre apparaît aussi.
- **Apps exclues** : la barre ne s'affiche pas automatiquement dans les apps de ton choix.
- **Mode compatibilité** : lit la sélection avec ⌘C dans les apps qui ne la partagent pas (certains navigateurs). Ton presse-papiers est restauré juste après.

---

## 🤖 Assistant IA

Le bouton **IA** ouvre le panneau des actions IA. Le résultat **remplace** directement le texte sélectionné, ou s'affiche dans une **carte** avec « Copier » et « Remplacer ».

<table>
  <tr>
    <td width="50%"><img src="docs/images/scene-ai.png" alt="Panneau Assistant IA"></td>
    <td width="50%"><img src="docs/images/scene-correct.png" alt="Carte de résultat après correction"></td>
  </tr>
  <tr>
    <td align="center"><sub>Le panneau IA et ses actions</sub></td>
    <td align="center"><sub>Résultat de « Corriger », prêt à remplacer</sub></td>
  </tr>
</table>

- **📌 Épingle** tes actions préférées pour les avoir directement dans la barre principale. « Corriger » est épinglée par défaut.
- **Crée tes propres actions** : un nom, une instruction (« Rédige une réponse polie à ce message »), une icône et une couleur. Tu choisis aussi si le résultat remplace le texte ou s'affiche dans une carte.
- **Traduction intégrée** : traduit vers la langue de ton choix, sans ouvrir le navigateur.
- **Répondre** : sur un message sélectionné, ouvre la fenêtre « Écrire » avec 3 réponses prêtes.

<p align="center">
  <img src="docs/images/scene-translate.png" alt="Traduction affichée dans la barre" width="80%">
</p>

---

## ✍️ Fenêtre « Écrire »

Appuie sur **⌃⌘E** (ou sur le bouton **Écrire** de la barre, avec du texte sélectionné) : une fenêtre façon Spotlight s'ouvre en haut de l'écran. L'app où tu étais garde la main : **« Insérer »** y colle le résultat.

<p align="center">
  <img src="docs/images/scene-compose.png" alt="Fenêtre Écrire avec la grille d'actions IA" width="80%">
</p>

Trois modes, à choisir en haut (ou avec ⇥) :

| Mode | Ce qu'il fait |
|---|---|
| **Écrire** | Tape ou colle un texte, puis applique une action IA : Corriger (⌘↩), Reformuler, Ton pro, Raccourcir, traduire… (⌘1–9). Le texte final s'affiche, avec les **différences** mot à mot à un clic. |
| **Demander** | Demande à l'IA de rédiger (« Rédige un mail pour décaler la réunion à jeudi »), puis retouche : plus chaleureux, plus formel, plus court, en anglais. |
| **Répondre** | Colle un message reçu : SnapBar propose **3 réponses** (accepter, décliner, demander une précision). Écris en deux mots ce que tu veux répondre (« oui mais lundi ») pour obtenir 3 variantes : courte, complète, chaleureuse. |

<p align="center">
  <img src="docs/images/scene-reply.png" alt="Trois réponses proposées à un message" width="80%">
</p>

- Le texte arrive **au fil de l'eau** pendant que l'IA écrit.
- **⌥↩** insère ton texte tel quel, **⇧↩** le copie, **↑** rappelle tes derniers textes.
- Dans un bureau à distance (Windows App, Parallels…), l'insertion colle avec ⌃V, ou tape le texte touche par touche si tu le choisis dans les réglages.

---

## 📸 Capturer le texte de l'écran

Quand le texte ne peut pas être sélectionné (bureau à distance comme **Windows App**, image, PDF protégé, vidéo…), appuie sur **⌃⌘T** et entoure la zone à lire. Le texte est reconnu **sur ton Mac, hors ligne**, puis s'ouvre dans la fenêtre « Écrire » pour être corrigé, reformulé ou traduit.

SnapBar repère aussi ce que contient la capture et le propose en un clic :

| Repéré | Un clic… |
|---|---|
| **Tableau** | le copie pour **Excel** (les cellules arrivent en cellules), ou l'ouvre en fichier CSV |
| **Rendez-vous** | crée l'événement dans **Calendrier** |
| **Téléphone · e-mail · adresse** | le copie |
| **N° de dossier, facture, commande · IBAN** | le copie |
| **Lien** | l'ouvre |

<p align="center">
  <img src="docs/images/scene-extract.png" alt="Informations repérées dans une capture : tableau, rendez-vous, adresse, téléphone" width="80%">
</p>

---

## 🕘 Historique

Tout ce que l'IA a produit (corrections, traductions, réponses proposées…), depuis la barre comme depuis la fenêtre « Écrire », se retrouve dans l'**historique** : **⌘Y**, le bouton horloge de la fenêtre, ou **Historique…** dans le menu.

<p align="center">
  <img src="docs/images/scene-history.png" alt="Historique des résultats avec recherche" width="80%">
</p>

- **Recherche** dans le texte, l'action ou l'app.
- Un clic (ou ⌘1–9) rouvre un résultat pour l'insérer, le copier ou le retravailler.
- Gardé **uniquement sur ton Mac** (200 derniers résultats), désactivable et effaçable dans les réglages.

---

## ⌨️ Au clavier

Trois raccourcis globaux, modifiables dans les réglages :

| Raccourci | Ouvre |
|---|---|
| **⌃⌘P** | La barre, pour ta sélection, pilotée au clavier |
| **⌃⌘E** | La fenêtre « Écrire » |
| **⌃⌘T** | La capture du texte de l'écran |

> [!TIP]
> Une souris avec des boutons programmables (Logitech Options+, par exemple) peut envoyer l'un de ces raccourcis : un clic pour ouvrir « Écrire » ou lancer une capture.

### Dans la barre

<p align="center">
  <img src="docs/images/scene-keyboard.png" alt="Barre pilotée au clavier, premier bouton surligné" width="80%">
</p>

| Touche | Dans la barre | Dans le panneau IA | Sur un résultat |
|---|---|---|---|
| ← → / Tab | Choisir une action | Choisir une action | — |
| ↑ ↓ | — | Changer de ligne (↑ en haut : retour) | — |
| ↩ ou Espace | Lancer l'action | Lancer l'action | ↩ : remplacer (ou copier) |
| ⌘C | — | — | Copier le résultat |
| esc | Fermer | Retour à la barre | Fermer |

Toute autre touche ferme la barre et est renvoyée à ton app, comme si de rien n'était.

### Touches modificatrices

Maintiens une touche en cliquant sur un bouton :

| Action | ⇧ Maj | ⌥ Option |
|---|---|---|
| Copier | Copie en texte brut | — |
| Couper | Coupe en texte brut | — |
| Coller | Colle sans mise en forme | — |
| Rechercher | Ouvre en arrière-plan | Recherche l'expression exacte (« entre guillemets ») |
| Ouvrir (liens) | Ouvre en arrière-plan | Copie les liens |
| Définition | Copie la définition | — |
| Traduire | Ouvre Google Traduction | — |
| Orthographe | Copie la correction | — |

---

## 🎨 Apparence

- **Thème** sombre, clair ou automatique. La barre reste lisible sur une page blanche comme sur une page noire.
- **Taille** petite, normale ou grande.
- **Position** au-dessus ou en dessous du texte.
- **Icône de la barre des menus** au choix parmi 7 dessins.

<p align="center">
  <img src="docs/images/scene-light.png" alt="La barre en thème clair" width="80%">
</p>

<p align="center">
  <img src="docs/images/menubar-icons.png" alt="Les 7 icônes possibles pour la barre des menus" width="70%">
</p>

---

## ⚙️ Réglages

Clique sur l'icône SnapBar dans la barre des menus, puis **Réglages…**

<p align="center">
  <img src="docs/images/settings.png" alt="Onglets Général, Actions et IA des réglages">
</p>

- **Général** : activation, lancement au démarrage, raccourcis clavier, fenêtre « Écrire » (mode par défaut, historique), capture du texte (insertion dans Windows App), apparence, moteur de recherche, langue de traduction, apps exclues.
- **Actions** : actions à afficher, leur ordre (glisser-déposer), épinglage des actions IA, création d'actions IA perso.
- **IA** : choix du moteur (modèle local ou Claude), adresse, modèle, clé API, test de connexion, réveil du modèle à l'avance.

---

## 📦 Installation

1. Télécharge **`SnapBar-x.y.z.dmg`** depuis la page [Releases](../../releases/latest).
2. Ouvre le DMG et glisse **SnapBar** dans **Applications**.
3. Lance SnapBar : son icône apparaît dans la barre des menus.
4. Autorise SnapBar dans **Réglages Système → Confidentialité et sécurité → Accessibilité**. C'est nécessaire pour lire la sélection et coller le texte.
5. Pour **Capturer le texte** (⌃⌘T), autorise aussi SnapBar dans **Confidentialité et sécurité → Enregistrement de l'écran et de l'audio**, puis relance SnapBar.
6. *(Facultatif)* Active **« Lancer SnapBar au démarrage du Mac »** dans Réglages → Général.

> [!NOTE]
> SnapBar n'est pas encore notarisée par Apple. À la première ouverture, macOS peut dire que l'app « ne peut pas être vérifiée ». Fais alors **clic droit → Ouvrir**, ou va dans **Réglages Système → Confidentialité et sécurité → Ouvrir quand même**.

> [!TIP]
> Après une mise à jour, si la barre n'apparaît plus ou si la capture ne lit plus rien, retire SnapBar des listes **Accessibilité** et **Enregistrement de l'écran** (bouton −), rajoute-la (bouton +), puis relance SnapBar.

**Configuration requise :** macOS 14 Sonoma ou plus récent, Mac Apple Silicon ou Intel.

**Langues :** SnapBar suit la langue de ton Mac : français ou anglais.

---

## 🔌 Configurer l'IA

Dans **Réglages → IA**, choisis ton moteur :

### Modèle local (par défaut)

N'importe quel serveur **compatible OpenAI** (`/v1/chat/completions`) tournant sur ton Mac. Gratuit et privé : rien ne sort de ta machine.

| Serveur | Adresse à saisir |
|---|---|
| Par défaut | `http://127.0.0.1:8080/v1` |
| Ollama | `http://localhost:11434/v1` |
| LM Studio | `http://localhost:1234/v1` |
| llama.cpp (`llama-server`) | `http://localhost:8080/v1` |

Renseigne le **nom du modèle** et, si ton serveur en demande une, la **clé API**. Clique ensuite sur **Tester la connexion**.

Les réponses s'affichent au fil de l'eau. Si ton serveur décharge le modèle quand il ne sert pas, SnapBar le **réveille à l'avance** dès que tu sélectionnes du texte ou ouvres « Écrire », pour gagner les secondes de rechargement (désactivable dans Réglages → IA).

### Claude (Anthropic)

1. Crée une clé API sur [console.anthropic.com](https://console.anthropic.com/settings/keys).
2. Choisis **Claude** dans Réglages → IA, colle la clé et clique sur **Enregistrer**.
3. Clique sur **Tester la connexion**.

Le texte est alors envoyé à l'API Claude, payante à l'usage.

---

## 🔒 Confidentialité

- **Aucune télémétrie**, aucun compte, aucun serveur SnapBar.
- Le texte sélectionné n'est envoyé à l'IA **que lorsque tu cliques sur une action IA** (ou sur Traduire), et uniquement au moteur que tu as choisi. Par défaut, c'est ton modèle local.
- La **capture d'écran** est lue sur ton Mac (Vision, hors ligne). Seule la zone que tu entoures est capturée, et SnapBar n'envoie l'image nulle part.
- L'**historique** des résultats reste dans un fichier local (`~/Library/Application Support/SnapBar/`), désactivable et effaçable.
- Le texte est transmis comme une **donnée à traiter**, jamais comme une instruction, pour limiter les injections de consignes.
- Les **clés API** sont rangées dans le **trousseau macOS**, jamais dans un fichier.
- Quand SnapBar doit passer par le presse-papiers, il **restaure** son contenu juste après.

---

## 🛠️ Compiler depuis les sources

**Prérequis :** Xcode 26 ou plus récent (Swift 6.2), [XcodeGen](https://github.com/yonaskolb/XcodeGen), [xcbeautify](https://github.com/cpisciotta/xcbeautify).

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

Le projet Xcode est généré à partir de `project.yml` : ne modifie pas le `.xcodeproj` à la main, relance `xcodegen generate`.

| Commande | Rôle |
|---|---|
| `./scripts/make-dmg.sh` | Compile en Release (universel) et crée `dist/SnapBar-<version>.dmg` |
| `open build/Build/Products/Debug/SnapBar.app --args -SnapBarSnapshots <dossier>` | Exporte une capture de chaque écran de la barre (vérification du design) |
| `open build/Build/Products/Debug/SnapBar.app --args -SnapBarDemo ai` | Affiche un écran de démo (`actions`, `ai`, `result`, `translate`…) |
| `open build/Build/Products/Debug/SnapBar.app --args -SnapBarOCR image.png` | Lit le texte d'une image et écrit `image.png.txt` (texte, tableau, informations repérées) |
| `swiftformat .` · `swiftlint lint` | Mise en forme et vérification du code |

---

## 🧭 Architecture

Application **SwiftUI + AppKit** en Swift 6, sans dépendance externe. Textes de l'interface en français, traduits en anglais dans `SnapBar/Localizable.xcstrings`.

```
SnapBar/
├── SnapBarApp.swift        Point d'entrée, menu de la barre des menus, mode démo
├── Selection/              Détection de la sélection (souris, raccourci) et lecture du texte
├── Bar/                    Fenêtre flottante, état et actions, vues, icônes
├── Actions/                Catalogue des actions (ordre, activation, actions IA, épinglage)
├── AI/                     Clients IA : serveur local compatible OpenAI (en continu) et API Claude
├── Compose/                Fenêtre « Écrire » : modes Écrire / Demander / Répondre, historique
├── Capture/                Sélection de zone, lecture du texte (Vision), repérage (tableau, rendez-vous…)
├── Settings/               Onglets Général, Actions, IA, À propos
└── System/                 Réglages, raccourci global, trousseau, simulation clavier
```

- La barre est un `NSPanel` **non activant** : l'app où tu as sélectionné le texte garde le focus, ce qui permet de coller ou de remplacer directement dedans.
- La sélection est lue avec l'**API d'accessibilité** de macOS, puis avec ⌘C en secours.
- La capture passe par **ScreenCaptureKit** et la reconnaissance de texte par **Vision**, sans réseau.
- Le design utilise le flou natif (`NSVisualEffectView`), les SF Symbols et des animations courtes.

---

## 📄 Licence

SnapBar est open source, sous [licence MIT](LICENSE) : tu peux l'utiliser, le modifier et le partager librement, en gardant la mention de licence.

---

<p align="center">
  <sub>Fait avec ❤️ sur Mac, en SwiftUI.</sub><br>
  <sub><a href="#contents">↑ Back to English</a></sub>
</p>

</details>
