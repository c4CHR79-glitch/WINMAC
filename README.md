# WinMac

WinMac est une petite application PowerShell pour donner à Windows 10 ou 11
quelques repères visuels inspirés de macOS : thème sombre/clair, fond d’écran,
barre des tâches centrée sous Windows 11 et dock flottant.

## Lancer l’application

1. Télécharge ou clone ce dépôt sur un PC Windows 10 ou 11.
2. Double-clique sur `Lancer-WinMac.bat`.

Tu peux aussi ouvrir PowerShell dans le dossier et lancer `.\WinMac.ps1`.

Le script n’installe aucune dépendance et ne demande pas les droits
administrateur. Si Windows bloque le lancement d’un script téléchargé, consulte
les paramètres de sécurité de Windows plutôt que d’exécuter des commandes
inconnues avec des privilèges élevés.

## Modifications et restauration

Les réglages sont appliqués au profil de l’utilisateur connecté. Avant la
première modification, WinMac enregistre les valeurs originales dans
`%LOCALAPPDATA%\WinMac\backup.json`. Le bouton **Restaurer** remet ces valeurs
et l’ancien fond d’écran.

Le dock est une fenêtre WinMac indépendante ; il ne remplace pas l’Explorateur
Windows ni la barre des tâches. Le centrage de la barre des tâches est proposé
uniquement sur Windows 11. Les icônes système ne sont pas remplacées.

## Limites

WinMac ne remplace pas les cadres des fenêtres Windows et ne modifie pas les
fichiers système. Windows ne fournit pas d’interface prise en charge pour
remplacer globalement ces éléments ; les patchs tiers peuvent endommager le
système ou être annulés par une mise à jour. Les symboles du dock sont des
caractères de texte, et non des icônes Apple.
