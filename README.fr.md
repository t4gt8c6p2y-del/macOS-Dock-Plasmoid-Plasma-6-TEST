# macOS Dock Plasmoid pour KDE Plasma 6

[English](README.md) | [Deutsch](README.de.md) | **Français**

Un Dock autonome de style macOS pour Plasma 6, avec agrandissement des icônes,
gestion des tâches, contrôle des fenêtres et arrière-plan flouté adapté aux
couleurs du thème Qt.

## Fonctionnalités

- Agrandissement fluide des icônes au survol
- Réglages détaillés des animations pour la réactivité et l’amortissement de
  l’agrandissement, la hauteur des rebonds au clic et au lancement, les durées
  d’affichage/masquage du Dock, le rebond des groupes et le zoom des dossiers
- Réorganisation par glisser-déposer des lanceurs à la souris
- Groupes d’applications de style Android : déposez une application au centre
  d’une autre pour les regrouper, puis utilisez la grille ou la liste
  animée pour lancer, renommer, retirer ou dissocier les applications ; les
  lanceurs épinglés fonctionnent, que l’application soit ouverte ou fermée,
  y compris pour les fenêtres `.exe` de Wine/Proton
- Piles de téléchargements/dossiers facultatives avec vue de fichiers de style
  macOS ; d’autres dossiers peuvent être glissés directement depuis le
  gestionnaire de fichiers, avec une disposition en liste, grille ou éventail
  sélectionnée dans les réglages
- Anneaux de progression facultatifs pour les tâches Plasma et les
  téléchargements compatibles Unity sur les applications et les piles de dossiers correspondantes
- Badges KDE Connect facultatifs pour les liens et fichiers reçus récemment ;
  les liens sont associés au navigateur par défaut du système
- Corbeille facultative adaptée au thème avec état vide/plein et dépôt de fichiers
- Menu alimentation/session facultatif avec mise en veille, redémarrage, arrêt,
  verrouillage et déconnexion selon les capacités du système
- Sélecteur facultatif de bureaux à gauche ou à droite, avec numéros ou noms
  de bureaux définis dans Plasma et un bouton permanent pour en créer d’autres
- Aperçus interactifs des fenêtres avec activation et fermeture individuelles
- Lanceurs et applications en cours d’exécution dans un gestionnaire commun
- Menu contextuel pour ouvrir de nouvelles fenêtres et réduire, maximiser,
  restaurer ou fermer des fenêtres individuelles ou groupées
- Sélecteur de fenêtre KWin sécurisé pour forcer l’arrêt d’une fenêtre bloquée
- Masquage automatique lorsqu’une fenêtre est maximisée
- Les fenêtres ni maximisées ni en plein écran ne passent pas sous le Dock, comme
  sur macOS (script KWin installé par `install.sh`, désactivable dans les réglages ;
  les fenêtres maximisées et en plein écran ne sont jamais déplacées ni redimensionnées)
- Empilement adapté au plein écran et masquage forcé pour les lecteurs comme
  mpv et Dragon Player
- Placement configurable en bas, à gauche ou à droite, toujours centré sur le bord
- Animation d’entrée et de sortie sur chaque bord d’écran pris en charge
- Arrière-plan, bordure et indicateurs d’activité selon la palette Qt du système
- Couleur d’arrière-plan du thème ou personnalisée, avec arrondi, bordure,
  ombre, reflet et flou configurables
- Zone de flou précisément arrondie, sans fond rectangulaire au survol
- Interface complète en allemand, anglais américain et français selon la langue du système

## Spotlight et Siri IA

- **Spotlight** : une barre « Rechercher ou demander » et un panneau de résultats inspirés de macOS 27, ouverts avec la touche Windows, Alt+Espace, en tapant sur le bureau ou depuis l'icône du Dock. Le fond en verre suit les réglages Liquid Glass. Le bouton à gauche de la barre alterne entre *défaut* (apps, puis IA) → *apps* → *fichiers* → *presse-papiers* ; un double clic revient au défaut. Une catégorie Favoris (étoile) est disponible.
- **Siri IA** : une app de discussion avec historique des conversations (Gemini, GLM via OpenCode, ou tout service compatible OpenAI).
- **Identifiants** : stockés uniquement dans la configuration locale de Plasma (`~/.config`), jamais dans le dépôt, et exclus de « Copier le style ». À saisir dans les réglages, onglet *Identifiants*.
- `install.sh` copie `spotlight-integration.sh` dans `~/.local/share/macosdock/` et l'exécute : la touche Windows ouvre le Spotlight et KRunner est masqué. Annulation : `~/.local/share/macosdock/spotlight-integration.sh disable`, ou ignorer l'étape avec `MACOSDOCK_SKIP_SPOTLIGHT=1 ./install.sh`. Déconnectez-vous puis reconnectez-vous une fois.
- Le modèle GLM gratuit n'est accessible que par la commande `opencode` (opencode.ai) ; Gemini demande une clé gratuite sur aistudio.google.com/apikey.

### Pièces jointes et captures d'écran

