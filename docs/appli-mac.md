# Application des postes Mac

[← Accueil](../README.md)

À installer sur chaque Mac qui décharge les cartes, une fois le serveur démarré. L'application **Bivouac-DIT** surveille les cartes branchées et les envoie au serveur.

## Prérequis

- Le serveur est démarré et vous connaissez son **code DIT** ou son **code administrateur**.
- Le Mac et le serveur sont sur le même réseau.

## 1. Télécharger l'application

Sur ce Mac, ouvrez la page web du serveur, puis **Réglages › Postes** et, sous **Télécharger l'application**, cliquez **Mac** *(sans Internet, toujours la bonne version)*.

## 2. Installer

1. Ouvrez le `.dmg` et glissez **Bivouac-DIT** dans **Applications**.
2. Lancez l'appli : macOS la bloque la première fois. Ouvrez **Réglages Système › Confidentialité et sécurité**, descendez à **Sécurité**, cliquez **Ouvrir quand même** et entrez votre mot de passe. Relancez l'appli et cliquez **Ouvrir**.

## 3. Relier le poste au serveur

1. Lancez **Bivouac-DIT**.
2. Cliquez votre serveur dans **Serveurs trouvés sur le réseau**.
3. Tapez le **Code** (DIT ou administrateur) et le **Nom du poste**, puis cliquez **Ajouter ce poste**. Sans code, le poste apparaît **En attente** : cliquez **Accepter** dans **Réglages › Postes**.

L'appli s'ouvre ensuite toute seule au démarrage de l'ordinateur, en icône. Pour l'éviter, dans **Réglages** de l'appli, décochez **Ouvrir au démarrage de l'ordinateur**.

Si le système demande l'accès au réseau local, cliquez **Autoriser**.

## Premier démarrage et résultat visible

1. Sur la page web du serveur, **Réglages › Postes** : votre poste apparaît dans la liste.
2. Branchez une carte sur le poste. Sur la page web, **Import**, sous **Cartes branchées**, cliquez **Import**.
3. Retirez la carte quand la page **Import** la dit **Éjectable** ou **Formatable**.

<details>
<summary>Plan B</summary>

- **Le serveur n'apparaît pas** : cliquez **Avancé**, puis tapez son adresse, lue sur sa page web dans **Réglages › Postes**, ligne **Adresse du serveur** (ex. `192.168.1.42:47200`).
- **« Code refusé. Vérifiez le code. »** : tapez le code du DIT ou de l'administrateur.
- **Mettre à jour** : quand le serveur est plus récent, le bas de la fenêtre dit **Nouvelle version : …**. Cliquez **Mettre à jour**. Rien ne part pendant une copie : le bouton est grisé.
- **Télécharger l'appli depuis Internet** : prenez **`Bivouac-DIT-NUMERO.dmg`**, du même numéro que votre serveur (affiché en bas de sa page web) : [**Téléchargements (Releases) →**](https://github.com/remichapeaublanc/bivouac-dit-unraid/releases/latest)
- **Désinstaller** : cliquez **Oublier** sur le poste dans **Réglages › Postes**, puis glissez **Bivouac-DIT** du dossier **Applications** vers la Corbeille.

</details>

Un souci ? → [Dépannage](depannage.md)
