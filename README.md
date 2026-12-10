# Bivouac-DIT

Bivouac-DIT décharge les cartes caméra d'un tournage sur un serveur, fait les copies et les prouve.
*Bivouac-DIT offloads camera cards to a server, makes the copies and proves them.*

## Installer

Le manuel pas à pas est dans [`INSTALLATION.md`](INSTALLATION.md). Il a une partie pour chaque machine :

| Machine | Fichier à utiliser |
|---|---|
| Unraid | onglet **Apps**, ou **Docker › Add Container** (voir le manuel) |
| Synology (Container Manager), Linux, Raspberry Pi | [`docker-compose.yml`](docker-compose.yml) |
| Mac (Docker Desktop) | [`docker-compose-mac.yml`](docker-compose-mac.yml) |
| Autre machine (autre NAS, Windows…) | voir la partie « Autre machine » du manuel |

Dans un fichier Compose, une seule ligne est à changer : celle du dossier des rushes.

Après l'installation, ouvrez `http://ADRESSE_DE_LA_MACHINE:47100` dans les 30 minutes, choisissez votre code, puis suivez l'assistant.

## Bon à savoir

- Image : `ghcr.io/remichapeaublanc/bivouac-dit:latest` (Intel/AMD et ARM).
- Portes fixes : page web 47100, postes 47200 et 47201.
- Le serveur tourne en lecture seule, sans droits d'administrateur.
- Mettre à jour : voir la partie « Mettre à jour » de votre machine dans le manuel. Les réglages et les rushes sont gardés.

Licence : MIT.
