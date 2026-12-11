# Linux ou Raspberry Pi

[← Accueil](../README.md)

Compatible Debian, Ubuntu, Linux Mint, Raspberry Pi OS et la plupart des Linux 64 bits (Intel/AMD ou ARM).

## Prérequis

- Un accès terminal (`sudo`) et un **gros disque dédié aux rushes** (interne ou USB — jamais la carte SD ni le disque système).

## 1. Installer (1 commande guidée)

Collez dans le terminal et suivez les questions :

```bash
curl -fsSL https://raw.githubusercontent.com/remichapeaublanc/bivouac-dit-unraid/main/install.sh | sudo bash
```

*(Installe Docker si besoin, configure le dossier rushes, les droits et le montage USB, puis affiche l'adresse à ouvrir. Sur un PC Linux de bureau, l'assistant propose de limiter la règle USB au seul disque choisi pour ne pas gêner vos autres clés USB.)*

## 2. Premier démarrage

1. Ouvrez l'adresse affichée à la fin (ex. `http://192.168.1.42:47100` — sinon `hostname -I` pour la retrouver).
2. Dans les **30 minutes**, choisissez votre **code administrateur** (4 caractères min.) et notez-le *(passé 30 min : `cd ~/bivouac && sudo docker compose restart`)*.
3. Dans l'assistant, sélectionnez **`/main`** (disque interne) ou votre disque USB branché. C'est prêt.

👉 Suite : [**Installer l'appli sur les postes Mac**](appli-mac.md)

---

## Au quotidien

- **Mettre à jour** *(sauvegarde auto des réglages)* :

```bash
curl -fsSL https://raw.githubusercontent.com/remichapeaublanc/bivouac-dit-unraid/main/install.sh | sudo bash -s -- --update
```

- **Disque USB** : exFAT / FAT / NTFS fonctionnent dès le branchement. Pour un disque en **ext4**, la première fois uniquement :

```bash
sudo chown 65532:100 /mnt/disks/NOM-DU-DISQUE
```

- **Nouveau disque USB sur un PC personnel** : relancez la commande d'installation › **Reconfigurer**, puis indiquez tous vos disques.

<details>
<summary><strong>Désinstaller Bivouac-DIT (vos rushes ne sont pas touchés)</strong></summary>

1. Lancez la commande de désinstallation (supprime le conteneur et retire la règle USB pour rétablir le montage habituel du bureau) :

```bash
curl -fsSL https://raw.githubusercontent.com/remichapeaublanc/bivouac-dit-unraid/main/install.sh | sudo bash -s -- --uninstall
```

2. L'assistant vous demande si vous souhaitez aussi supprimer les réglages (`bivouac-appdata`) et l'image Docker. Vos rushes restent intacts.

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

4. **Montage auto USB** (optionnel) :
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
