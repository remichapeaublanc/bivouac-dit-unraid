# Installer Bivouac-DIT sur Linux ou Raspberry Pi

[← Retour à l'accueil](../README.md)

Fonctionne sur Raspberry Pi OS, Debian, Ubuntu et la quasi-totalité des systèmes Linux 64 bits (Intel/AMD ou ARM).

## Avant de commencer

- Un accès au terminal de la machine (directement ou en SSH) avec droits administrateur (`sudo`).
- Une connexion Internet pour le téléchargement initial.
- Un **gros disque dédié aux rushes** (disque interne ou disque dur externe USB).

> [!WARNING]
> Ne stockez jamais les rushes sur la carte SD d'un Raspberry Pi ni sur le disque système : ils seraient saturés en quelques minutes de tournage.

---

## 1. Lancer l'assistant d'installation (1 commande)

Ouvrez un terminal sur votre machine, copiez et collez cette commande, puis appuyez sur **Entrée** :

```bash
curl -fsSL https://raw.githubusercontent.com/remichapeaublanc/bivouac-dit-unraid/parcours-debutant/install.sh | sudo bash
```

L'assistant s'occupe de tout automatiquement :
1. Il installe **Docker** s'il n'est pas encore présent.
2. Il vous demande où stocker vos rushes (**dossier sur un disque interne** ou **disque externe USB**).
3. Il configure les droits d'écriture et la détection automatique des disques USB (dans `/mnt/disks`).
4. Il démarre Bivouac-DIT et affiche l'adresse exacte à ouvrir dans votre navigateur.

---

## 2. Premier démarrage (dans les 30 minutes)

1. Ouvrez l'adresse affichée à la fin de l'assistant dans votre navigateur (de la forme `http://192.168.X.X:47100`).
   - *Besoin de retrouver l'adresse plus tard ?* Tapez `hostname -I` dans le terminal : le premier numéro affiché est l'adresse de la machine.

> [!IMPORTANT]
> **Vous avez 30 minutes** après le démarrage pour choisir votre **code administrateur** (4 caractères minimum). Notez-le précieusement.
> Passé 30 minutes, redémarrez le serveur avec : `cd ~/bivouac && sudo docker compose restart`.

2. **Vérification** : vous arrivez sur l'écran de choix du code, puis l'assistant vous demande de confirmer le dossier des rushes :
   - Si vous avez choisi un disque interne : sélectionnez **`/main`**.
   - Si vous avez choisi un disque USB externe : branchez-le et sélectionnez-le dans la liste.

---

## Étape suivante

👉 [**Installer l'application Bivouac-DIT sur les postes Mac**](appli-mac.md)

---

## Au quotidien

### Brancher un disque USB externe

- **Disques exFAT, FAT ou NTFS** (les plus courants sur tournage) : branchez simplement le disque, il apparaît tout seul dans Bivouac-DIT.
- **Disque formaté en ext4 (Linux)** : la première fois uniquement, donnez-lui le droit d'écriture après l'avoir branché (remplacez `NOM-DU-DISQUE` par l'étiquette du disque) :

```bash
sudo chown 65532:100 /mnt/disks/NOM-DU-DISQUE
```

### Mettre à jour Bivouac-DIT

Cette commande sauvegarde automatiquement vos réglages, télécharge la dernière version et redémarre le serveur :

```bash
curl -fsSL https://raw.githubusercontent.com/remichapeaublanc/bivouac-dit-unraid/parcours-debutant/install.sh | sudo bash -s -- --update
```

---

## Installation manuelle (sans script)

<details>
<summary><strong>Vous préférez exécuter chaque étape vous-même sans script ?</strong></summary>

#### 1. Installer Docker (si absent)

```bash
curl -fsSL https://get.docker.com | sudo sh
```

Vérifiez que `sudo docker compose version` affiche bien un numéro de version.

#### 2. Télécharger la configuration

```bash
mkdir -p ~/bivouac && cd ~/bivouac
curl -fsSLO https://raw.githubusercontent.com/remichapeaublanc/bivouac-dit-unraid/parcours-debutant/docker-compose.yml
```

#### 3. Choisir le stockage dans `docker-compose.yml`

Ouvrez le fichier :

```bash
nano docker-compose.yml
```

- **Rushes sur un disque interne** : retirez le `# ` devant `# - /CHEMIN/DU/DOSSIER:/main` et mettez votre chemin (ex. `- /mnt/disque/rushes:/main`).
- **Disques externes USB** (pour les rushes principaux et/ou les copies) : retirez aussi le `# ` devant `# - /mnt/disks:/disks:rslave`.

Enregistrez et quittez : **Ctrl+O**, **Entrée**, puis **Ctrl+X**.

#### 4. Activer le montage automatique des disques USB (optionnel mais recommandé)

```bash
sudo mkdir -p /mnt/disks
sudo curl -fsSL -o /etc/udev/rules.d/99-bivouac-disques.rules https://raw.githubusercontent.com/remichapeaublanc/bivouac-dit-unraid/parcours-debutant/99-bivouac-disques.rules
sudo udevadm control --reload
sudo udevadm trigger --action=add --subsystem-match=block
```

#### 5. Donner le droit d'écriture au dossier des rushes (si disque interne)

Adaptez le chemin à votre dossier :

```bash
sudo mkdir -p /mnt/disque/rushes
sudo chown 65532:100 /mnt/disque/rushes
```

#### 6. Démarrer le serveur

```bash
sudo docker compose up -d
```

Ouvrez ensuite `http://ADRESSE-DE-LA-MACHINE:47100` (trouvez l'adresse avec `hostname -I`).

#### Mise à jour manuelle

Dans le dossier `~/bivouac` :

```bash
sudo docker compose stop
D=~/bivouac-sauvegarde-$(date +%F) && mkdir -p "$D" && sudo docker run --rm --volume bivouac-dit_bivouac-appdata:/appdata:ro --volume "$D":/out alpine cp -a /appdata /out
sudo docker compose pull
sudo docker compose up -d
```

</details>

---

Un problème ? Consultez le [**Guide de dépannage & Migration**](depannage.md).
