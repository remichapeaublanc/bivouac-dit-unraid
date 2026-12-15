# Poste Android (téléphone ou tablette de décharge)

[← Accueil](../README.md)

À installer sur chaque téléphone ou tablette Android qui décharge les cartes, une fois le serveur démarré. L'application **Bivouac-DIT** surveille la carte branchée, l'envoie au serveur et vous dit quand la retirer.

## Prérequis

- Le serveur est démarré et vous connaissez son **code DIT** ou son **code administrateur**.
- Un appareil **Android** récent (processeur 64 bits), avec un lecteur de cartes.
- L'appareil et le serveur sont sur le même réseau.

## 1. Télécharger l'application

1. Sur l'appareil Android, ouvrez la page web du serveur, puis **Réglages › Postes de déchargement**.
2. Sous **Télécharger l'application**, touchez **Android** *(sans Internet, toujours la bonne version)*.
3. Ouvrez le fichier téléchargé. Android demande d'autoriser votre navigateur à installer des applications : acceptez, puis touchez **Installer**.

## 2. Relier le poste au serveur

1. Lancez **Bivouac-DIT**.
2. Touchez votre serveur dans **Serveurs trouvés sur le réseau**.
3. Choisissez le **Rôle**, tapez le **Code du rôle** et le **Nom du poste**, puis touchez **Ajouter ce poste**.
4. Android demande l'accès à tous les fichiers : suivez l'écran, c'est ce qui permet de lire la carte.

## Premier démarrage et résultat visible

1. Sur la page web du serveur, **Réglages › Postes de déchargement** : l'appareil apparaît dans la liste des postes.
2. Branchez une carte : elle apparaît dans **Import**, sous **Cartes en cours**.
3. Retirez la carte quand l'application dit que vous pouvez le faire.

<details>
<summary>Plan B</summary>

- **Le serveur n'apparaît pas** : touchez **Avancé**, puis tapez l'adresse du serveur, lue sur sa page web dans **Réglages › Postes de déchargement**, ligne **Adresse du serveur** (ex. `192.168.1.42:47200`).
- **Le serveur refuse le code** : chaque rôle a son code, et le code du monteur n'ajoute pas de poste. Reprenez l'étape 2 avec le code du DIT ou de l'administrateur.
- **Mettre à jour** : quand le serveur est plus récent, le bas de la fenêtre dit **Nouvelle version : …**. Touchez **Mettre à jour**, puis **Installer** sur l'écran d'Android. La première fois, Android demande d'autoriser l'application à installer des mises à jour : acceptez, puis touchez de nouveau **Mettre à jour**. Rien ne part pendant une copie : le bouton est grisé.
- **« La mise à jour a échoué. L'appli n'a pas changé. »** : reprenez l'étape 1, qui installe la version du serveur par-dessus.
- **Désinstaller** : retirez le poste dans **Réglages › Postes de déchargement**, puis désinstallez l'application depuis les réglages d'Android.

</details>

Un souci ? → [Dépannage](depannage.md)
