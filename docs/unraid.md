# Unraid

[← Accueil](../README.md)

## Prérequis

- Au moins **500 Mo de mémoire vive (RAM) libres** pour Bivouac-DIT, **1 Go ou plus** conseillé.
- Un partage vide pour les rushes sur votre stockage principal (onglet **SHARES › Add Share**, ex. `rushes` — jamais sur la clé USB d'Unraid).

## 1. Installer

1. Onglet **APPS** › cherchez **`Bivouac`** › cliquez **Install** sur **bivouac-dit**.
2. Champ **Rushes** : sélectionnez votre partage (ex. `/mnt/user/rushes`). Laissez **Données / Data** par défaut.
3. Cliquez **Apply**, puis **Done**.

## 2. Premier démarrage

1. Onglet **DOCKER** › cliquez l'icône **bivouac-dit** › **WebUI**.
2. Dans les **30 minutes**, choisissez votre **code administrateur** (4 caractères min.), notez-le, tapez **Votre nom**, puis **Continuer** *(passé 30 min : icône › **Restart**)*.
3. Tapez le **Nom** du projet, choisissez le **Fuseau horaire**, cochez **Rushes**, puis cliquez **Créer**.
4. Cliquez **Terminer** : c'est prêt.

👉 Suite : [**installer l'appli sur les postes Mac, Linux ou Android**](../README.md#choisissez-votre-poste)

---

## Au quotidien

- **Disque USB externe (montage auto)** : installez le plugin **Unassigned Devices** (onglet **APPS**). Dans **MAIN › Unassigned Devices**, cliquez l'engrenage sur votre disque et activez **Automount**.
- **Débrancher un disque USB** : **MAIN › Unassigned Devices** › **Unmount** d'abord.
- **Mettre à jour** *(réglages et rushes conservés)* : onglet **DOCKER** › **Check for Updates** › **apply update** sur `bivouac-dit`.

## Plan B

<details>
<summary><strong>Bivouac n'apparaît pas encore dans APPS ? (1 commande)</strong></summary>

1. Cliquez l'icône terminal **`>_`** en haut à droite d'Unraid et collez :

```bash
curl -fsSL -o /boot/config/plugins/dockerMan/templates-user/my-bivouac-dit.xml https://raw.githubusercontent.com/remichapeaublanc/bivouac-dit-unraid/main/bivouac-dit.xml
```

2. Onglet **DOCKER** › **Add Container** › menu **Template** : choisissez **`bivouac-dit`**.
3. Renseignez **Rushes** (ex. `/mnt/user/rushes`), laissez **Données / Data** par défaut › **Apply** › **Done**.
4. Passez à [2. Premier démarrage](#2-premier-démarrage).

</details>

<details>
<summary><strong>Disque USB arraché sans « Unmount » : il affiche « Reboot » ? (1 commande)</strong></summary>

1. Cliquez l'icône terminal **`>_`** en haut à droite d'Unraid et collez (remplacez `NOM-DU-DISQUE` par le nom du disque affiché dans **Unassigned Devices**) :

```bash
umount /mnt/disks/NOM-DU-DISQUE
```

2. **MAIN › Unassigned Devices** : le disque se remonte seul (**Automount**) ; sinon cliquez **Mount**.
3. Bivouac le retrouve seul, sans redémarrage.

</details>

<details>
<summary><strong>Installation manuelle sans terminal</strong></summary>

1. Onglet **DOCKER** › **Add Container** › passez en **Advanced View** (en haut à droite).
2. Remplissez :
   - **Name** : `bivouac-dit`
   - **Repository** : `ghcr.io/remichapeaublanc/bivouac-dit:latest`
   - **WebUI** : `http://[IP]:[PORT:47100]/`
   - **Network Type** : **Host**
   - **Extra Parameters** :

```text
--user 99:100 --read-only --cap-drop=ALL --security-opt=no-new-privileges --stop-timeout=40 --restart=unless-stopped --log-driver=json-file --log-opt max-size=10m --log-opt max-file=3 --pids-limit=-1 -v /mnt/disks:/disks:rslave -v /mnt/remotes:/shares:rslave
```

3. Ajoutez 2 chemins (**Add another Path, Port, Variable, Label or Device** › Type **Path**, Mode **Read/Write**) :
   - **Données / Data** : Container `/appdata` → Host `/mnt/user/appdata/bivouac-dit` *(vide)*
   - **Rushes** : Container `/main` → Host `/mnt/user/rushes` *(votre partage)*
4. **Apply** › **Done** › [2. Premier démarrage](#2-premier-démarrage).

</details>

<details>
<summary><strong>Désinstaller Bivouac-DIT (vos rushes ne sont pas touchés)</strong></summary>

1. Onglet **DOCKER** › icône `bivouac-dit` › **Stop**, puis **Remove** *(cochez « Also remove image » si souhaité)*.
2. *(Optionnel, pour effacer aussi les réglages)* : supprimez le dossier `/mnt/user/appdata/bivouac-dit`.
3. Votre partage de rushes (`/mnt/user/rushes`) reste intact.

</details>

Un souci ? → [Dépannage](depannage.md)
