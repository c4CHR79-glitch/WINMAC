# WinMac

WinMac est une petite application PowerShell pour donner à Windows 10 ou 11
quelques repères visuels inspirés de macOS : thème sombre/clair, fond d’écran,
barre des tâches centrée sous Windows 11, dock flottant et thème néon animé
pour l’interface WinMac.

## Lancer l’application

1. Télécharge [`WinMac-v1.1.exe`](dist/WinMac-v1.1.exe), ou récupère le dernier
   artefact **WinMac-v1.1-windows** dans l’onglet **Actions** du dépôt.
2. Double-clique sur `WinMac-v1.1.exe`.

Pour lancer la version script directement, double-clique sur
`Lancer-WinMac.bat`.

L’application n’installe aucune dépendance et ne demande pas les droits
administrateur. L’exécutable inclut le script PowerShell et utilise Windows
PowerShell déjà installé sur Windows 10 et 11. Si Windows affiche un avertissement
de sécurité pour un téléchargement, vérifie que le fichier provient bien de ce
dépôt.

## Modifications et restauration

Les réglages sont appliqués au profil de l’utilisateur connecté. Avant la
première modification, WinMac enregistre les valeurs originales dans
`%LOCALAPPDATA%\WinMac\backup.json`. Le bouton **Restaurer** remet ces valeurs
et l’ancien fond d’écran.

Le dock est une fenêtre WinMac indépendante ; il ne remplace pas l’Explorateur
Windows ni la barre des tâches. Le bouton **Style neon anime** ouvre la page de
prévisualisation et active ou désactive le thème de l’application et du dock.
L’animation est limitée à cette page ; Windows ne fournit pas d’interface
prise en charge pour animer les fenêtres système. Le centrage de la barre des
tâches est proposé uniquement sur Windows 11.

## Limites

WinMac ne remplace pas les cadres des fenêtres Windows et ne modifie pas les
fichiers système. Windows ne fournit pas d’interface prise en charge pour
remplacer globalement ces éléments ; les patchs tiers peuvent endommager le
système ou être annulés par une mise à jour. Les symboles du dock sont des
caractères de texte, et non des icônes Apple.
