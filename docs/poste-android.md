# Poste Android (téléphone ou tablette de décharge)

[← Accueil](../README.md)

À installer sur chaque téléphone ou tablette Android qui décharge les cartes, une fois le serveur démarré. L'application **Bivouac-DIT** surveille les cartes branchées et les envoie au serveur.

## Prérequis

- Le serveur est démarré et vous connaissez son **code DIT** ou son **code administrateur**.
- Un appareil **Android** récent (processeur 64 bits), avec un lecteur de cartes.
- L'appareil et le serveur sont sur le même réseau.

## 1. Télécharger l'application

1. Sur l'appareil Android, ouvrez la page web du serveur, puis **Réglages › Postes**.
2. Sous **Télécharger l'application**, touchez **Android** *(sans Internet, toujours la bonne version)*.

## 2. Installer

Ouvrez le fichier téléchargé. Android demande d'autoriser votre navigateur à installer des applications : acceptez, puis touchez **Installer**.

## 3. Relier le poste au serveur

1. Lancez **Bivouac-DIT**.
2. Touchez votre serveur dans **Serveurs trouvés sur le réseau**.
3. Tapez le **Code** (DIT ou administrateur) et le **Nom du poste**, puis touchez **Ajouter ce poste**. Sans code, le poste apparaît **En attente** : cliquez **Accepter** dans **Réglages › Postes**.

Si la fenêtre dit **Autorisez l'accès aux fichiers pour voir les cartes.**, touchez **Autoriser** et activez l'accès.

## Premier démarrage et résultat visible

1. Sur la page web du serveur, **Réglages › Postes** : votre poste apparaît dans la liste.
2. Branchez une carte sur le poste. Sur la page web, **Import**, sous **Cartes branchées**, cliquez **Import**.
3. Retirez la carte quand la page **Import** la dit **Éjectable** ou **Formatable**.

<details>
<summary>Plan B</summary>

- **Le serveur n'apparaît pas** : touchez **Avancé**, puis tapez son adresse, lue sur sa page web dans **Réglages › Postes**, ligne **Adresse du serveur** (ex. `192.168.1.42:47200`).
- **« Code refusé. Vérifiez le code. »** : tapez le code du DIT ou de l'administrateur.
- **Mettre à jour** : quand le serveur est plus récent, le bas de la fenêtre dit **Nouvelle version : …**. Touchez **Mettre à jour**, puis **Installer** sur l'écran d'Android. La première fois, Android demande d'autoriser l'application à installer des mises à jour : acceptez, puis touchez de nouveau **Mettre à jour**. Rien ne part pendant une copie : le bouton est grisé.
- **« La mise à jour a échoué. L'appli n'a pas changé. »** : reprenez les étapes 1 et 2, qui installent la version du serveur par-dessus.
- **Désinstaller** : touchez **Oublier** sur le poste dans **Réglages › Postes**, puis désinstallez l'application depuis les réglages d'Android.

</details>

Un souci ? → [Dépannage](depannage.md)
