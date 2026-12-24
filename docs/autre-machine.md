# Autre machine (NAS, Portainer, CasaOS, VM…)

[← Accueil](../README.md)

*Serveur Linux en terminal / SSH ? Utilisez plutôt le [guide Linux](linux.md) (1 seule commande).*

## Prérequis

- Au moins **500 Mo de mémoire vive (RAM) libres** pour Bivouac-DIT, **1 Go ou plus** conseillé.
- Machine 64 bits (Intel/AMD ou ARM) avec **Docker Compose** (*Stack*, *Projet* ou *Application*).
- Un **gros disque dédié** pour les rushes (hors disque système).

## 1. Préparer le dossier des rushes

1. Créez un dossier **vide** sur votre gros disque (ex. `/mnt/pool/rushes`).
2. Donnez le droit **Lecture/écriture** au groupe **`users`** (GID `100`) — ou en terminal :

```bash
sudo chown 65532:100 /CHEMIN/VERS/VOS/RUSHES
```

## 2. Déployer le projet Compose

1. Téléchargez le fichier *(clic droit › Enregistrer sous)* :
   - **NAS / Linux** (TrueNAS, OMV, Portainer, QNAP…) : [**docker-compose.yml**](https://raw.githubusercontent.com/remichapeaublanc/bivouac-dit-unraid/main/docker-compose.yml)
   - **Docker Desktop (Mac / Windows)** : [**docker-compose-mac.yml**](https://raw.githubusercontent.com/remichapeaublanc/bivouac-dit-unraid/main/docker-compose-mac.yml)
2. Chargez-le dans votre interface (nom : `bivouac-dit`) et modifiez **une seule ligne** sous *Dossier des rushes* :

```yaml
      # Avant :
      # - /CHEMIN/DU/DOSSIER:/main

      # Après :
      - /mnt/pool/rushes:/main
```

3. Démarrez le projet.

## 3. Premier démarrage

1. Ouvrez **`http://IP-DE-LA-MACHINE:47100`**.
2. Dans les **30 minutes**, choisissez votre **code administrateur** (4 caractères min.), notez-le, tapez **Votre nom**, puis **Continuer** *(passé 30 min : redémarrez le conteneur)*.
3. Tapez le **Nom** du projet, choisissez le **Fuseau horaire**, cochez **Rushes**, puis cliquez **Créer**.
4. Cliquez **Terminer** : c'est prêt.

👉 Suite : [**installer l'appli sur les postes Mac, Linux ou Android**](../README.md#choisissez-votre-poste)

---

## Cas particuliers

<details>
<summary><strong>Machine virtuelle (VM) et disque USB</strong></summary>

Branchez le disque sur l'hôte, assignez son port USB à la VM (*USB passthrough*) **avant** de la démarrer, puis suivez le [guide Linux](linux.md) dans la VM.

</details>

<details>
<summary><strong>Mettre à jour</strong></summary>

Retéléchargez l'image `ghcr.io/remichapeaublanc/bivouac-dit:latest` puis relancez le projet. Vos réglages (`bivouac-appdata`) et vos rushes sont conservés.

</details>

<details>
<summary><strong>Désinstaller Bivouac-DIT (vos rushes ne sont pas touchés)</strong></summary>

1. Dans votre interface Docker, arrêtez et supprimez le projet / stack `bivouac-dit` (puis l'image si souhaité).
2. *(Optionnel)* Supprimez le volume `bivouac-appdata` pour effacer aussi les réglages.
3. Votre dossier de rushes reste intact.

</details>

Un souci ? → [Dépannage](depannage.md)
