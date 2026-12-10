# Bivouac-DIT

**Bivouac-DIT** décharge les cartes caméra d'un tournage sur un serveur, fait les copies et les prouve.
*Bivouac-DIT offloads camera cards to a server, makes copies and proves them.*

Deux éléments : **un serveur** (ci-dessous) + **l'appli sur les postes Mac**. Internet ne sert qu'au téléchargement ; sur tournage, tout fonctionne en réseau local.

## Choisissez votre serveur

| Machine | Guide |
|---|---|
| **Unraid** *(Recommandé)* | [**Installer sur Unraid →**](docs/unraid.md) |
| **Linux ou Raspberry Pi** | [**Installer sur Linux / Raspberry Pi →**](docs/linux.md) |
| **Synology (DSM 7.2+)** | [**Installer sur Synology →**](docs/synology.md) |
| **Mac ou Windows** *(test / petit tournage)* | [**Installer sur Mac / Windows →**](docs/mac-windows.md) |
| **Autre NAS / Docker / VM** *(TrueNAS, OMV, Portainer…)* | [**Installer sur une autre machine →**](docs/autre-machine.md) |

## Suite & aide

- [**Installer l'appli sur les postes Mac →**](docs/appli-mac.md)
- [**Dépannage & ancienne installation (< 0.19.34) →**](docs/depannage.md)

<details>
<summary><strong>Infos techniques</strong></summary>

- **Image** : `ghcr.io/remichapeaublanc/bivouac-dit:latest` (`amd64` et `arm64`).
- **Ports fixes** : `47100` (web), `47200` (postes), `47201` (envoi en clair local).
- **Sécurité** : non-root (`99:100` Unraid, `65532:100` ailleurs), `read-only`, `cap-drop=ALL`.
- **Licence** : [MIT](LICENSE).

</details>
