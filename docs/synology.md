# Installer Bivouac-DIT sur Synology

[← Retour à l'accueil](../README.md)

Tout se fait depuis l'interface web de votre NAS Synology (DSM 7.2 ou plus récent).

## Avant de commencer

- L'application **Container Manager** est installée sur votre NAS (si ce n'est pas le cas : ouvrez le **Centre de paquets**, cherchez **Container Manager** et installez-le).
- Votre NAS est connecté à Internet pour le téléchargement initial.

---

## 1. Préparer le dossier des rushes

1. Ouvrez **Panneau de configuration** › **Dossier partagé** › **Créer** › **Créer un dossier partagé**.
2. Donnez-lui un nom simple (par exemple `rushes`) et choisissez un gros volume comme **Emplacement**.

> [!WARNING]
> Créez un dossier partagé **neuf et vide** : ne sélectionnez pas un dossier qui contient déjà d'autres fichiers.

3. Donnez au serveur Bivouac le droit d'écrire dans ce dossier :
   - Sélectionnez votre dossier `rushes` › **Modifier** › onglet **Autorisations**.
   - Dans le menu déroulant en haut, choisissez **Groupes locaux**.
   - Sur la ligne **users**, cochez **Lecture/écriture**, puis cliquez **OK**.
   *(Le serveur Bivouac appartient au groupe `users` : cela l'autorise à écrire uniquement dans ce dossier.)*
4. Notez son chemin :
   - Sur **Volume 1** : `/volume1/rushes`
   - Sur **Volume 2** : `/volume2/rushes`

---

## 2. Télécharger le fichier de configuration

Téléchargez [**docker-compose.yml**](https://raw.githubusercontent.com/remichapeaublanc/bivouac-dit-unraid/parcours-debutant/docker-compose.yml) sur votre ordinateur *(clic droit sur le lien › **Enregistrer le lien sous…**, en gardant le nom `docker-compose.yml`)*.

---

## 3. Créer le projet dans Container Manager

1. Ouvrez **Container Manager** › onglet **Projet** › **Créer**.
2. Remplissez les 3 champs :
   - **Nom du projet** : `bivouac-dit`
   - **Chemin** : choisissez (ou créez) un dossier dédié, par exemple `/docker/bivouac-dit`.
   - **Source** : choisissez **Charger docker-compose.yml** et sélectionnez le fichier téléchargé à l'étape 2.
3. Dans l'éditeur qui s'affiche, modifiez **une seule ligne** sous le commentaire *Dossier des rushes* : retirez le `# ` et mettez votre chemin de l'étape 1.

   **Avant :**
   ```yaml
         # - /CHEMIN/DU/DOSSIER:/main
   ```

   **Après :**
   ```yaml
         - /volume1/rushes:/main
   ```

   *(Veillez à garder exactement les mêmes espaces au début de la ligne que la ligne `- bivouac-appdata:/appdata` juste au-dessus.)*

4. Cliquez **Suivant**. Sur l'écran **Portail Web (Web Station)**, laissez la case **décochée** › **Suivant** › **Effectué** (ou **Terminé**).
5. Attendez une minute que l'image se télécharge et démarre.

---

## 4. Premier démarrage (dans les 30 minutes)

1. Regardez l'adresse IP de votre NAS dans la barre d'adresse de DSM (par exemple `192.168.1.20`).
2. Ouvrez un nouvel onglet sur **`http://IP-DU-NAS:47100`** (par exemple `http://192.168.1.20:47100`).

> [!IMPORTANT]
> **Vous avez 30 minutes** après le démarrage pour choisir votre **code administrateur** (4 caractères minimum) et le noter.
> Passé 30 minutes, redémarrez le projet (**Container Manager** › **Projet** › `bivouac-dit` › **Action** › **Redémarrer**).

3. **Vérification** : la page web s'affiche, vous choisissez votre code, puis l'assistant vous propose **`/main`** déjà prêt. C'est terminé !

---

## Étape suivante

👉 [**Installer l'application Bivouac-DIT sur les postes Mac**](appli-mac.md)

---

## Au quotidien

<details>
<summary><strong>Brancher un disque dur externe USB sur le Synology</strong></summary>

1. Ouvrez **Container Manager** › **Projet** › `bivouac-dit` › onglet **YAML**.
2. Ajoutez la ligne suivante juste sous `- /volume1/rushes:/main`, avec exactement le même retrait (6 espaces) :

```yaml
      - /volumeUSB1/usbshare:/disks
```

3. Enregistrez et redémarrez le projet.

</details>

<details>
<summary><strong>Mettre à jour Bivouac-DIT</strong></summary>

Vos réglages et vos rushes sont conservés.

1. Dans **Container Manager**, onglet **Image**, sélectionnez `ghcr.io/remichapeaublanc/bivouac-dit` › **Action** › **Mettre à jour** (ou cliquez **Mise à jour disponible**) et confirmez.
2. Allez dans **Projet** › `bivouac-dit` › **Action** › **Arrêter**, puis **Construire**, puis **Démarrer**.

</details>

<details>
<summary><strong>Consulter le journal (en cas de problème)</strong></summary>

Dans **Container Manager** › **Conteneur** › `bivouac-dit` › **Action** › **Détails** › onglet **Journal**.

</details>

---

Un problème ? Consultez le [**Guide de dépannage & Migration**](depannage.md).
