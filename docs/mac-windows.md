# Installer le serveur Bivouac-DIT sur Mac ou Windows

[← Retour à l'accueil](../README.md)

> [!NOTE]
> Cette fiche concerne l'installation du **serveur** sur un Mac ou un PC Windows (idéal pour tester ou pour un petit tournage).
> Si vous cherchez uniquement **l'application de décharge pour les postes Mac**, allez plutôt sur [**Installer l'appli Mac**](appli-mac.md).

## Avant de commencer

- Installez [**Docker Desktop**](https://www.docker.com/products/docker-desktop/) et lancez-le (vérifiez que l'icône de la baleine est active dans la barre de menu / barre des tâches).
- Branchez un **gros disque externe** et créez-y un dossier vide `rushes` (par exemple `/Volumes/MonDisque/rushes` sur Mac ou `D:\rushes` sur Windows).

> [!WARNING]
> Ne stockez pas les rushes sur le disque interne de votre ordinateur : il serait vite saturé.

---

## Installation sur Mac

### 1. Télécharger la configuration

Ouvrez le **Terminal** (`Cmd+Espace`, tapez `Terminal`, appuyez sur **Entrée**), puis copiez et collez ces lignes :

```bash
mkdir -p ~/bivouac && cd ~/bivouac
curl -fsSL -o docker-compose.yml https://raw.githubusercontent.com/remichapeaublanc/bivouac-dit-unraid/parcours-debutant/docker-compose-mac.yml
```

*(Le fichier est enregistré directement sous le nom `docker-compose.yml` pour simplifier toutes les commandes suivantes.)*

### 2. Indiquer votre dossier des rushes

Ouvrez le fichier avec l'éditeur intégré du Terminal (n'utilisez **pas** TextEdit, qui modifie les guillemets et casse le fichier) :

```bash
nano docker-compose.yml
```

1. Descendez avec les flèches jusqu'à la ligne `# - /CHEMIN/DU/DOSSIER:/main`.
2. Retirez `# ` et remplacez `/CHEMIN/DU/DOSSIER` par le chemin de votre dossier sur le disque externe :

   ```yaml
         - /Volumes/MonDisque/rushes:/main
   ```

   *(Astuce : si vous ne connaissez pas le chemin exact de votre dossier, glissez-le dans une autre fenêtre Terminal pour voir son chemin s'afficher.)*
3. Enregistrez et quittez : **Ctrl+O**, **Entrée**, puis **Ctrl+X**.

### 3. Démarrer le serveur

```bash
docker compose up -d
```

---

## Installation sur Windows

<details>
<summary><strong>Afficher les étapes pour Windows (Docker Desktop)</strong></summary>

1. Créez un dossier `bivouac` (par exemple dans votre dossier personnel `C:\Users\VotreNom\bivouac`).
2. Téléchargez [**docker-compose-mac.yml**](https://raw.githubusercontent.com/remichapeaublanc/bivouac-dit-unraid/parcours-debutant/docker-compose-mac.yml) *(clic droit › Enregistrer le lien sous…)* dans ce dossier en le renommant **`docker-compose.yml`**.
   *(Le fichier s'appelle `-mac.yml` car il utilise le même mode réseau `bridge` que Docker Desktop sur Windows.)*
3. Faites clic droit sur `docker-compose.yml` › **Ouvrir avec** › **Bloc-notes**.
4. Retirez `# ` devant `# - /CHEMIN/DU/DOSSIER:/main` et remplacez par le chemin de votre dossier de rushes (avec des slashs `/`, par exemple `- D:/rushes:/main`), puis enregistrez.
5. Ouvrez **PowerShell** dans ce dossier (clic droit dans le dossier › **Ouvrir dans le Terminal**) et lancez :

```powershell
docker compose up -d
```

</details>

---

## Premier démarrage (dans les 30 minutes)

1. Attendez environ 30 secondes, puis ouvrez **`http://localhost:47100`** dans votre navigateur.

> [!IMPORTANT]
> **Vous avez 30 minutes** après le démarrage pour choisir votre **code administrateur** (4 caractères minimum) et le noter.
> Passé 30 minutes, redémarrez le serveur : dans le Terminal (`cd ~/bivouac`), lancez `docker compose restart`.

2. **Vérification** : la page web s'affiche, vous choisissez votre code, puis l'assistant vous propose **`/main`**. C'est prêt !
   *(Pour connecter d'autres Mac du tournage à ce serveur, utilisez l'adresse IP locale de cet ordinateur — visible dans Réglages Système › Réseau.)*

---

## Étape suivante

👉 [**Installer l'application Bivouac-DIT sur les postes Mac**](appli-mac.md)

---

## Au quotidien

<details>
<summary><strong>Ajouter un disque externe supplémentaire (Mac)</strong></summary>

1. Branchez le disque **avant** de démarrer ou redémarrer Bivouac-DIT.
2. Dans `~/bivouac/docker-compose.yml`, ajoutez cette ligne juste sous la ligne des rushes (même retrait : 6 espaces) :

```yaml
      - /Volumes/NOM-DU-DISQUE:/disks
```

3. Relancez le serveur :

```bash
cd ~/bivouac && docker compose up -d
```

</details>

<details>
<summary><strong>Mettre à jour Bivouac-DIT</strong></summary>

Dans le Terminal, placez-vous dans le dossier `bivouac` (`cd ~/bivouac`), puis exécutez :

```bash
docker compose stop
docker compose pull
docker compose up -d
```

*(Optionnel — sauvegarder vos réglages avant la mise à jour, sur Mac/Linux :)*

```bash
D=~/bivouac-sauvegarde-$(date +%F) && mkdir -p "$D" && docker run --rm --volume bivouac-dit_bivouac-appdata:/appdata:ro --volume "$D":/out alpine cp -a /appdata /out
```

</details>

---

Un problème ? Consultez le [**Guide de dépannage & Migration**](depannage.md).
