# Linux ou Raspberry Pi

[← Accueil](../README.md)

Compatible Debian, Ubuntu, Linux Mint, Raspberry Pi OS et la plupart des Linux 64 bits (Intel/AMD ou ARM).

## Prérequis

- Au moins **500 Mo de mémoire vive (RAM) libres** pour Bivouac-DIT, **1 Go ou plus** conseillé.
- Un accès terminal (`sudo`) et un **gros disque dédié aux rushes** (interne ou USB — jamais la carte SD ni le disque système).

## 1. Installer (1 commande guidée)

Collez dans le terminal et suivez les questions :

```bash
curl -fsSL https://raw.githubusercontent.com/remichapeaublanc/bivouac-dit-unraid/main/install.sh | sudo bash
```

*(Installe Docker si besoin, configure le dossier rushes, les droits et le montage USB, puis affiche l'adresse à ouvrir. Sur un PC avec bureau, vos disques USB restent à vous : vous les voyez, les utilisez et les éjectez comme avant.)*

## 2. Premier démarrage

1. Ouvrez l'adresse affichée à la fin (ex. `http://192.168.1.42:47100` — sinon `hostname -I` pour la retrouver).
2. Dans les **30 minutes**, choisissez votre **code administrateur** (4 caractères min.), notez-le, tapez **Votre nom**, puis **Continuer** *(passé 30 min : `cd ~/bivouac && sudo docker compose restart`)*.
3. Tapez le **Nom** du projet, choisissez le **Fuseau horaire**, cochez **Rushes** (disque interne) ou votre disque USB, puis cliquez **Créer**.
4. Cliquez **Terminer** : c'est prêt.

👉 Suite : [**installer l'appli sur les postes Mac, Linux ou Android**](../README.md#choisissez-votre-poste)

---

## Au quotidien

- **Mettre à jour** *(sauvegarde auto des réglages)* :

```bash
curl -fsSL https://raw.githubusercontent.com/remichapeaublanc/bivouac-dit-unraid/main/install.sh | sudo bash -s -- --update
```

- **Disque USB** : exFAT / FAT / NTFS fonctionnent dès le branchement. Pour un disque en **ext4** branché après l'installation, relancez la [commande d'installation](#1-installer-1-commande-guidée), choisissez **Reconfigurer l'installation**, puis répondez oui à **L'ouvrir ?** (vos fichiers ne sont pas touchés).

- **PC avec bureau, après un redémarrage** : ouvrez votre session, vos disques USB reviennent à ce moment-là.

<details>
<summary><strong>Ajouter un partage réseau</strong></summary>

1. Relancez la commande d'installation et choisissez **Ajouter un partage réseau** :

```bash
curl -fsSL https://raw.githubusercontent.com/remichapeaublanc/bivouac-dit-unraid/main/install.sh | sudo bash
```

2. Donnez l'adresse (ex. `//192.168.1.20/rushes`), l'utilisateur et le mot de passe. Le partage se rebranchera seul à chaque démarrage.
3. Dans Bivouac, **Ajouter un stockage** le propose comme **Partage réseau**.

</details>

<details>
<summary><strong>Désinstaller Bivouac-DIT (vos rushes ne sont pas touchés)</strong></summary>

1. Lancez la commande de désinstallation (supprime le conteneur ; vos disques USB restent utilisables comme avant) :

```bash
curl -fsSL https://raw.githubusercontent.com/remichapeaublanc/bivouac-dit-unraid/main/install.sh | sudo bash -s -- --uninstall
```

2. L'assistant vous demande si vous souhaitez aussi supprimer les réglages (`bivouac-appdata`) et l'image Docker. Vos rushes restent intacts.
3. Docker reste installé. Si aucun autre logiciel ne s'en sert, vous pouvez le retirer (Ubuntu, Linux Mint, Debian, Raspberry Pi OS) :

```bash
sudo apt-get purge docker-ce docker-ce-cli docker-ce-rootless-extras containerd.io docker-buildx-plugin docker-compose-plugin
```

</details>

## Sans script

<details>
<summary><strong>Installation manuelle étape par étape</strong></summary>

1. **Docker** (si absent) :
```bash
curl -fsSL https://get.docker.com | sudo sh
```

2. **Télécharger** :
```bash
mkdir -p ~/bivouac && cd ~/bivouac
curl -fsSLO https://raw.githubusercontent.com/remichapeaublanc/bivouac-dit-unraid/main/docker-compose.yml
```

3. **Configurer** (`nano docker-compose.yml`, enregistrer : `Ctrl+O`, Entrée, `Ctrl+X`) :
   - Disque interne : décommentez `# - /CHEMIN/DU/DOSSIER:/main` et mettez votre chemin.
   - Disques USB : décommentez `# - /mnt/disks:/disks:rslave`.

4. **Montage auto USB** (machine sans bureau ; avec un bureau, préférez le script, qui laisse vos disques au bureau) :
```bash
sudo mkdir -p /mnt/disks
sudo curl -fsSL -o /etc/udev/rules.d/99-bivouac-disques.rules https://raw.githubusercontent.com/remichapeaublanc/bivouac-dit-unraid/main/99-bivouac-disques.rules
sudo udevadm control --reload && sudo udevadm trigger --action=add --subsystem-match=block
```

5. **Droits & démarrage** (adaptez le chemin si disque interne) :
```bash
sudo mkdir -p /mnt/disque/rushes && sudo chown 65532:100 /mnt/disque/rushes
sudo docker compose up -d
```

6. **Mise à jour manuelle** (dans `~/bivouac`) :
```bash
sudo docker compose stop
D=~/bivouac-sauvegarde-$(date +%F) && mkdir -p "$D" && sudo docker run --rm --volume bivouac-dit_bivouac-appdata:/appdata:ro --volume "$D":/out alpine cp -a /appdata /out
sudo docker compose pull && sudo docker compose up -d
```

</details>

Un souci ? → [Dépannage](depannage.md)
