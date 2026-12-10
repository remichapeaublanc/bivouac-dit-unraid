# Installer Bivouac-DIT sur une autre machine (NAS, Portainer, CasaOS, VM…)

[← Retour à l'accueil](../README.md)

Bivouac-DIT fonctionne sur pratiquement n'importe quel NAS, serveur maison ou système compatible **Docker Compose** (TrueNAS, OpenMediaVault, Portainer, CasaOS, QNAP, etc.).

> [!TIP]
> Si votre machine est un serveur Linux sans interface graphique (terminal / SSH uniquement), suivez plutôt le guide [**Linux ou Raspberry Pi**](linux.md) : une seule commande fait tout automatiquement.

## Avant de commencer

- **Docker avec Compose** installé (souvent appelé *Stack*, *Projet* ou *Application* dans l'interface web d'un NAS).
- Un processeur **64 bits** (Intel/AMD ou ARM).
- Un **gros disque dédié aux rushes**, séparé du disque système.

---

## 1. Préparer le dossier des rushes

1. Créez un dossier **neuf et vide** sur votre gros disque (par exemple `/srv/rushes` ou `/mnt/pool/rushes`).
2. Donnez au serveur Bivouac le droit d'écrire dans ce dossier :
   - **Depuis une interface NAS** : donnez le droit **Lecture/écriture** au groupe **`users`** (GID `100`).
   - **Depuis un terminal Linux** : donnez le dossier à l'utilisateur **`65532:100`** :

```bash
sudo chown 65532:100 /CHEMIN/VERS/VOS/RUSHES
```

---

## 2. Télécharger le fichier Compose adapté

| Type de machine | Fichier à télécharger *(clic droit › Enregistrer sous)* |
|---|---|
| **NAS ou serveur Linux** (TrueNAS, OMV, Portainer, QNAP…) | [**docker-compose.yml**](https://raw.githubusercontent.com/remichapeaublanc/bivouac-dit-unraid/parcours-debutant/docker-compose.yml) |
| **Mac ou Windows avec Docker Desktop** | [**docker-compose-mac.yml**](https://raw.githubusercontent.com/remichapeaublanc/bivouac-dit-unraid/parcours-debutant/docker-compose-mac.yml) *(ou voir [le guide dédié](mac-windows.md))* |

---

## 3. Importer et configurer le projet

1. Dans l'interface de votre machine (Portainer › *Stacks*, OMV › *Compose*, TrueNAS › *Custom App*…), créez un nouveau projet / stack nommé `bivouac-dit` et chargez le fichier téléchargé.
2. Modifiez **une seule ligne** sous le commentaire *Dossier des rushes* : retirez `# ` et mettez le chemin exact de votre dossier (tel que votre machine l'affiche).

   **Avant :**
   ```yaml
         # - /CHEMIN/DU/DOSSIER:/main
   ```

   **Après :**
   ```yaml
         - /mnt/pool/rushes:/main
   ```

3. Démarrez le projet et attendez environ une minute.

---

## 4. Premier démarrage (dans les 30 minutes)

1. Ouvrez **`http://ADRESSE-IP-DE-LA-MACHINE:47100`** dans votre navigateur.

> [!IMPORTANT]
> **Vous avez 30 minutes** après le démarrage pour choisir votre **code administrateur** (4 caractères minimum) et le noter.
> Passé 30 minutes, redémarrez simplement le conteneur.

2. **Vérification** : vous choisissez votre code, puis l'assistant vous propose **`/main`** comme dossier des rushes. Votre serveur est prêt !

---

## Étape suivante

👉 [**Installer l'application Bivouac-DIT sur les postes Mac**](appli-mac.md)

---

## Cas particuliers & mises à jour

<details>
<summary><strong>Si vous installez Bivouac-DIT dans une machine virtuelle (VM)</strong></summary>

Pour utiliser un disque USB directement dans une VM (Proxmox, Freebox, NAS…) :
1. Branchez le disque sur l'appareil hôte.
2. Assignez son port USB à la machine virtuelle dans les réglages de la VM **avant** de la démarrer *(USB passthrough)*.
3. L'appareil hôte ne voit plus ce disque : il est désormais géré directement par la VM (suivez alors la fiche [Linux](linux.md) dans la VM).

</details>

<details>
<summary><strong>Mettre à jour Bivouac-DIT</strong></summary>

Dans l'interface de votre machine, mettez à jour / retéléchargez l'image `ghcr.io/remichapeaublanc/bivouac-dit:latest` puis redémarrez le projet. Vos réglages (volume `bivouac-appdata`) et vos rushes sont conservés.

</details>

---

Un problème ? Consultez le [**Guide de dépannage & Migration**](depannage.md).
