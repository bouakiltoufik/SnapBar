<p align="center">
  <img src="docs/images/icon.png" width="128" alt="Icône de SnapBar">
</p>

<h1 align="center">SnapBar</h1>

<p align="center">
  <strong>Sélectionne du texte n'importe où sur ton Mac. Les bonnes actions apparaissent.</strong><br>
  Copier, chercher, traduire, corriger… et une IA (locale ou Claude) à portée de clic.
</p>

<p align="center">
  <img alt="macOS 14+" src="https://img.shields.io/badge/macOS-14%2B-000000?logo=apple&logoColor=white">
  <img alt="Swift 6" src="https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white">
  <img alt="SwiftUI" src="https://img.shields.io/badge/SwiftUI-AppKit-0A84FF">
  <img alt="Apple Silicon et Intel" src="https://img.shields.io/badge/Mac-Apple%20Silicon%20%7C%20Intel-555555">
  <a href="../../releases/latest"><img alt="Télécharger" src="https://img.shields.io/badge/T%C3%A9l%C3%A9charger-DMG-8A5CF6"></a>
</p>

<p align="center">
  <img src="docs/images/hero.png" alt="La barre SnapBar au-dessus d'un texte sélectionné">
</p>

---

## Sommaire

- [Fonctionnalités](#-fonctionnalités)
- [Assistant IA](#-assistant-ia)
- [Au clavier](#️-au-clavier)
- [Apparence](#-apparence)
- [Réglages](#️-réglages)
- [Installation](#-installation)
- [Configurer l'IA](#-configurer-lia)
- [Confidentialité](#-confidentialité)
- [Compiler depuis les sources](#️-compiler-depuis-les-sources)
- [Architecture](#-architecture)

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
| **Actions IA** | Corriger, reformuler, ton pro, raccourcir, traduire, résumer, expliquer… plus tes propres actions. |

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

<p align="center">
  <img src="docs/images/scene-translate.png" alt="Traduction affichée dans la barre" width="80%">
</p>

---

## ⌨️ Au clavier

Appuie sur **⌃⌘P** (modifiable dans les réglages) : la barre s'ouvre pour ta sélection et se pilote entièrement au clavier.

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

- **Général** : activation, lancement au démarrage, raccourci clavier, apparence, moteur de recherche, langue de traduction, apps exclues.
- **Actions** : actions à afficher, leur ordre (glisser-déposer), épinglage des actions IA, création d'actions IA perso.
- **IA** : choix du moteur (modèle local ou Claude), adresse, modèle, clé API, test de connexion.

---

## 📦 Installation

1. Télécharge **`SnapBar-x.y.z.dmg`** depuis la page [Releases](../../releases/latest).
2. Ouvre le DMG et glisse **SnapBar** dans **Applications**.
3. Lance SnapBar : son icône apparaît dans la barre des menus.
4. Autorise SnapBar dans **Réglages Système → Confidentialité et sécurité → Accessibilité**. C'est nécessaire pour lire la sélection et coller le texte.
5. *(Facultatif)* Active **« Lancer SnapBar au démarrage du Mac »** dans Réglages → Général.

> [!NOTE]
> SnapBar n'est pas encore notarisée par Apple. À la première ouverture, macOS peut dire que l'app « ne peut pas être vérifiée ». Fais alors **clic droit → Ouvrir**, ou va dans **Réglages Système → Confidentialité et sécurité → Ouvrir quand même**.

> [!TIP]
> Après une mise à jour, si la barre n'apparaît plus, retire SnapBar de la liste **Accessibilité** (bouton −) puis rajoute-la (bouton +).

**Configuration requise :** macOS 14 Sonoma ou plus récent, Mac Apple Silicon ou Intel.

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

### Claude (Anthropic)

1. Crée une clé API sur [console.anthropic.com](https://console.anthropic.com/settings/keys).
2. Choisis **Claude** dans Réglages → IA, colle la clé et clique sur **Enregistrer**.
3. Clique sur **Tester la connexion**.

Le texte est alors envoyé à l'API Claude, payante à l'usage.

---

## 🔒 Confidentialité

- **Aucune télémétrie**, aucun compte, aucun serveur SnapBar.
- Le texte sélectionné n'est envoyé à l'IA **que lorsque tu cliques sur une action IA** (ou sur Traduire), et uniquement au moteur que tu as choisi. Par défaut, c'est ton modèle local.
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
| `swiftformat .` · `swiftlint lint` | Mise en forme et vérification du code |

---

## 🧭 Architecture

Application **SwiftUI + AppKit** en Swift 6, sans dépendance externe.

```
SnapBar/
├── SnapBarApp.swift        Point d'entrée, menu de la barre des menus, mode démo
├── Selection/              Détection de la sélection (souris, raccourci) et lecture du texte
├── Bar/                    Fenêtre flottante, état et actions, vues, icônes
├── Actions/                Catalogue des actions (ordre, activation, actions IA, épinglage)
├── AI/                     Clients IA : serveur local compatible OpenAI et API Claude
├── Settings/               Onglets Général, Actions, IA, À propos
└── System/                 Réglages, raccourci global, trousseau, simulation clavier
```

- La barre est un `NSPanel` **non activant** : l'app où tu as sélectionné le texte garde le focus, ce qui permet de coller ou de remplacer directement dedans.
- La sélection est lue avec l'**API d'accessibilité** de macOS, puis avec ⌘C en secours.
- Le design utilise le flou natif (`NSVisualEffectView`), les SF Symbols et des animations courtes.

---

<p align="center">
  <sub>Fait avec ❤️ sur Mac, en SwiftUI.</sub>
</p>
