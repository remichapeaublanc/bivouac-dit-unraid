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
- **Linux / Pi sans bureau** : débranchez le disque 3 secondes puis rebranchez-le. Vérifiez aussi `- /mnt/disks:/disks:rslave` dans `docker-compose.yml` et la règle `udev` (fait automatiquement par `install.sh`). Si le disque est en **ext4** : relancez la [commande d'installation](linux.md#1-installer-1-commande-guidée), choisissez **Reconfigurer l'installation**, puis répondez oui à **L'ouvrir ?**.
- **Synology** : ajoutez `- /volumeUSB1/usbshare:/disks/USB1` dans le YAML puis redémarrez le projet.
- **Mac** : déclarez le disque dans `docker-compose.yml` ([fiche Mac](mac-windows.md), **Disque externe supplémentaire**), branchez-le, puis redémarrez Docker Desktop.

### Le Raspberry Pi ne redémarre pas après une coupure de courant
Débranchez le disque USB, démarrez le Pi, puis rebranchez le disque.

### L'appli d'un poste ne trouve pas le serveur
- Serveur sur **Mac ou Windows** : c'est normal, entrez son adresse dans **Avancé** ([fiche Mac](mac-windows.md)).
- Vérifiez que le poste est sur le même réseau local, sinon entrez l'IP du serveur dans **Avancé**.
- Vérifiez que les **deux premiers chiffres de version** concordent entre appli et serveur.

## Revenir à la version précédente

Après le message **« La mise à jour des réglages et projets a échoué. »**, remettez la version d'avant. Vos rushes ne changent pas. Son numéro (ex. `0.22.2`) est sur la [page des versions](https://github.com/remichapeaublanc/bivouac-dit-unraid/releases).

- **Unraid** : **DOCKER** › icône `bivouac-dit` › **Edit**, champ **Repository** : remplacez `:latest` par `:NUMERO`, puis **Apply**.
- **Synology** : **Projet** › `bivouac-dit` › **Action** › **Arrêter**. Onglet **YAML** : à la ligne `image:`, remplacez `:latest` par `:NUMERO`, puis **Action** › **Créer**.
- **Linux, Raspberry Pi** : ouvrez le fichier, remplacez `:latest` par `:NUMERO` à la ligne `image:`, enregistrez (**Ctrl+O**, **Entrée**, **Ctrl+X**), puis relancez :

```bash
cd ~/bivouac && sudo nano docker-compose.yml
sudo docker compose pull && sudo docker compose up -d
```

- **Mac, Windows** : dans `docker-compose.yml`, remplacez `:latest` par `:NUMERO` à la ligne `image:`, puis `docker compose pull && docker compose up -d`.

Si la page dit ensuite « Ces réglages viennent d'une version plus récente. », remettez `:latest`.

---

## Ancienne installation (avant la 0.21.0)

<details>
<summary><strong>Message : « Cette installation vient d'une ancienne version d'essai. »</strong></summary>

La `0.21.0` repart d'une base vide. **Vos rushes ne changent pas** ; les copies déjà faites ne s'affichent plus à l'écran.

1. **Mettez l'ancienne base de côté** :
   - **Unraid** : **DOCKER** › `bivouac-dit` › **Stop**. Dans le dossier **Données / Data**, déplacez ailleurs `bivouac.db`, `bivouac.db-wal`, `bivouac.db-shm`, `INSTALLATION` et le dossier `backups` *(un fichier absent est normal)*. Puis **Start**.
   - **Linux, Raspberry Pi** : désinstallez en acceptant de supprimer les réglages ([fiche Linux](linux.md)), puis réinstallez.
   - **Synology, Mac, Windows** : arrêtez le conteneur. Dans `docker-compose.yml`, remplacez `bivouac-appdata` par `bivouac-appdata-2` **aux deux endroits**, puis relancez.
2. **Ouvrez la page web** : choisissez un nouveau code administrateur, puis le même dossier de rushes.
3. **Sur chaque poste** : installez la dernière application (**Réglages › Postes**), puis ajoutez de nouveau le poste.

Avant la `0.19.34`, les dossiers du conteneur avaient d'autres noms : supprimez l'ancien conteneur et refaites une installation neuve avec la fiche de votre machine.

</details>
