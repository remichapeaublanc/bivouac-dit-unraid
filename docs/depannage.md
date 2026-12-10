# Dépannage & Migration

[← Retour à l'accueil](../README.md)

---

## Les 5 problèmes les plus fréquents

### 1. La page `http://IP:47100` ne s'ouvre pas

- **Attendez 1 minute** après le premier lancement (le serveur initialise sa base).
- **Vérifiez que le conteneur tourne** :
  - Unraid : onglet **DOCKER** › l'icône `bivouac-dit` doit afficher *started* (flèche verte).
  - Linux / Mac : `sudo docker ps` (ou `docker ps` sur Mac) doit lister `bivouac-dit`.
  - Synology : **Container Manager** › **Conteneur** › `bivouac-dit` doit être en vert.
- **Vérifiez l'adresse IP** : vous devez être sur le **même réseau local** que le serveur (pas sur un Wi-Fi invité).
- **Vérifiez le pare-feu / routeur** : les ports TCP **`47100`** (page web), **`47200`** et **`47201`** (postes Mac) doivent être autorisés sur le réseau local.

### 2. Plus de 30 minutes se sont écoulées avant de choisir le code administrateur

Par sécurité, le choix initial du code se verrouille 30 minutes après le premier démarrage. Il suffit de **redémarrer le conteneur** pour relancer une fenêtre de 30 minutes :

- **Unraid** : onglet **DOCKER** › clic sur `bivouac-dit` › **Restart**.
- **Synology** : **Container Manager** › **Projet** › `bivouac-dit` › **Action** › **Redémarrer**.
- **Linux / Raspberry Pi** :
  ```bash
  cd ~/bivouac && sudo docker compose restart
  ```
- **Mac / Windows** :
  ```bash
  cd ~/bivouac && docker compose restart
  ```

### 3. Erreur de permission / impossible d'écrire dans le dossier des rushes

Le conteneur tourne sans droits administrateur (par sécurité) :

- **Synology / NAS** : vérifiez que le dossier partagé des rushes donne bien **Lecture/écriture** au groupe local **`users`** (GID `100`).
- **Linux / Raspberry Pi** : donnez le dossier à l'utilisateur du conteneur (`65532:100`) :
  ```bash
  sudo chown 65532:100 /CHEMIN/VERS/VOS/RUSHES
  ```
- **Unraid** : utilisez un partage standard dans `/mnt/user/...` (le conteneur tourne sous `99:100`, qui est l'utilisateur standard `nobody:users` d'Unraid).

### 4. Mon disque dur USB externe n'apparaît pas

- **Unraid** : installez le plugin **Unassigned Devices** (onglet **APPS**), puis dans **MAIN › Unassigned Devices**, activez **Automount** sur la ligne du disque.
- **Linux / Raspberry Pi** : assurez-vous d'avoir installé la règle USB (`install.sh` le fait automatiquement) et que la ligne `- /mnt/disks:/disks:rslave` est présente dans `docker-compose.yml`. Si le disque est en **ext4**, lancez `sudo chown 65532:100 /mnt/disks/NOM-DU-DISQUE`.
- **Synology** : ajoutez `- /volumeUSB1/usbshare:/disks` dans le YAML du projet puis redémarrez le projet.
- **Mac** : le disque doit être branché **avant** de démarrer le conteneur, et ajouté dans `docker-compose.yml` (`- /Volumes/NOM-DU-DISQUE:/disks`).

### 5. L'application Mac ne trouve pas le serveur

- Vérifiez que le Mac et le serveur sont sur le **même réseau local** (même routeur / switch).
- Dans l'application Mac, cliquez **Avancé** et tapez directement l'adresse IP du serveur (ex. `192.168.1.20`).
- Vérifiez que les **deux premiers chiffres de version** sont identiques entre le serveur et l'appli Mac.

---

## Mettre à niveau une ancienne installation (avant la 0.19.34)

<details>
<summary><strong>Message : « Ancienne installation : le dossier de réglages ou un dossier monté vient d'une version d'avant »</strong></summary>

Depuis la version `0.19.34`, les dossiers internes du conteneur ont été renommés (`/appdata`, `/main`, `/disks`, `/shares`). Une installation plus ancienne ne peut pas démarrer telle quelle et la base de données n'est pas reprise automatiquement. **Vos rushes ne sont pas touchés.**

1. **Arrêtez et supprimez l'ancien conteneur** :
   - **Unraid** : onglet **DOCKER** › clic sur `bivouac-dit` › **Stop**, puis **Remove**.
   - **Synology** : **Container Manager** › **Projet** › `bivouac-dit` › **Action** › **Arrêter**, puis supprimez le projet.
   - **Linux / Mac** : `docker compose down` dans votre ancien dossier.
2. **Refaites une installation neuve** en suivant la fiche de votre machine :
   - **Unraid** : choisissez un dossier **neuf et vide** pour **Données / Data** (ou videz `/mnt/user/appdata/bivouac-dit`).
   - **Docker Compose** : le nouveau fichier crée automatiquement un nouveau volume propre (`bivouac-appdata`) tout en laissant l'ancien (`bivouac-donnees`) de côté.
3. **Choisissez votre nouveau code administrateur** dans les 30 minutes et pointez vers votre dossier de rushes existant.

</details>
