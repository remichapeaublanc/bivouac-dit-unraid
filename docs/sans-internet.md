# Installer le serveur sans Internet

Tout tient sur une clé USB, préparée avant de partir.

## Prérequis

- Une clé USB en **exFAT**, avec 2 Go libres.
- Une machine serveur où **Docker est déjà installé** : Unraid l'a d'origine ; sur Synology, installez **Container Manager** ; sur Mac et Windows, **Docker Desktop** ; sur Linux, **Docker** et **Docker Compose**.

## 1. Préparer la clé (avec Internet)

1. Téléchargez [Bivouac-DIT-cle-usb.zip](https://github.com/remichapeaublanc/bivouac-dit-unraid/releases/latest/download/Bivouac-DIT-cle-usb.zip).
2. Décompressez-le, puis copiez le dossier `Bivouac-DIT-cle-usb` sur la clé.

Cette page est aussi sur la clé : `LISEZ-MOI.txt`.

## 2. Installer (sans Internet)

### Linux ou Raspberry Pi

1. Ouvrez le dossier `Bivouac-DIT-cle-usb` de la clé, puis clic droit › **Ouvrir dans un terminal**.
2. Collez, puis répondez aux questions :

```bash
sudo bash install.sh
```

Sans bureau, branchez la clé et remplacez `NOM-DE-LA-CLE` par son nom :

```bash
sudo mkdir -p /mnt/cle
sudo mount /dev/disk/by-label/NOM-DE-LA-CLE /mnt/cle
sudo bash /mnt/cle/Bivouac-DIT-cle-usb/install.sh
```

### Mac

1. Lancez Docker Desktop, ouvrez le **Terminal** et collez (remplacez `NOM-DE-LA-CLE`) :

```bash
cd "/Volumes/NOM-DE-LA-CLE/Bivouac-DIT-cle-usb"
docker load --input bivouac-dit-$(docker version --format '{{.Server.Arch}}').tar
mkdir -p ~/bivouac && cp docker-compose-mac.yml ~/bivouac/docker-compose.yml
cd ~/bivouac && nano docker-compose.yml
```

2. Remplacez la ligne `# - /CHEMIN/DU/DOSSIER:/main` par votre dossier, par exemple `- /Volumes/MonDisque/rushes:/main`, sans changer le décalage à gauche. Enregistrez : **Ctrl+O**, **Entrée**, **Ctrl+X**.
3. Démarrez :

```bash
docker compose up -d
```

Si macOS demande l'accès aux volumes amovibles pour Docker, cliquez **Autoriser**.

### Windows

1. Créez un dossier `bivouac` dans votre dossier personnel et copiez-y `docker-compose-mac.yml` de la clé, renommé `docker-compose.yml`.
2. Ouvrez-le avec le **Bloc-notes** et remplacez la ligne `# - /CHEMIN/DU/DOSSIER:/main` par votre dossier, par exemple `- D:/rushes:/main`, sans changer le décalage à gauche.
3. Dans le dossier de la clé, clic droit › **Ouvrir dans le Terminal**, puis collez :

```powershell
docker load --input bivouac-dit-amd64.tar
cd ~/bivouac
docker compose up -d
```

### Synology

1. **Container Manager** › **Image** › **Action** › **Importer** › **Ajouter à partir d'un fichier** : choisissez `bivouac-dit-amd64.tar` (NAS à processeur ARM : `bivouac-dit-arm64.tar`).
2. Créez le dossier des rushes, puis le projet, comme avec Internet, avec le fichier `docker-compose.yml` **de la clé** :
   - **Panneau de configuration** › **Dossier partagé** › **Créer** : un dossier neuf (ex. `rushes`), avec **Lecture/écriture** pour le groupe local **`users`**.
   - **Container Manager** › **Projet** › **Créer** : nom `bivouac-dit`, un dossier vide, et le fichier de la clé.
   - Remplacez la ligne `# - /CHEMIN/DU/DOSSIER:/main` par `- /volume1/rushes:/main`, sans changer le décalage à gauche.

### Unraid

1. Depuis votre ordinateur, copiez le dossier `Bivouac-DIT-cle-usb` dans un partage d'Unraid.
2. Cliquez l'icône terminal **`>_`** en haut à droite d'Unraid et collez (remplacez `PARTAGE`) :

```bash
cd /mnt/user/PARTAGE/Bivouac-DIT-cle-usb
docker load --input bivouac-dit-amd64.tar
cp bivouac-dit.xml /boot/config/plugins/dockerMan/templates-user/my-bivouac-dit.xml
```

3. Onglet **DOCKER** › **Add Container** › menu **Template** : choisissez **`bivouac-dit`**. Renseignez **Rushes**, puis **Apply** › **Done**.

## 3. Premier démarrage

1. Ouvrez `http://ADRESSE-DU-SERVEUR:47100` (sur le Mac serveur : `http://localhost:47100`).
2. Dans les **30 minutes**, choisissez votre **code administrateur** (4 caractères min.), notez-le, tapez **Votre nom**, puis **Continuer**.
3. Tapez le **Nom** du projet, choisissez le **Fuseau horaire**, cochez **Rushes**, puis cliquez **Créer**.
4. Cliquez **Terminer** : c'est prêt.

## 4. Installer les postes

- **Mac, Android** : sur le poste, ouvrez la page web du serveur, puis **Réglages › Postes** › **Télécharger l'application**. L'appli Windows n'est pas encore vérifiée.
- **Serveur sur Mac ou Windows** : dans l'appli, cliquez **Avancé** et entrez l'adresse du serveur (sur le même ordinateur : `127.0.0.1`).
- **Linux** : ouvrez `Bivouac-DIT-Linux-amd64.deb` sur la clé (PC ARM : `Bivouac-DIT-Linux-arm64.deb`).

Puis, sur chaque poste : lancez **Bivouac-DIT**, cliquez votre serveur, tapez le **Code** (DIT ou administrateur) et le **Nom du poste**, puis **Ajouter ce poste**.

## Mettre à jour sans Internet

Refaites la clé avec la nouvelle version, puis :

- **Linux, Raspberry Pi** : `sudo bash install.sh --update` depuis le dossier de la clé.
- **Mac, Windows** : la commande `docker load` ci-dessus, puis `cd ~/bivouac && docker compose up -d`.
- **Synology** : **Projet** › `bivouac-dit` › **Action** › **Arrêter**, importez l'image, puis **Action** › **Créer**.
- **Unraid** : la commande `docker load` ci-dessus, puis **DOCKER** › icône `bivouac-dit` › **Edit** › **Apply**.

Vos réglages et vos rushes sont conservés.
