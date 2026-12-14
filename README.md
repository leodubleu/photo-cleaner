# Photo Cleaner

<img src="PhotoCleaner/Assets.xcassets/AppIcon.appiconset/icon.png" width="96" align="right" alt="Icône de Photo Cleaner">

Une app iPhone pour faire le tri dans sa pellicule, **mois par mois**, façon Tinder : on glisse à droite pour garder, à gauche pour supprimer, puis on vide la corbeille d'un coup.

App open source écrite en SwiftUI, sans pub, sans compte, sans connexion internet : tout se passe sur l'iPhone. Elle s'installe hors App Store avec **AltStore / AltServer**, et un compte Apple gratuit suffit.

- **Version actuelle :** 1.1
- **iOS minimum :** 17.0
- **Fichier prêt à installer :** [`PhotoCleaner.ipa`](PhotoCleaner.ipa) (≈ 250 Ko, non signé : AltStore/AltServer le signe avec ton propre identifiant Apple)
- **Confidentialité :** l'app ne collecte rien et n'envoie rien. Elle n'a même pas besoin d'internet, sauf pour afficher les photos stockées sur iCloud.

---

## Sommaire

1. [Utiliser l'app](#1-utiliser-lapp)
2. [Installer sur l'iPhone](#2-installer-sur-liphone) (Mac ou [PC Windows](#depuis-un-pc-windows))
3. [Renouveler tous les 7 jours](#3-renouveler-tous-les-7-jours)
4. [Recompiler le .ipa](#4-recompiler-le-ipa)
5. [Comment le projet est construit](#5-comment-le-projet-est-construit)
6. [Dépannage](#6-dépannage)

---

## 1. Utiliser l'app

### Premier lancement
Au premier lancement, l'app demande l'accès aux photos. Choisis **« Autoriser l'accès complet »** : avec un accès limité, elle ne voit qu'une partie de la pellicule. Si tu as refusé, l'app affiche un bouton qui ouvre Réglages.

### Accueil
- **Tout / Photos / Vidéos** : choisis ce que tu veux trier.
- **Compteurs** : nombre d'éléments, combien il en reste à trier, combien tu en as supprimé au total.
- **Liste des mois** : chaque mois a sa miniature, le nombre d'éléments restants et une barre de progression. « Terminé ✓ » apparaît quand tout le mois est trié.
- **Menu ⋯** (en haut à gauche) :
  - *Recharger la pellicule*
  - *Recommencer le tri à zéro* : les éléments déjà gardés seront proposés à nouveau.
- **🗑 avec un nombre** (en haut à droite) : ouvre la corbeille.
- Tire la liste vers le bas pour la rafraîchir.

### Trier un mois

| Geste / bouton | Effet |
|---|---|
| Glisser **à droite** ou **♥** | Garder. L'élément ne sera plus jamais reproposé. |
| Glisser **à gauche** ou **✕** | Mettre à la corbeille (rien n'est supprimé à ce stade). |
| **↺** | Annuler le dernier choix. |
| 🔇 / 🔊 sur une vidéo | Activer ou couper le son. Les vidéos se lisent en boucle, sans son par défaut. |

La date et, pour les vidéos, la durée sont affichées en bas de chaque carte.

### Corbeille et suppression
- La corbeille montre tout ce que tu as glissé à gauche, avec la **place libérée** estimée.
- **Touche un élément** pour le récupérer.
- Le bouton **« Supprimer N éléments »** déclenche la confirmation d'iOS. Une fois confirmé, les éléments vont dans **Photos → Albums → Supprimés récemment**, où ils restent 30 jours avant d'être effacés définitivement.
- La corbeille est **sauvegardée** : si tu fermes l'app sans la vider, tes choix sont conservés.

### Ce que l'app retient
Ces données restent sur l'iPhone (dans `UserDefaults`) et sont conservées quand tu réinstalles une nouvelle version **par-dessus** l'ancienne :
- les éléments gardés ;
- le contenu de la corbeille ;
- le total des éléments supprimés.

Si tu supprimes l'app, tout est remis à zéro. Tes photos ne sont jamais touchées sans ta confirmation dans la fenêtre d'iOS.

---

## 2. Installer sur l'iPhone

### Prérequis
- **AltServer** installé et lancé sur le Mac : c'est l'icône en losange dans la barre des menus.
- **AltStore** installé sur l'iPhone.
- Sur l'iPhone, **Mode développeur** activé : Réglages → Confidentialité et sécurité → Mode développeur.
- Un compte Apple **gratuit** suffit. Limites : 3 apps actives au maximum (AltStore compris) et une signature valable **7 jours**.

### Méthode A : via AltStore sur l'iPhone (recommandée)
Avec cette méthode, l'app apparaît dans **My Apps** et AltStore peut la renouveler tout seul.

1. Envoie `PhotoCleaner.ipa` sur l'iPhone. Le plus simple : télécharge-le directement depuis ce dépôt dans Safari sur l'iPhone (`PhotoCleaner.ipa` → **Download raw file**), ou envoie-le par AirDrop depuis un Mac et choisis **« Enregistrer dans Fichiers »**.
2. Vérifie que le Mac a AltServer ouvert et qu'il est **sur le même Wi-Fi** que l'iPhone (ou branché en USB).
3. Ouvre **AltStore → My Apps**, touche **+** en haut à gauche et choisis `PhotoCleaner.ipa`.
4. Entre ton identifiant Apple si AltStore le demande.

### Méthode B : directement depuis le Mac
Plus rapide, mais **l'app n'apparaît pas dans My Apps**, donc AltStore ne la renouvelle pas automatiquement.

1. Branche l'iPhone en USB et déverrouille-le.
2. Maintiens **⌥ Option** et clique sur l'icône **AltServer** dans la barre des menus.
3. Choisis **Sideload .ipa…**, puis ton iPhone, puis `PhotoCleaner.ipa`.

### Depuis un PC Windows
Tu peux installer et renouveler l'app avec un PC Windows. En revanche, tu ne peux **pas la recompiler** : il faut Xcode, donc un Mac. Utilise donc le `PhotoCleaner.ipa` déjà présent dans ce dépôt.

**1. Récupérer le `.ipa`**
Pas besoin de compte GitHub.
- **Sur le PC** : ouvre `PhotoCleaner.ipa` dans le dépôt, puis clique sur le bouton **Download raw file** (l'icône ⬇ en haut à droite du fichier).
- **Ou directement sur l'iPhone**, ce qui évite le transfert : ouvre le dépôt dans Safari → `PhotoCleaner.ipa` → **Download raw file**. Le fichier arrive dans Fichiers → Téléchargements.

**2. Préparer AltServer sur le PC (une seule fois)**
1. Installe **iTunes** depuis le Microsoft Store. iCloud n'est plus nécessaire pour AltStore Classic.
2. Télécharge AltServer pour Windows (`AltInstaller.zip` sur [altstore.io](https://altstore.io)), décompresse-le et lance `Setup.exe`.
3. Cherche « AltServer » dans la barre des tâches, fais un clic droit et choisis **Exécuter en tant qu'administrateur**. Autorise l'accès au réseau privé si Windows le demande. L'icône en losange apparaît en bas à droite, près de l'horloge.
4. Branche l'iPhone en USB, déverrouille-le et touche « Se fier » si besoin.
5. Ouvre iTunes, connecte-toi avec ton identifiant Apple et active la **synchronisation Wi-Fi** pour l'iPhone. C'est ce qui permet le renouvellement sans câble.
6. Si AltStore n'est pas encore sur l'iPhone : clique sur l'icône AltServer → **Install AltStore** → ton iPhone.

**3. Installer Photo Cleaner**
- **Méthode A (recommandée)**, identique au Mac : `PhotoCleaner.ipa` sur l'iPhone → AltStore → My Apps → **+**. Le PC doit avoir AltServer lancé et être sur le même Wi-Fi.
- **Méthode B** : maintiens **Maj (Shift)** et clique sur l'icône AltServer → **Sideload .ipa…** → ton iPhone → `PhotoCleaner.ipa`. Sur Windows, c'est Maj et non ⌥ Option.

**Renouvellement** : comme sur Mac (voir [section 3](#3-renouveler-tous-les-7-jours)). Il faut simplement qu'AltServer tourne sur le PC, lancé en administrateur, avec iTunes installé.

> Si AltServer ne trouve pas l'iPhone sur Windows : vérifie qu'iTunes est installé et ouvert, relance AltServer **en administrateur**, puis essaie en USB.

### Après l'installation
- Si iOS affiche « Développeur non approuvé » : va dans Réglages → Général → **VPN et gestion de l'appareil**, puis fais confiance à ton identifiant Apple.
- Ne garde qu'une seule installation. Si tu passes de la méthode B à la méthode A, supprime d'abord l'app installée depuis le Mac. Ta progression de tri sera alors perdue.

---

## 3. Renouveler tous les 7 jours

Avec un compte gratuit, la signature expire au bout de 7 jours. À ce moment-là, l'app refuse de s'ouvrir, mais **aucune donnée n'est perdue** : il suffit de la renouveler.

- **Installée par AltStore (méthode A) :** AltStore la renouvelle en arrière-plan si le Mac a AltServer ouvert sur le même Wi-Fi. Tu peux aussi forcer le renouvellement dans My Apps → **Refresh All**. Le compte à rebours est affiché sous l'app.
- **Installée depuis le Mac (méthode B) :** refais le *Sideload .ipa…* avec le même fichier.

---

## 4. Recompiler le .ipa

À faire après chaque modification du code.

> La recompilation n'est possible que sur un **Mac**. Depuis Windows, installe le `.ipa` déjà présent dans le dépôt.

### Prérequis sur le Mac
- **Xcode** (testé avec Xcode 26.6).
- **XcodeGen** : `brew install xcodegen`. Le script l'installe tout seul s'il manque.

### En un double-clic
Double-clique sur **`Installer sur iPhone.command`**. Si macOS bloque le script : clic droit → Ouvrir. Le script :

1. génère `PhotoCleaner.xcodeproj` à partir de `project.yml` (`xcodegen generate`) ;
2. **si un compte Apple est configuré dans Xcode** (Réglages → Comptes), qu'un identifiant d'équipe est fourni (voir ci-dessous) et que l'iPhone est branché : compile, signe et installe directement l'app sur l'iPhone, sans AltServer ;
3. dans tous les cas, compile une version **non signée** et l'emballe dans `PhotoCleaner.ipa` ;
4. ouvre le Finder sur le `.ipa`, que tu peux ensuite installer comme décrit à la [section 2](#2-installer-sur-liphone).

Le script retire aussi du `.ipa` les informations de débogage, qui contiennent les chemins des dossiers du Mac (et donc ton nom d'utilisateur macOS). Il affiche `ATTENTION` s'il en reste.

Tout ce qu'affiche le script est enregistré dans `install.log`. Les lignes `ECHEC_…` / `IPA_OK` résument le résultat.

> Sans compte dans Xcode, l'étape 2 affiche `No Accounts` et `SIGNE_INDISPONIBLE`. C'est normal, le `.ipa` est quand même créé.

### Installer directement avec ton compte Apple (facultatif)
Le projet ne contient aucun identifiant d'équipe : chacun utilise le sien. Pour que le script installe l'app sans passer par AltServer :
1. Ajoute ton compte Apple dans Xcode → Réglages → **Comptes**.
2. Récupère ton **Team ID** : il s'affiche dans Xcode → Réglages → Comptes → ton équipe, ou sur developer.apple.com → Membership.
3. Crée un fichier `.team` à la racine du projet contenant uniquement ce Team ID. Ce fichier est ignoré par git et ne sera jamais publié. Tu peux aussi lancer le script avec la variable `DEVELOPMENT_TEAM=XXXXXXXXXX`.

Tu peux aussi changer `PRODUCT_BUNDLE_IDENTIFIER` dans `project.yml` si l'identifiant `io.github.photocleaner.app` est déjà pris sur ton compte.

### À la main (Terminal)
```bash
xcodegen generate

xcodebuild -project PhotoCleaner.xcodeproj -scheme PhotoCleaner -configuration Release \
  -destination 'generic/platform=iOS' -derivedDataPath build-unsigned \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" build

mkdir -p ipa-tmp/Payload
cp -R build-unsigned/Build/Products/Release-iphoneos/PhotoCleaner.app ipa-tmp/Payload/
xcrun strip -S -x ipa-tmp/Payload/PhotoCleaner.app/PhotoCleaner
(cd ipa-tmp && zip -qry ../PhotoCleaner.ipa Payload) && rm -rf ipa-tmp
```

### Ouvrir dans Xcode
`xcodegen generate`, puis ouvre `PhotoCleaner.xcodeproj`. Le fichier `.xcodeproj` n'est pas versionné : `project.yml` est la source de vérité. Toute modification des réglages du projet se fait donc dans `project.yml`.

### Avant de publier une nouvelle version
1. Augmente `MARKETING_VERSION` (par exemple `1.2`) et `CURRENT_PROJECT_VERSION` dans `project.yml`.
2. Relance le script.
3. Commite le nouveau `PhotoCleaner.ipa` avec le code.

---

## 5. Comment le projet est construit

```
PhotoCleaner/
├── project.yml                  # Définition du projet (XcodeGen) : bundle id, version, iOS 17, permissions
├── Installer sur iPhone.command # Script de génération + compilation + .ipa
├── PhotoCleaner.ipa             # Dernière version compilée (non signée)
└── PhotoCleaner/
    ├── PhotoCleanerApp.swift    # Point d'entrée SwiftUI
    ├── PhotoLibrary.swift       # Modèle : accès à la photothèque, tri, corbeille, suppression
    ├── Views.swift              # Écrans : accueil, tri par swipe, corbeille, lecteur vidéo
    ├── Info.plist               # Généré par XcodeGen (texte d'autorisation Photos)
    └── Assets.xcassets          # Icône et couleur d'accent
```

**Points techniques**
- **Bundle id :** `io.github.photocleaner.app`. AltStore le modifie à l'installation, c'est normal.
- **Photothèque** : framework Photos (`PHAsset`). Les photos et vidéos sont chargées en arrière-plan, triées par date et regroupées par mois.
- **Suivi en direct** : `PHPhotoLibraryChangeObserver`. Un élément supprimé, dans l'app ou dans l'app Photos, disparaît aussitôt de partout. Les éléments supprimés pendant la session sont aussi filtrés, au cas où iOS (iCloud) tarde à les retirer.
- **Suppression** : `PHAssetChangeRequest.deleteAssets`. iOS affiche lui-même la confirmation, et les éléments vont dans « Supprimés récemment ».
- **Vidéos** : `AVQueuePlayer` + `AVPlayerLooper` pour la lecture en boucle. Le son est coupé par défaut et passe en mode `.playback` quand on l'active.
- **Persistance** : identifiants (`localIdentifier`) des éléments gardés et de la corbeille, stockés dans `UserDefaults`.
- Les vidéos et photos stockées sur iCloud sont téléchargées à la volée (`isNetworkAccessAllowed`).

---

## 6. Dépannage

| Problème | Solution |
|---|---|
| L'app n'est pas dans **My Apps** d'AltStore | Elle a été installée depuis le Mac (méthode B). Réinstalle-la avec la méthode A. |
| « Développeur non approuvé » | Réglages → Général → VPN et gestion de l'appareil → faire confiance. |
| L'app ne s'ouvre plus (crash immédiat) | La signature a expiré. Voir [section 3](#3-renouveler-tous-les-7-jours). |
| AltStore : « Maximum app limit reached » | Compte gratuit = 3 apps actives. Désactive ou supprime une autre app sideloadée. |
| AltStore ne trouve pas AltServer | Ordinateur allumé, AltServer ouvert, même Wi-Fi. Sinon, branche en USB. |
| (Windows) AltServer ne voit pas l'iPhone | iTunes installé et ouvert, synchronisation Wi-Fi activée, AltServer lancé **en administrateur**. |
| (Windows) Pas d'option « Sideload .ipa… » | Maintiens **Maj (Shift)** en cliquant sur l'icône AltServer. |
| L'app ne voit que quelques photos | Accès limité : Réglages → Photo Cleaner → Photos → **Accès complet**. |
| Une vidéo ou photo met du temps à s'afficher | Elle est sur iCloud et se télécharge. |
| Le script s'arrête sur `ECHEC_XCODEGEN` | Installe XcodeGen : `brew install xcodegen`. |
| Compilation en échec | Regarde les lignes `error:` dans `install.log`. |

---

## Contribuer

Les suggestions et corrections sont les bienvenues : ouvre une *issue* ou une *pull request*.

Avant de publier un nouveau `.ipa`, recompile-le avec le script : il retire automatiquement les chemins de ton Mac. Ne commite jamais ton fichier `.team`.

