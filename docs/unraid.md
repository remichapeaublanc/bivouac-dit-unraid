# Installer Bivouac-DIT sur Unraid

[← Retour à l'accueil](../README.md)

Tout se fait directement dans l'interface web d'Unraid, en quelques clics.

## Avant de commencer

- Votre serveur Unraid est relié à Internet (uniquement pour télécharger l'application).
- Vous avez créé un **partage vide** pour stocker les rushes sur votre stockage principal :
  - Si ce n'est pas encore fait : onglet **SHARES** › **Add Share** › donnez un nom (par exemple `rushes`) › **Add Share**.

> [!WARNING]
> Choisissez toujours un partage sur votre gros stockage (tableau de disques ou pool dédié), jamais la clé USB d'Unraid.

---

## 1. Installer le serveur

1. Ouvrez l'onglet **APPS** dans Unraid.
2. Tapez **`Bivouac`** dans la barre de recherche, puis cliquez **Install** sur la fiche **bivouac-dit**.
3. Dans le formulaire :
   - **Rushes** : cliquez dans le champ et sélectionnez votre partage de rushes (par exemple `/mnt/user/rushes`).
   - **Données / Data** : laissez la valeur proposée par défaut (`/mnt/user/appdata/bivouac-dit`).
4. Cliquez **Apply**. Attendez la fin du téléchargement, puis cliquez **Done**.

---

## 2. Premier démarrage (dans les 30 minutes)

1. Allez dans l'onglet **DOCKER**.
2. Cliquez sur l'icône **bivouac-dit**, puis sur **WebUI**.

> [!IMPORTANT]
> **Vous avez 30 minutes** après le démarrage pour choisir votre **code administrateur** (4 caractères minimum). Notez-le précieusement : il donne accès à tous les réglages.
> Passé 30 minutes, redémarrez simplement le conteneur (clic sur l'icône **bivouac-dit** › **Restart**).

3. **Vérification** : la page web s'affiche et vous demande de choisir votre code administrateur, puis lance l'assistant pour confirmer le dossier de rushes (`/main`). Votre serveur est prêt !

---

## Étape suivante

👉 [**Installer l'application Bivouac-DIT sur les postes Mac**](appli-mac.md)

---

## Au quotidien

### Brancher un disque dur externe USB (montage automatique)

Pour qu'un disque externe branché en USB apparaisse tout seul dans Bivouac-DIT (et se remonte automatiquement à chaque branchement ou redémarrage) :

1. Si vous ne l'avez pas encore, installez le plugin **Unassigned Devices** depuis l'onglet **APPS**.
2. Allez dans l'onglet **MAIN**, rubrique **Unassigned Devices**.
3. Sur la ligne de votre disque, cliquez sur l'icône d'engrenage (*Device Settings*), puis activez **Automount**.

### Mettre à jour Bivouac-DIT

Vos réglages et vos rushes sont conservés automatiquement.

1. Allez dans l'onglet **DOCKER** et cliquez **Check for Updates** en bas de la page.
2. Sur la ligne `bivouac-dit`, cliquez **apply update**.

---

## Options avancées / Plan B

<details>
<summary><strong>Bivouac-DIT n'apparaît pas encore dans l'onglet APPS ? (méthode rapide en 1 commande)</strong></summary>

Vous pouvez charger le modèle officiel en une seule commande, sans rien remplir à la main :

1. Dans l'interface web d'Unraid, cliquez sur l'icône de terminal **`>_`** en haut à droite.
2. Collez cette commande et appuyez sur **Entrée** :

```bash
curl -fsSL -o /boot/config/plugins/dockerMan/templates-user/my-bivouac-dit.xml https://raw.githubusercontent.com/remichapeaublanc/bivouac-dit-unraid/parcours-debutant/bivouac-dit.xml
```

3. Fermez le terminal, allez dans l'onglet **DOCKER** › cliquez **Add Container** en bas de la page.
4. Dans le menu déroulant **Template** (en haut), choisissez **`bivouac-dit`**.
5. Renseignez simplement le champ **Rushes** (par exemple `/mnt/user/rushes`), laissez **Données / Data** tel quel, puis cliquez **Apply** › **Done**.
6. Passez à l'étape [2. Premier démarrage](#2-premier-démarrage-dans-les-30-minutes).

</details>

<details>
<summary><strong>Installation 100 % manuelle sans terminal (si vous préférez tout saisir à la main)</strong></summary>

1. Onglet **DOCKER** › en bas, cliquez **Add Container**.
2. En haut à droite, passez de **Basic View** à **Advanced View**.
3. Remplissez ces champs :
   - **Name** : `bivouac-dit`
   - **Repository** : `ghcr.io/remichapeaublanc/bivouac-dit:latest`
   - **WebUI** : `http://[IP]:[PORT:47100]/`
   - **Network Type** : **Host**
   - **Extra Parameters** : copiez toute la ligne ci-dessous sans rien modifier :

```text
--user 99:100 --read-only --cap-drop=ALL --security-opt=no-new-privileges --stop-timeout=40 --restart=unless-stopped --log-driver=json-file --log-opt max-size=10m --log-opt max-file=3 --pids-limit=-1 -v /mnt/disks:/disks:rslave -v /mnt/remotes:/shares:rslave
```

4. Cliquez **Add another Path, Port, Variable, Label or Device** pour les réglages :
   - **Config Type** : `Path`
   - **Name** : `Données / Data`
   - **Container Path** : `/appdata`
   - **Host Path** : `/mnt/user/appdata/bivouac-dit` *(doit être vide ou inexistant)*
   - **Access Mode** : `Read/Write`
   - Cliquez **Add**.
5. Cliquez de nouveau **Add another Path, Port, Variable, Label or Device** pour les rushes :
   - **Config Type** : `Path`
   - **Name** : `Rushes`
   - **Container Path** : `/main`
   - **Host Path** : votre partage de rushes (ex. `/mnt/user/rushes`)
   - **Access Mode** : `Read/Write`
   - Cliquez **Add**.
6. Cliquez **Apply**, puis **Done**, et passez à l'étape [2. Premier démarrage](#2-premier-démarrage-dans-les-30-minutes).

</details>

---

Un problème ? Consultez le [**Guide de dépannage & Migration**](depannage.md).
