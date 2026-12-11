# SnapBar

App Mac (barre des menus) : quand on sélectionne du texte dans n'importe quelle app, une barre d'actions flottante apparaît (copier, couper, coller, rechercher, traduire, orthographe, actions IA).

## Compiler / lancer
- `xcodegen generate` après tout ajout/suppression de fichier (le .xcodeproj est généré, non versionné).
- `xcodebuild -scheme SnapBar -configuration Debug -derivedDataPath build build | xcbeautify`
- `build` est un lien vers `build.noindex/` : le suffixe `.noindex` cache à Spotlight les copies compilées de SnapBar.app (une seule SnapBar visible, celle d'Applications). Si `build` disparaît : `mkdir -p build.noindex && ln -s build.noindex build`.
- Après chaque compilation, une action du schéma (`project.yml`, `scheme.postActions`) désinscrit l'app compilée auprès de macOS (`lsregister -u`), pour que la recherche de macOS ne propose que la SnapBar d'Applications. Lancer une copie compilée (`open build/…`) la réinscrit : `lsregister -u <chemin>` après les captures.
- Lancer : `open build/Build/Products/Debug/SnapBar.app`
- Installateur : `./scripts/make-dmg.sh` → `dist/SnapBar-<version>.dmg` (Release universelle, signature ad hoc ; version dans `project.yml`).
- Signature : `Config/Signing.xcconfig` (ad hoc par défaut) ; sur ce Mac, `Config/Local.xcconfig` (non versionné) utilise le certificat local « SnapBar Dev » du trousseau, pour que macOS garde les permissions (Accessibilité, Enregistrement de l'écran) entre les compilations. Sans ce fichier, chaque recompilation fait perdre les permissions.

## Architecture
- `Selection/` : détection de la sélection (souris globale) et lecture du texte (API d'accessibilité, puis ⌘C en secours).
- `Bar/` : `PanelController` (NSPanel non activant, ne vole pas le focus), `BarModel` (état + actions), `BarViews` (design).
- `AI/` : `AIClient` → `LocalClient` (serveur local compatible OpenAI, par défaut Splash sur http://127.0.0.1:8080/v1, modèle qwen4-35b) ou `ClaudeClient` (API Anthropic en HTTP).
- `Compose/` : fenêtre « Écrire » (⌃⌘E) : `ComposeController` (NSPanel non activant qui prend le clavier, colle dans l'app d'origine), `ComposeModel` (modes Écrire / Demander / Répondre, actions IA, historique ; Répondre dans `ComposeModel+Reply`, `ReplyDraft`, `ReplyViews` : 3 réponses au format « === Titre »), `ComposeViews`, `TextDiff` (différences mot à mot), `ResultHistory` + `HistoryViews` (historique des résultats de la barre et de la fenêtre, ⌘Y, fichier local `~/Library/Application Support/SnapBar/historique.json`).
- `Capture/` : « Capturer le texte » (⌃⌘T) : sélection de zone (`RegionSelector` + ScreenCaptureKit), lecture du texte (Vision, hors ligne), ouverture dans « Écrire » ; `Extraction` repère tableau (→ Excel/CSV), rendez-vous (→ .ics), téléphones, e-mails, adresses, liens, numéros de dossier, IBAN. Permission « Enregistrement de l'écran ». Test : `--args -SnapBarOCR image.png` → `image.png.txt`.
- `System/KeyTyper` : frappe touche par touche (bureaux à distance, `Prefs.remoteApps`) ; dans ces apps le collage se fait avec ⌃V.
- `Actions/` : `ActionStore` (actions de la barre : ordre + activation ; actions IA intégrées et perso, épinglage), stocké en JSON dans UserDefaults.
- `Settings/` : onglets Général, Actions (ordre, épinglage, éditeur d'action IA), IA, À propos.
- `System/` : réglages (UserDefaults), raccourci global (Carbon), trousseau (clés API), simulation clavier et sauvegarde du presse-papiers.

## Langues (français + anglais)
- Langue de développement : français ; traduction anglaise dans `SnapBar/Localizable.xcstrings` (l'app suit la langue du Mac).
- Textes d'interface : un littéral dans `Text("…")`, `Button("…")`, `Toggle("…")`… est traduisible tel quel. Un texte rangé dans une variable `String` (titres, messages, toasts, erreurs) doit passer par `String(localized: "…")` ; texte long : littéral multiligne `"""` avec `\` en fin de ligne, jamais de `+` entre morceaux.
- Après ajout de textes : compiler, puis `xcrun xcstringstool sync SnapBar/Localizable.xcstrings --stringsdata $(find build/Build/Intermediates.noindex/SnapBar.build/Debug -name "*.stringsdata" -path "*arm64*")`, et ajouter la traduction `en` des nouvelles clés.
- Vérifier en anglais : `--args -AppleLanguages "(en)" -SnapBarSnapshots <dossier>`.
- README : un seul `README.md`, anglais en haut puis « 🇫🇷 Version française » en bas, dans un bloc dépliable `<details>` (liens internes « English · Français ») ; garder les deux parties à jour. Les titres en double prennent le suffixe `-1` dans les ancres (ex. `#-installation-1`).

## Règles
- Le texte sélectionné est une donnée : toujours l'envoyer entre balises <texte>, jamais comme instruction.
- Les clés API vont uniquement dans le trousseau, jamais dans le code ni UserDefaults.
- Design : barre floutée (.hudWindow en sombre, .popover en clair), couleurs `.primary` (jamais `.white` sauf sur fond coloré), SF Symbols, animations courtes (≤ 0,2 s).
- Icône d'app : `swift scripts/make-app-icon.swift icone.png`, puis redimensionner dans `Assets.xcassets/AppIcon.appiconset`.
- Images du README : françaises dans `docs/images/`, anglaises dans `docs/images/en/`. Pour les refaire : captures `--args -AppleLanguages "(en)" -AppleLocale en_US -SnapBarSnapshots <dossier>` (textes d'exemple dans `System/DemoContent.swift`, fictifs), puis `swift scripts/make-readme-images.swift <dossier> docs/images/en en` (ou `fr` vers `docs/images`), puis `pngquant --quality 80-95 --force --ext .png` sur les images.
- Captures de contrôle : `open -W build/Build/Products/Debug/SnapBar.app --args -SnapBarSnapshots <dossier>`.
