# Installer Bivouac-DIT

Le serveur tourne dans un **conteneur** (un petit programme isolé, géré par Docker). Il a besoin d'Internet pour se télécharger.

Choisissez votre machine : [Unraid](#unraid) · [Synology](#synology) · [Mac](#mac) · [Linux ou Raspberry Pi](#linux-ou-raspberry-pi) · [Autre machine](#autre-machine).

Sur chaque machine, les portes sont toujours les mêmes : **47100** (page web), **47200** et **47201** (postes).

Les fichiers à télécharger sont dans `https://github.com/remichapeaublanc/bivouac-dit-unraid`.

## Au premier démarrage

1. Attendez une minute après le démarrage, puis ouvrez `http://ADRESSE-DE-LA-MACHINE:47100` dans un navigateur, dans les 30 minutes.
2. Choisissez votre **code administrateur** (4 caractères au moins). Notez-le : il ouvre l'accès à tout. Passé 30 minutes sans code, redémarrez le conteneur.
3. Le dossier des rushes se choisit ensuite, à l'écran du logiciel. Sur Synology, Linux, Pi, Mac et une autre machine, proposez `/main` : c'est le dossier des rushes écrit dans le fichier.

La page ne s'ouvre pas ? Vérifiez que le routeur ou le pare-feu ne bloque pas les portes 47100, 47200 et 47201 (au besoin, avec un administrateur réseau).

## Installation d'avant la 0.19.34

Les dossiers du conteneur ont changé de nom. Une installation plus ancienne ne démarre plus : elle affiche « Ancienne installation : le dossier de réglages ou un dossier monté vient d'une version d'avant. » La base n'est pas reprise.

1. Arrêtez et retirez l'ancien conteneur. Unraid : onglet **DOCKER**, cliquez l'icône de `bivouac-dit` › **Stop**, puis **Remove**. Synology : voir sa partie « Mettre à jour », étapes 1 et 2.
2. Refaites une installation neuve, partie de votre machine. Unraid : à l'étape « Réglages », prenez un dossier **neuf**.
3. Puis « Au premier démarrage ». Vos dossiers de rushes ne changent pas.

Avec le nouveau fichier Compose, l'ancienne base reste de côté dans l'ancien volume (`bivouac-donnees`) et une base neuve est créée dans un nouveau volume (`bivouac-appdata`).

## Unraid

**Installer**

Tout se fait dans la page web d'Unraid.

1. Onglet **APPS** : cherchez `Bivouac`, puis cliquez **Install** sur la fiche « bivouac-dit ».
2. Dans le formulaire :
   - **Rushes** : cliquez dans le champ et choisissez le dossier du stockage principal des rushes, sur un gros disque (un partage créé dans l'onglet **SHARES**, vide).
   - **Données / Data** : laissez la valeur proposée si ce dossier n'existe pas encore ; s'il existe (ancienne installation), il doit être vide.
3. Cliquez **Apply**. À la fin du téléchargement, cliquez **Done**.
4. Puis « Au premier démarrage ».

**Un disque externe qui se remonte seul** : onglet **MAIN**, partie **Unassigned Devices**. Sur la ligne du disque, cliquez l'icône d'engrenage (« Device Settings and Script »), puis activez l'interrupteur **Automount**. Le disque se remonte alors à chaque branchement et au démarrage d'Unraid.

**Si Bivouac n'apparaît pas dans APPS** : onglet **DOCKER**, à la main.

1. En bas de la page, cliquez **Add Container**.
2. En haut à droite, passez de **Basic View** à **Advanced View**.
3. Remplissez ces champs :
   - **Name** : `bivouac-dit`
   - **Repository** : `ghcr.io/remichapeaublanc/bivouac-dit:latest`
   - **WebUI** : `http://[IP]:[PORT:47100]/`
   - **Network Type** : choisissez **Host**.
   - **Extra Parameters** : copiez tout le texte ci-dessous, sans rien changer. Il règle la sécurité et prête les disques branchés et les partages réseau d'Unraid.
     `--user 99:100 --read-only --cap-drop=ALL --security-opt=no-new-privileges --stop-timeout=40 --restart=unless-stopped --log-driver=json-file --log-opt max-size=10m --log-opt max-file=3 --pids-limit=-1 -v /mnt/disks:/disks:rslave -v /mnt/remotes:/shares:rslave`
4. **Réglages** : en bas, cliquez **Add another Path, Port, Variable, Label or Device**. Dans la fenêtre :
   - **Config Type** : **Path**
   - **Name** : `Réglages`
   - **Container Path** : `/appdata`
   - **Host Path** : un dossier neuf, par exemple `/mnt/user/appdata/bivouac-dit`. S'il existe déjà (ancienne installation), il doit être vide.
   - **Access Mode** : **Read/Write**
   - Cliquez **Add**.
5. **Rushes** : cliquez de nouveau **Add another Path, Port, Variable, Label or Device** :
   - **Config Type** : **Path**
   - **Name** : `Rushes`
   - **Container Path** : `/main`
   - **Host Path** : le dossier du stockage principal des rushes, sur un gros disque, par exemple `/mnt/user/rushes` (un partage déjà créé dans l'onglet **SHARES**).
   - **Access Mode** : **Read/Write**
   - Cliquez **Add**.
6. Cliquez **Apply**. Une fenêtre montre le téléchargement ; à la fin, cliquez **Done**.
7. Puis « Au premier démarrage ».

**Mettre à jour**

Onglet **DOCKER**, en bas : **Check for Updates**. Sur la ligne `bivouac-dit` : **update ready**, puis **apply update**.

## Synology

**Installer**

1. **Créer le dossier des rushes** : **Panneau de configuration** › **Dossier partagé** › **Créer** › **Créer un dossier partagé**. Donnez-lui un nom (par exemple `rushes`) et choisissez comme **Emplacement** un gros volume. Ne choisissez pas un dossier partagé qui contient déjà des fichiers.
2. **Donner le droit d'écrire au serveur** : sélectionnez ce dossier › **Modifier** › onglet **Autorisations** › dans le menu déroulant, **Groupes locaux** › ligne **users** › cochez **Lecture/écriture** › **OK**. Le serveur Bivouac fait partie du groupe « users » : c'est ce droit qui lui permet d'écrire, et seulement dans ce dossier.
3. **Noter son chemin** : un dossier `X` sur « Volume 1 » a pour chemin `/volume1/X` (sur « Volume 2 » : `/volume2/X`).
4. Téléchargez `docker-compose.yml`.
5. **Container Manager** › **Projet** › **Créer**. **Nom du projet** : `bivouac-dit`. **Chemin** : un dossier pour le projet (par exemple un dossier `bivouac-dit` dans le dossier partagé `docker`). **Source** : chargez le fichier `docker-compose.yml`.
6. Dans le texte affiché, une seule ligne est à changer : la ligne `# - /CHEMIN/DU/DOSSIER:/main`, juste sous la phrase « Dossier des rushes ». Retirez le `#` et l'espace qui le suit, et remplacez `/CHEMIN/DU/DOSSIER` par le chemin noté à l'étape 3. Avant :
   `# - /CHEMIN/DU/DOSSIER:/main`
   Après :
   `- /volume1/rushes:/main`
7. Écran du portail Web (Web Station) : laissez décoché, puis **Suivant**. Puis terminez (le bouton peut s'appeler **Effectué** ou **Terminé**) : le projet démarre.
8. Puis « Au premier démarrage » : l'assistant propose « Rushes » (`/main`), déjà coché.

Le journal du serveur : **Container Manager** › **Conteneur** › `bivouac-dit` › **Action** › **Détails** › onglet **Journal**.

Un disque USB : ajoutez la ligne `- /volumeUSB1/usbshare:/disks` sous la ligne des rushes, avec le même retrait.

**Mettre à jour** (à confirmer sur Synology : essayé avec Docker Compose, pas encore avec les boutons de DSM)

1. Onglet **Image** › sélectionnez `ghcr.io/remichapeaublanc/bivouac-dit` › **Action** › **Mettre à jour** (ou cliquez **Mise à jour disponible**), puis confirmez.
2. **Projet** › `bivouac-dit` › **Action** › **Arrêter**, puis **Construire**, puis **Démarrer**.

## Mac

Cette partie sert au serveur. Pour l'appli du poste, voir plus bas.

**Installer**

1. Installez **Docker Desktop** (`docker.com/products/docker-desktop`), puis ouvrez-le. La baleine doit être dans la barre du haut.
2. Créez un dossier `bivouac` dans votre dossier personnel (Finder › Fichier › Nouveau dossier) et téléchargez-y `docker-compose-mac.yml` (page des fichiers, lien en haut de ce manuel › clic sur le fichier › bouton de téléchargement).
   **Dossier des rushes** : ouvrez le fichier avec TextEdit, retirez le `#` de la ligne `# - /CHEMIN/DU/DOSSIER:/main` (sous la phrase « Dossier des rushes ») et remplacez `/CHEMIN/DU/DOSSIER` par un dossier sur un disque externe, par exemple `/Volumes/MonDisque/rushes`. Pas le disque du Mac : il serait vite plein.
3. Ouvrez le Terminal (Cmd+Espace, tapez « Terminal », Entrée). Tapez `cd`, une espace, puis glissez le dossier dans la fenêtre. Entrée.
4. Collez cette ligne, puis Entrée : `docker compose -f docker-compose-mac.yml up -d`
5. Puis « Au premier démarrage », avec `localhost` comme adresse.

Redémarrer : dans le Terminal (même endroit qu'à l'étape 3), collez `docker compose -f docker-compose-mac.yml restart`, puis Entrée.

Un disque externe : ajoutez la ligne `- /Volumes/NOM-DU-DISQUE:/disks` sous la ligne des rushes, avec le même retrait. Branchez le disque avant le démarrage.

**Mettre à jour**

Dans le Terminal, au même endroit que l'installation (étape 3). Collez chaque ligne, puis Entrée.

1. Arrêtez le serveur :
   `docker compose -f docker-compose-mac.yml stop`
2. Copiez vos réglages et votre base dans un dossier daté de votre dossier personnel (Internet nécessaire la première fois) :
   `D=~/bivouac-copie-$(date +%F); mkdir -p "$D" && docker run --rm --volume bivouac-dit_bivouac-appdata:/appdata:ro --volume "$D":/out alpine cp -a /appdata /out`
3. Téléchargez la nouvelle version :
   `docker compose -f docker-compose-mac.yml pull`
4. Redémarrez :
   `docker compose -f docker-compose-mac.yml up -d`

## Linux ou Raspberry Pi

Si Docker manque : `sudo apt install docker.io docker-compose` (Debian 13, Raspberry Pi OS récent) ou `sudo apt install docker.io docker-compose-v2` (Ubuntu). Debian 12 ou un autre Linux : `curl -fsSL https://get.docker.com | sudo sh` (le script d'installation officiel de Docker). Vérifiez ensuite que `sudo docker compose version` affiche un numéro.

**Installer**

1. Créez un dossier (par exemple `bivouac` dans votre dossier personnel) et téléchargez-y `docker-compose.yml`. Sans écran, en terminal seulement : `mkdir -p ~/bivouac && cd ~/bivouac && curl -fLO https://raw.githubusercontent.com/remichapeaublanc/bivouac-dit-unraid/main/docker-compose.yml`, puis ouvrez le fichier avec `nano docker-compose.yml` (pour enregistrer et sortir : Ctrl+O, Entrée, Ctrl+X).
   **Dossier des rushes** : dans le fichier, retirez le `#` de la ligne `# - /CHEMIN/DU/DOSSIER:/main` (sous la phrase « Dossier des rushes ») et remplacez `/CHEMIN/DU/DOSSIER` par un dossier sur un gros disque interne, par exemple `/mnt/disque/rushes` (un disque externe : voir plus bas). Pas la carte SD ni le disque du système : ils seraient vite pleins.
   **Rushes sur un disque externe** : ne remplissez pas la ligne `/main`. Ajoutez la ligne `- /mnt/disks:/disks:rslave` sous la ligne des rushes, avec le même retrait, puis choisissez le disque dans l'assistant (« Au premier démarrage »).
2. Ouvrez un terminal dans ce dossier (sur le Pi ou en SSH : `cd ~/bivouac`, en adaptant le nom du dossier).
3. **Une seule fois**, collez cette ligne puis Entrée. Elle monte les disques USB dans `/mnt/disks/` (nom = étiquette du disque), au branchement et au démarrage de la machine, sans toucher au disque du système :
   `sudo mkdir -p /mnt/disks && sudo curl -fL -o /etc/udev/rules.d/99-bivouac-disques.rules https://raw.githubusercontent.com/remichapeaublanc/bivouac-dit-unraid/main/99-bivouac-disques.rules && sudo udevadm control --reload && sudo udevadm trigger --action=add --subsystem-match=block`
4. Donnez le dossier des rushes au serveur Bivouac (il pourra ainsi y écrire) : `sudo chown 65532:100 /mnt/disque/rushes`, en adaptant le chemin.
   Disque externe en ext4 : branchez-le d'abord, puis `sudo chown 65532:100 /mnt/disks/NOM-DU-DISQUE` (le nom est l'étiquette du disque).
5. Collez cette ligne, puis Entrée : `sudo docker compose up -d`
6. Puis « Au premier démarrage ».

**Mettre à jour**

Dans le terminal ouvert dans le dossier de l'installation. Collez chaque ligne, puis Entrée.

1. Arrêtez le serveur :
   `sudo docker compose stop`
2. Copiez vos réglages et votre base dans un dossier daté de votre dossier personnel (Internet nécessaire la première fois) :
   `D=~/bivouac-copie-$(date +%F); mkdir -p "$D" && sudo docker run --rm --volume bivouac-dit_bivouac-appdata:/appdata:ro --volume "$D":/out alpine cp -a /appdata /out`
3. Téléchargez la nouvelle version :
   `sudo docker compose pull`
4. Redémarrez :
   `sudo docker compose up -d`

## Autre machine

Pour une machine qui n'a pas sa partie dans ce manuel (autre NAS, PC sous Windows, serveur maison…). Cette partie n'a pas encore été essayée.

- **Sans interface graphique** (terminal seulement) : suivez la partie [Linux ou Raspberry Pi](#linux-ou-raspberry-pi).
- **Machine virtuelle** (sur une box, un NAS…) : branchez le disque des rushes sur l'appareil, puis donnez son port USB à la machine virtuelle dans ses réglages, avant de la démarrer. L'appareil lui-même ne voit alors plus ce disque.

**Ce qu'il faut**

- Docker avec **Compose** (souvent appelé « Projet », « Stack » ou « Application » dans l'interface de la machine).
- Un processeur 64 bits, Intel/AMD ou ARM.
- Un gros disque pour les rushes, qui n'est pas le disque du système.

**Quel fichier**

| Votre machine | Fichier |
|---|---|
| NAS ou machine Linux | `docker-compose.yml` |
| Windows ou Mac avec Docker Desktop | `docker-compose-mac.yml` |

**Installer**

1. Créez le dossier des rushes sur le gros disque, vide.
2. Donnez-lui le droit d'écriture pour le groupe **users** (le serveur Bivouac en fait partie), comme sur Synology. Si l'interface ne propose pas ce groupe : le serveur écrit sous le numéro d'utilisateur 65532, groupe 100.
3. Dans l'écran de la machine qui crée un projet Compose, chargez le fichier choisi.
4. Une seule ligne est à changer : retirez le `#` de la ligne `# - /CHEMIN/DU/DOSSIER:/main` et remplacez `/CHEMIN/DU/DOSSIER` par le chemin du dossier des rushes, tel que la machine l'écrit (elle l'affiche dans ses réglages de dossiers).
5. Démarrez le projet, puis « Au premier démarrage ».

**Mettre à jour**

Dans l'écran de la machine, retéléchargez l'image `ghcr.io/remichapeaublanc/bivouac-dit:latest`, puis relancez le projet. Les réglages et les rushes sont gardés.

## L'appli du poste Mac

1. Copiez `Bivouac-DIT-NUMERO.dmg` sur chaque Mac, avec une clé USB.
2. Ouvrez-le. Glissez « Bivouac-DIT » dans « Applications ».
3. Ouvrez l'appli. Elle trouve le serveur seule. Sinon, tapez son adresse dans « Avancé ».
4. L'appli et le serveur doivent avoir les **deux mêmes premiers chiffres** de version.
