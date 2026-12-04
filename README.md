<p align="center">
  <img src="Resources/AppIcon-1024.png" width="128" alt="Icône de Ristretto">
</p>

<h1 align="center">Ristretto</h1>

<p align="center">
  Une micro-app pour la barre des menus de macOS qui garde votre Mac éveillé,<br>
  en pilotant <code>caffeinate -dimsu</code> sans passer par le Terminal.
</p>

---

## Fonctionnalités

- **Déclenchement manuel** : 15 min, 30 min, 1 h, 2 h, illimité (∞), ou une durée libre par pas de 15 min.
- **Plage horaire automatique** : une heure de début, une heure de fin et des jours de la semaine. Les plages qui passent minuit (ex. 22:00 → 06:00) sont gérées.
- **Arrêt à tout moment** : si vous arrêtez pendant une plage, elle reste suspendue jusqu'à sa fin (un bouton permet de la reprendre).
- **Icône dans la barre des menus** : une tasse vide au repos, pleine quand le Mac est maintenu éveillé, et un panneau avec l'état, le temps restant et les actions.
- **Ouverture à l'ouverture de session**, pour que les plages horaires se déclenchent même après un redémarrage.
- Pas d'icône dans le Dock, aucune dépendance, quelques Mo.

## Comment ça marche

Ristretto lance simplement :

```
/usr/bin/caffeinate -dimsu -w <pid de Ristretto>
```

| Option | Effet |
|---|---|
| `-d` | empêche l'écran de s'éteindre |
| `-i` | empêche la mise en veille du système pour inactivité |
| `-m` | empêche la mise en veille du disque |
| `-s` | empêche la mise en veille du système (uniquement sur secteur) |
| `-u` | déclare l'utilisateur actif (allume l'écran s'il était éteint) |
| `-w` | lie caffeinate à Ristretto : si l'app plante ou est quittée, caffeinate s'arrête avec elle et le Mac peut de nouveau dormir |

Pour vérifier ce qui est actif :

```bash
pmset -g assertions | grep caffeinate
```

## Installation

Prérequis : macOS 14 (Sonoma) ou plus récent, et les outils de développement Apple. Les Command Line Tools suffisent, Xcode n'est pas nécessaire :

```bash
xcode-select --install
```

Puis :

```bash
git clone https://github.com/tackdown/ristretto.git
cd ristretto
./build.sh --install
```

`build.sh` compile l'app, l'assemble dans `build/Ristretto.app`, la signe localement (signature ad hoc), puis avec `--install` la copie dans `/Applications` et la lance. Sans `--install`, l'app est seulement construite dans `build/`.

> L'app n'est pas signée avec un certificat de développeur Apple. Comme vous la compilez vous-même, macOS ne la bloque pas.

### Désinstallation

Quittez Ristretto depuis son menu, puis :

```bash
rm -rf /Applications/Ristretto.app
defaults delete io.github.tackdown.ristretto
```

## Développement

```
Sources/Ristretto/
├── RistrettoApp.swift          point d'entrée, icône de la barre des menus
├── AppState.swift              état, minuterie, plage horaire, ouverture au démarrage
├── CaffeinateController.swift  lancement et arrêt du processus caffeinate
├── Schedule.swift              calcul des plages horaires
└── MenuView.swift              interface SwiftUI du panneau
Scripts/make-icon.swift         génère Resources/AppIcon-1024.png
```

Lancer les tests (logique des plages horaires) :

```bash
swift test
```

Avec seulement les Command Line Tools, il peut falloir indiquer où se trouve le framework de test :

```bash
FW=/Library/Developer/CommandLineTools/Library/Developer/Frameworks
swift test -Xswiftc -F$FW -Xlinker -F$FW -Xlinker -rpath -Xlinker $FW
```

Regénérer l'icône après l'avoir modifiée :

```bash
swift Scripts/make-icon.swift Resources/AppIcon-1024.png
```

## Licence

[MIT](LICENSE)
