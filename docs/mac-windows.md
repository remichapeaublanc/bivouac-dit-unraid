# Mac ou Windows (serveur)

[← Accueil](../README.md)

*Cette fiche installe le **serveur** (pour tester ou un petit tournage). Pour l'appli des postes Mac, voir [appli-mac.md](appli-mac.md).*

## Prérequis

- Au moins **500 Mo de mémoire vive (RAM) libres** pour Bivouac-DIT, **1 Go ou plus** conseillé.
- [**Docker Desktop**](https://www.docker.com/products/docker-desktop/) installé et lancé (icône baleine active).
- Un dossier vide `rushes` sur un **disque externe** (jamais le disque interne de l'ordinateur).

## Installation sur Mac

1. Ouvrez le **Terminal** (`Cmd+Espace` › `Terminal` › Entrée) et collez :

```bash
mkdir -p ~/bivouac && cd ~/bivouac
curl -fsSL -o docker-compose.yml https://raw.githubusercontent.com/remichapeaublanc/bivouac-dit-unraid/main/docker-compose-mac.yml
```

2. Ouvrez le fichier (`nano docker-compose.yml` — n'utilisez **pas** TextEdit) :
   - Remplacez `# - /CHEMIN/DU/DOSSIER:/main` par votre dossier externe, par exemple :

```yaml
      - /Volumes/MonDisque/rushes:/main
```

   - Enregistrez : **Ctrl+O**, **Entrée**, **Ctrl+X**.

3. Démarrez :

```bash
docker compose up -d
```

Si macOS demande l'accès aux volumes amovibles pour Docker, cliquez **Autoriser**.

## Installation sur Windows

<details>
<summary><strong>Étapes pour Windows (Docker Desktop)</strong></summary>

1. Créez un dossier `bivouac` (ex. `C:\Users\VotreNom\bivouac`).
2. Téléchargez [**docker-compose-mac.yml**](https://raw.githubusercontent.com/remichapeaublanc/bivouac-dit-unraid/main/docker-compose-mac.yml) *(clic droit › Enregistrer sous)* dans ce dossier en le renommant **`docker-compose.yml`**.
3. Ouvrez-le avec le **Bloc-notes**, remplacez `# - /CHEMIN/DU/DOSSIER:/main` par votre dossier externe (avec des `/`, ex. `- D:/rushes:/main`) et enregistrez.
4. Clic droit dans le dossier › **Ouvrir dans le Terminal** (PowerShell) :

```powershell
docker compose up -d
```

</details>

## Premier démarrage

1. Ouvrez **`http://localhost:47100`**.
2. Dans les **30 minutes**, choisissez votre **code administrateur** (4 caractères min.), notez-le, tapez **Votre nom**, puis **Continuer** *(passé 30 min : `cd ~/bivouac && docker compose restart`)*.
3. Tapez le **Nom** du projet, choisissez le **Fuseau horaire**, cochez **Rushes**, puis cliquez **Créer**.
4. Cliquez **Terminer** : c'est prêt.

👉 Suite : [**installer l'appli sur les postes Mac, Linux ou Android**](../README.md#choisissez-votre-poste)

L'appli des postes ne trouve pas seule ce serveur : cliquez **Avancé** et entrez son adresse. Sur le même ordinateur : `127.0.0.1`. Sur un autre poste : l'adresse IP de l'ordinateur serveur (Mac : **Réglages Système › Réseau**).

---

## Au quotidien

<details>
<summary><strong>Disque externe supplémentaire (Mac)</strong></summary>

Branchez le disque, ajoutez cette ligne dans `~/bivouac/docker-compose.yml` sous celle des rushes (6 espaces, une ligne par disque) puis relancez `docker compose up -d`. Écrivez le nom du disque aux **deux** endroits :

```yaml
      - /Volumes/NOM-DU-DISQUE:/disks/NOM-DU-DISQUE
```

Si le nom contient une espace, mettez la ligne entre guillemets : `- "/Volumes/MON DISQUE:/disks/MON DISQUE"`.

</details>

<details>
<summary><strong>Disque débranché puis rebranché</strong></summary>

Branchez tous les disques, puis redémarrez Docker Desktop : icône baleine › **Restart**. Faites de même si le serveur ne démarre pas après l'allumage de l'ordinateur.

</details>

<details>
<summary><strong>Mettre à jour</strong></summary>

Dans le dossier `bivouac` :

```bash
docker compose stop && docker compose pull && docker compose up -d
```

*(Optionnel — sauvegarder `/appdata` avant sur Mac :)*
```bash
D=~/bivouac-sauvegarde-$(date +%F) && mkdir -p "$D" && docker run --rm --volume bivouac-dit_bivouac-appdata:/appdata:ro --volume "$D":/out alpine cp -a /appdata /out
```

</details>

<details>
<summary><strong>Désinstaller Bivouac-DIT (vos rushes ne sont pas touchés)</strong></summary>

1. Dans le dossier `bivouac`, lancez `docker compose down` *(ou `docker compose down -v` pour effacer aussi les réglages)*.
2. Supprimez le fichier `docker-compose.yml` du dossier `bivouac`, et l'image dans Docker Desktop si souhaité.
3. Vos rushes sur le disque externe restent intacts.

</details>

Un souci ? → [Dépannage](depannage.md)
