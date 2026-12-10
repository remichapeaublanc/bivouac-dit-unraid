# Bivouac-DIT

**Bivouac-DIT** décharge les cartes caméra d'un tournage sur un serveur, fait les copies et les prouve.
*Bivouac-DIT offloads camera cards to a server, makes copies and proves them.*

---

## Comment ça fonctionne ?

Un tournage avec Bivouac-DIT repose sur deux éléments :

1. **Un serveur** (Unraid, Raspberry Pi, Linux, Synology ou ordinateur) qui stocke les rushes et vérifie les copies.
2. **L'application Mac** installée sur les postes de décharge, qui trouve le serveur automatiquement sur le réseau local.

> [!TIP]
> **Internet n'est nécessaire que pour le téléchargement initial.** Une fois installé, tout fonctionne 100 % en réseau local sur le tournage, sans connexion Internet.

---

## Choisissez votre serveur

Cliquez sur votre machine pour suivre son guide pas à pas (2 à 5 minutes) :

| Votre serveur | Guide d'installation | Niveau |
|---|---|---|
| **Unraid** *(Recommandé)* | [**Installer sur Unraid →**](docs/unraid.md) | Très simple (quelques clics) |
| **Linux ou Raspberry Pi** | [**Installer sur Linux / Raspberry Pi →**](docs/linux.md) | Simple (1 commande guidée) |
| **Synology (DSM 7.2+)** | [**Installer sur Synology →**](docs/synology.md) | Simple (interface web DSM) |
| **Mac ou Windows** *(test ou petit tournage)* | [**Installer sur Mac ou Windows →**](docs/mac-windows.md) | Simple (Docker Desktop) |
| **Autre NAS / Docker / VM** *(TrueNAS, OMV, Portainer…)* | [**Installer sur une autre machine →**](docs/autre-machine.md) | Intermédiaire |

---

## Étape suivante & aide

- **Installer l'application sur les postes Mac** → [**Guide de l'appli Mac**](docs/appli-mac.md)
- **Un souci ou une ancienne installation (< 0.19.34) ?** → [**Dépannage & Migration**](docs/depannage.md)

---

<details>
<summary><strong>Informations techniques (pour administrateurs)</strong></summary>

- **Image Docker** : `ghcr.io/remichapeaublanc/bivouac-dit:latest` (multi-architecture : `amd64` et `arm64`).
- **Ports réseau fixes** : `47100` (interface web), `47200` (postes chiffrés), `47201` (envoi en clair sur réseau local).
- **Sécurité** : conteneur non-root (`99:100` sur Unraid, `65532:100` ailleurs), système de fichiers racine en lecture seule (`read-only`), toutes les capabilities Linux retirées (`cap-drop=ALL`).
- **Licence** : [MIT](LICENSE).

</details>
