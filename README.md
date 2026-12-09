# Bivouac-DIT : modèle Unraid

Modèle Docker pour Unraid (Docker > Add Container > choisir « bivouac-dit » dans la liste des modèles).

- Image : `ghcr.io/remichapeaublanc/bivouac-dit:latest` ; réseau `host` ; page web sur la porte 47100.
- Portes fixes, sans rien à écrire : page web 47100, postes 47200 (47201 libre).
- Le serveur tourne sous l'utilisateur 99:100, en lecture seule, sans droits d'administrateur.
- Données : `/mnt/user/appdata/bivouac-dit`. Rushes : un dossier au choix (facultatif, vide par défaut, on peut le choisir plus tard dans le logiciel). Disques branchés et partages réseau : `/mnt/disks` et `/mnt/remotes` (RW/Slave).
- Au premier démarrage : ouvrir la page web dans les 30 minutes, choisir le code, suivre l'assistant (sinon, redémarrer le conteneur).
- Le dossier des données doit appartenir à `nobody:users` (99:100).
- Licence : MIT.
