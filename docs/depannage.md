# Dépannage & Migration

[← Accueil](../README.md)

## Problèmes fréquents

### La page `http://IP:47100` ne s'ouvre pas
- Attendez 1 minute après le démarrage et vérifiez que le conteneur est bien **démarré**.
- Vérifiez que vous êtes sur le **même réseau local** que le serveur.
- Vérifiez que le pare-feu / routeur autorise les ports TCP **`47100`**, **`47200`** et **`47201`**.

### Plus de 30 minutes se sont écoulées avant le choix du code
Redémarrez simplement le conteneur pour ouvrir une nouvelle fenêtre de 30 minutes :
- **Unraid** : onglet **DOCKER** › icône `bivouac-dit` › **Restart**.
- **Synology** : **Container Manager** › **Projet** › `bivouac-dit` › **Action** › **Redémarrer**.
- **Linux / Mac** : `cd ~/bivouac && sudo docker compose restart` *(sans `sudo` sur Mac)*.

### Impossible d'écrire dans le dossier des rushes (permissions)
- **Synology / NAS** : vérifiez le droit **Lecture/écriture** du groupe local **`users`** (GID `100`).
- **Linux / Raspberry Pi** : `sudo chown 65532:100 /CHEMIN/VERS/VOS/RUSHES`.
- **Unraid** : choisissez un partage standard `/mnt/user/...` (utilisateur `99:100`).

### Mon disque USB n'apparaît pas
- **Unraid** : plugin **Unassigned Devices** installé + interrupteur **Automount** activé dans **MAIN**.
- **PC Linux avec bureau** : ouvrez votre session et vérifiez que le disque apparaît dans votre gestionnaire de fichiers.
- **Linux / Pi sans bureau** : débranchez le disque 3 secondes puis rebranchez-le. Vérifiez aussi `- /mnt/disks:/disks:rslave` dans `docker-compose.yml` et la règle `udev` (fait automatiquement par `install.sh`). Si le disque est en **ext4** : `sudo chown 65532:100 /mnt/disks/NOM-DU-DISQUE`.
- **Synology** : ajoutez `- /volumeUSB1/usbshare:/disks` dans le YAML puis redémarrez le projet.
- **Mac** : branchez le disque **avant** de démarrer le conteneur et déclarez-le dans `docker-compose.yml`.

### L'appli Mac ne trouve pas le serveur
- Vérifiez que le Mac est sur le même réseau local, sinon entrez l'IP du serveur dans **Avancé**.
- Vérifiez que les **deux premiers chiffres de version** concordent entre appli et serveur.

---

## Ancienne installation (avant la 0.19.34)

<details>
<summary><strong>Message : « Ancienne installation : le dossier de réglages ou un dossier monté vient d'une version d'avant »</strong></summary>

Les dossiers du conteneur ont été renommés en `0.19.34` (`/appdata`, `/main`, `/disks`, `/shares`). La base n'est pas reprise automatiquement ; **vos rushes ne changent pas**.

1. **Supprimez l'ancien conteneur** :
   - **Unraid** : **DOCKER** › `bivouac-dit` › **Stop**, puis **Remove**.
   - **Synology** : **Projet** › `bivouac-dit` › **Action** › **Arrêter**, puis **Supprimer**.
   - **Linux / Mac** : `docker compose down` dans l'ancien dossier.
2. **Refaites une installation neuve** (fiche de votre machine) :
   - **Unraid** : prenez un dossier **vide** pour **Données / Data**.
   - **Compose** : le nouveau fichier crée un volume neuf (`bivouac-appdata`) en laissant l'ancien (`bivouac-donnees`) de côté.
3. Choisissez un nouveau code admin et pointez vers votre dossier de rushes existant.

</details>