- **Pièces jointes** : dans l'app Siri IA et dans la fenêtre de conversation du Spotlight, `Ctrl+V` joint une image ou des fichiers (copiés depuis une capture d'écran, un navigateur ou le gestionnaire de fichiers) ; le bouton `+` permet aussi de les choisir. Une image s'affiche en aperçu, un autre fichier par une icône de son type (PDF, Word, tableur…). Une image peut être envoyée sans aucun texte, et un clic sur une image, dans la conversation ou sur son aperçu au-dessus de la barre d'écriture avant l'envoi, l'ouvre en grand (clic à côté, croix ou `Échap` pour fermer). Les images sont envoyées à Gemini et aux services compatibles OpenAI ; la commande `opencode` ne reçoit que du texte.
- **Capture d'écran → Demander à Siri** : le plasmoïde a sa propre interface de capture, avec un seul bouton **Demander à Siri** à la place de la barre d'annotations de Spectacle (cette barre appartient à Spectacle : le plasmoïde ne peut ni la modifier ni la masquer). Faites glisser pour choisir une zone (`Entrée` prend tout l'écran, `Échap` annule), puis cliquez sur **Demander à Siri** : la fenêtre de conversation du Spotlight s'ouvre avec l'image au-dessus de la barre d'écriture, prête à être envoyée avec ou sans texte.
- **Lancer une capture** : clic droit sur le bouton `+` de la fenêtre de conversation du Spotlight, puis *Capture d'écran pour Siri…* ; ou associez un raccourci clavier à cette commande (Paramètres système → Clavier → Raccourcis → Ajouter → Commande ou script) :

  ```bash
  dbus-send --session --type=method_call --dest=org.macosdock.Spotlight /Spotlight org.macosdock.Spotlight.screenshot
  ```

  Pour y affecter votre touche de capture habituelle (par exemple `Impr. écran`), retirez d'abord cette touche de l'entrée *Spectacle* dans les mêmes réglages de raccourcis, puis affectez-la à la commande ci-dessus.
- **Prérequis** : [Spectacle](https://apps.kde.org/fr/spectacle/) doit rester installé : il prend la photo en arrière-plan, sans afficher sa propre interface, car un plasmoïde ne peut pas lire l'écran seul sous Wayland.

## Prérequis

- KDE Plasma 6
- Qt 6 avec Qt Quick/QML
- KDE Frameworks 6 WindowSystem, Service, Solid, I18n et KIO
- CMake et un compilateur C++17
- Gettext (`msgfmt`) pour les catalogues de traduction

KDE Connect est facultatif. S’il n’est pas installé ou en cours d’exécution,
l’intégration des partages récents reste inactive sans affecter le Dock.

Sous Arch Linux, installez les dépendances de compilation avec :

```bash
sudo pacman -S --needed base-devel cmake gettext qt6-declarative qt6-shadertools kservice kwindowsystem solid ki18n kio
```

## Installation

```bash
git clone https://github.com/DomiLuebben/macOS-Dock-Plasmoid-Plasma-6.git
cd macOS-Dock-Plasmoid-Plasma-6
./install.sh
systemctl --user restart plasma-plasmashell.service
```

Le script compile le petit module QML natif utilisé pour la zone de flou, les
actions KWin et les intégrations facultatives, compile les traductions, puis
installe ou met à jour le composant graphique.

Après « Forcer à quitter l’application… », le pointeur devient un sélecteur de
fenêtre. Sélectionnez la fenêtre bloquée ou appuyez sur `Échap` pour annuler.

Ajoutez ensuite **Gestionnaire de tâches macOS Dock** directement au bureau
depuis le sélecteur de composants graphiques. Ne l’ajoutez pas à un panneau
Plasma : le composant graphique de bureau, minimal et invisible, conserve
uniquement les réglages, tandis que le Dock s’exécute dans sa propre fenêtre
transparente. Choisissez le bas, la gauche ou la droite dans les réglages ; le
Dock reste toujours centré sur le bord d’écran sélectionné.

Pour créer un groupe, faites glisser une application au centre d’une autre. La
cible s’agrandit immédiatement ; relâchez pour créer le groupe. Un dépôt entre
deux icônes continue de simplement réorganiser le Dock. Les applications
groupées conservent le suivi natif des tâches et les animations de réduction de
Plasma. Lorsqu’une application groupée possède plusieurs fenêtres, son entrée
ouvre une liste de fenêtres imbriquée au lieu de réduire une fenêtre arbitraire.
La grille de style Android ou la liste compacte se sélectionne dans les
réglages du Dock.

Lors d’une mise à niveau depuis une ancienne version, retirez d’abord le Dock
de son ancien panneau Plasma. Si ce panneau a été créé uniquement pour le Dock,
supprimez le panneau entier. Ajoutez ensuite le composant directement au bureau.

## Animation de réduction comme sur macOS

Pour obtenir la même animation de réduction des fenêtres que sur macOS, ouvrez **Paramètres système → Animations**, choisissez **Lampe magique** pour l'effet de **réduction des fenêtres**, et réglez la **durée de l'animation** sur **150 ms**.

## Licence

GPL-2.0-or-later
