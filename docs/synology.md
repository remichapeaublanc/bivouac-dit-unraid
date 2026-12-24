# Synology (DSM 7.2+)

[← Accueil](../README.md)

## Prérequis

- Au moins **500 Mo de mémoire vive (RAM) libres** pour Bivouac-DIT, **1 Go ou plus** conseillé.
- **Container Manager** installé depuis le **Centre de paquets**.

## 1. Créer le dossier des rushes

1. **Panneau de configuration** › **Dossier partagé** › **Créer** : créez un dossier **neuf et vide** (ex. `rushes`) sur un gros volume.
2. Sélectionnez ce dossier › **Modifier** › **Autorisations** › menu **Groupes locaux** › cochez **Lecture/écriture** pour **`users`** › **OK**.
3. Notez son chemin : `/volume1/rushes` (ou `/volume2/rushes` sur Volume 2).

## 2. Installer le projet

1. Téléchargez [**docker-compose.yml**](https://raw.githubusercontent.com/remichapeaublanc/bivouac-dit-unraid/main/docker-compose.yml) *(clic droit › Enregistrer sous)*.
2. **Container Manager** › **Projet** › **Créer** :
   - **Nom du projet** : `bivouac-dit`
   - **Chemin** : un dossier vide (ex. `/docker/bivouac-dit`)
   - **Source** : chargez `docker-compose.yml`.
3. Modifiez **une seule ligne** sous *Dossier des rushes* (gardez exactement le même décalage à gauche) :

```yaml
      # Avant :
      # - /CHEMIN/DU/DOSSIER:/main

      # Après :
      - /volume1/rushes:/main
```

4. **Suivant** › laissez **Web Station** décoché › **Suivant** › **Effectué**.

## 3. Premier démarrage

1. Ouvrez **`http://IP-DU-NAS:47100`** (la même IP que dans votre barre d'adresse DSM).
2. Dans les **30 minutes**, choisissez votre **code administrateur** (4 caractères min.), notez-le, tapez **Votre nom**, puis **Continuer** *(passé 30 min : **Projet** › `bivouac-dit` › **Action** › **Redémarrer**)*.
3. Tapez le **Nom** du projet, choisissez le **Fuseau horaire**, cochez **Rushes**, puis cliquez **Créer**.
4. Cliquez **Terminer** : c'est prêt.

👉 Suite : [**installer l'appli sur les postes Mac, Linux ou Android**](../README.md#choisissez-votre-poste)

---

## Au quotidien

<details>
<summary><strong>Mettre à jour Bivouac-DIT (sans perdre la base ni les rushes)</strong></summary>

Vos réglages et votre base sont dans un volume Docker séparé (`bivouac-appdata`) : ils sont **conservés** par cette procédure.

1. **Projet** › `bivouac-dit` › **Action** › **Arrêter**.
2. **Action** › **Créer** *(télécharge la dernière version et redémarre le serveur)*.

<details>
<summary>Installé avant la version 0.19.56 ? À faire une seule fois</summary>

1. **Projet** › `bivouac-dit` › **Action** › **Arrêter**.
2. **Modifier** : le fichier du projet s'affiche.
3. Cliquez à la fin de la ligne `image: ghcr.io/remichapeaublanc/bivouac-dit:latest`, appuyez sur **Entrée**, puis collez la ligne ci-dessous (bouton Copier à droite du cadre) :

```yaml
    pull_policy: always
```

4. Vérifiez : les deux lignes commencent exactement au même endroit, sans aucun autre signe :

```yaml
    image: ghcr.io/remichapeaublanc/bivouac-dit:latest
    pull_policy: always
```

5. **Enregistrer** : le projet est recréé avec la dernière version. La page web affiche le nouveau numéro en bas.

</details>

</details>

<details>
<summary><strong>Brancher un disque dur externe USB</strong></summary>

Dans **Projet** › `bivouac-dit` › onglet **YAML**, ajoutez cette ligne juste sous celle des rushes (même retrait : 6 espaces), puis enregistrez et redémarrez :

```yaml
      - /volumeUSB1/usbshare:/disks/USB1
```

</details>

<details>
<summary><strong>Voir le journal (logs) ou repartir de zéro</strong></summary>

- **Journal** : **Container Manager** › **Conteneur** › `bivouac-dit` › **Action** › **Détails** › **Journal**.
- **Repartir d'une base vierge** : comme Container Manager n'affiche pas les volumes Docker, renommez `bivouac-appdata` (par ex. en `bivouac-appdata-2`) aux deux endroits dans le YAML du projet, puis faites **Arrêter › Créer**.

</details>

<details>
<summary><strong>Désinstaller Bivouac-DIT (vos rushes ne sont pas touchés)</strong></summary>

1. **Container Manager** › **Projet** › `bivouac-dit` › **Action** › **Arrêter**, puis **Supprimer**.
2. **Image** › sélectionnez `ghcr.io/remichapeaublanc/bivouac-dit` › **Supprimer**.
3. Supprimez le dossier `/docker/bivouac-dit` si souhaité. Votre dossier partagé de rushes reste intact.

*(Les réglages restent dans le volume Docker `bivouac-appdata` : une réinstallation les retrouve.)*

</details>

Un souci ? → [Dépannage](depannage.md)
