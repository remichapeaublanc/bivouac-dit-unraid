# Bivouac-DIT

**Bivouac-DIT** décharge les cartes caméra d'un tournage sur un serveur, fait les copies et les prouve.
*Bivouac-DIT offloads camera cards to a server, makes copies and proves them.*

## Ce qu'il vous faut

- **Une machine serveur** : idéalement dédiée (Unraid, NAS Synology, Raspberry Pi / mini-PC Linux), ou un PC personnel pour tester.
- **Un gros disque dédié aux rushes** (jamais la carte SD ni le disque système).
- **Au moins 500 Mo de mémoire vive (RAM) libres** sur le serveur, **1 Go ou plus** conseillé.
- **Internet pour l'installation uniquement** : sur tournage, tout fonctionne hors-ligne en réseau local.
- **Un poste de décharge, Mac, PC Linux ou appareil Android**, pour l'application (à installer après le serveur).

## Choisissez votre serveur

| Machine | Usage | Guide |
|---|---|---|
| **Unraid** *(Recommandé)* | Serveur dédié tournage | [**Installer sur Unraid →**](docs/unraid.md) |
| **Linux ou Raspberry Pi** | Serveur dédié ou PC Linux | [**Installer sur Linux / Raspberry Pi →**](docs/linux.md) |
| **Synology (DSM 7.2+)** | NAS dédié tournage | [**Installer sur Synology →**](docs/synology.md) |
| **Mac ou Windows** | Test ou petit tournage | [**Installer sur Mac / Windows →**](docs/mac-windows.md) |
| **Autre NAS / Docker / VM** *(TrueNAS, OMV, Portainer…)* | Serveur dédié | [**Installer sur une autre machine →**](docs/autre-machine.md) |

Pas d'Internet sur place ? [**Installer avec une clé USB →**](docs/sans-internet.md)

## Choisissez votre poste

- [**Installer l'appli sur les postes Mac →**](docs/appli-mac.md)
- [**Installer l'appli sur les postes Linux →**](docs/poste-linux.md)
- [**Installer l'appli sur les postes Android →**](docs/poste-android.md)

L'appli Windows n'est pas encore vérifiée.

## Aide

- [**Dépannage →**](docs/depannage.md)

<details>
<summary><strong>Infos techniques</strong></summary>

- **Image** : `ghcr.io/remichapeaublanc/bivouac-dit:latest` (`amd64` et `arm64`).
- **Ports fixes** : `47100` (web), `47200` (postes), `47201` (envoi en clair local).
- **Sécurité** : non-root (`99:100` Unraid, `65532:100` ailleurs), `read-only`, `cap-drop=ALL`.
- **Licence** : [MIT](LICENSE).

</details>
