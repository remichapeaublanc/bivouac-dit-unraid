# Poste Linux (PC de décharge)

[← Accueil](../README.md)

À installer sur chaque PC Linux qui décharge les cartes, une fois le serveur démarré. L'application **Bivouac-DIT** surveille les cartes branchées et les envoie au serveur.

*(Ce n'est pas le serveur : pour installer le serveur sur Linux, voir [Linux ou Raspberry Pi](linux.md).)*

## Prérequis

- Le serveur est démarré et vous connaissez son **code DIT** ou son **code administrateur**.
- Un PC avec **Ubuntu 22.04**, **Linux Mint 21**, **Debian 12** ou plus récent, avec son bureau.
- Le PC et le serveur sont sur le même réseau.

## 1. Télécharger l'application

Ouvrez la [page de la dernière version](https://github.com/remichapeaublanc/bivouac-dit-unraid/releases/latest), puis, sous **Assets** (parfois traduit « Actifs »), cliquez le fichier qui correspond à votre PC :

| Votre PC | Fichier à prendre |
|---|---|
| **PC Intel ou AMD** (presque tous les PC) | celui qui finit par **`_amd64.deb`** |
| PC **ARM** | celui qui finit par **`_arm64.deb`** |

*Les autres fichiers de la page servent au Mac, à Windows ou au poste en terminal : ignorez-les.*

<details>
<summary>Je ne sais pas si mon PC est Intel/AMD ou ARM</summary>

Dans un terminal, tapez :

```bash
uname -m
```

`x86_64` : PC Intel ou AMD. `aarch64` : ARM.

</details>

## 2. Installer

Ouvrez un terminal et collez :

```bash
cd "$(xdg-user-dir DOWNLOAD)"
sudo apt install "./$(ls -t bivouac-dit_*.deb | head -n 1)"
```

Tapez le mot de passe de votre compte, puis **Entrée**.

## 3. Relier le poste au serveur

1. Ouvrez le menu des applications et lancez **Bivouac-DIT**.
2. Cliquez votre serveur dans **Serveurs trouvés sur le réseau**.
3. Tapez le **Code** (DIT ou administrateur) et le **Nom du poste**, puis cliquez **Ajouter ce poste**. Sans code, le poste apparaît **En attente** : cliquez **Accepter** dans **Réglages › Postes**.

L'appli s'ouvre ensuite toute seule au démarrage de l'ordinateur, en icône. Pour l'éviter, dans **Réglages** de l'appli, décochez **Ouvrir au démarrage de l'ordinateur**.

## Premier démarrage et résultat visible

1. Sur la page web du serveur, **Réglages › Postes** : votre poste apparaît dans la liste.
2. Branchez une carte sur le poste. Sur la page web, **Import**, sous **Cartes branchées**, cliquez **Import**.
3. Retirez la carte quand la page **Import** la dit **Éjectable** ou **Formatable**.

**Caméra branchée en USB sur un poste Linux :** Linux peut oublier un fichier sans le signaler. Bivouac-DIT copie la caméra mais ne la dit jamais « Formatable ». Comptez les fichiers avant de formater, ou mettez la carte dans un lecteur.

<details>
<summary>Plan B</summary>

- **Le serveur n'apparaît pas** : cliquez **Avancé**, puis tapez son adresse, lue sur sa page web dans **Réglages › Postes**, ligne **Adresse du serveur** (ex. `192.168.1.42:47200`).
- **« Code refusé. Vérifiez le code. »** : tapez le code du DIT ou de l'administrateur.
- **Mettre à jour** : quand le serveur est plus récent, le bas de la fenêtre dit **Nouvelle version : …**. Cliquez **Mettre à jour**, puis tapez le mot de passe de votre compte. Rien ne part pendant une copie : le bouton est grisé.
- **Désinstaller** : cliquez **Oublier** sur le poste dans **Réglages › Postes**, puis dans un terminal :

  ```bash
  sudo apt remove bivouac-dit
  ```

</details>

<details>
<summary>Raspberry Pi OS ou PC sans bureau : le poste en terminal</summary>

L'application avec fenêtre demande Ubuntu 22.04, Linux Mint 21, Debian 12 ou plus récent, avec son bureau. Ailleurs, utilisez le programme en terminal.

### Prérequis

- Le serveur est démarré et vous connaissez son **code DIT** ou son **code administrateur**.
- Un PC Linux 64 bits : Intel/AMD (Debian, Ubuntu, Linux Mint, Fedora…) ou ARM (Raspberry Pi OS). Dans le terminal, `uname -m` affiche `x86_64` (Intel/AMD) ou `aarch64` (ARM).
- Le PC et le serveur sont sur le même réseau.
- L'adresse du serveur : sur sa page web, **Réglages › Postes**, ligne **Adresse du serveur** (ex. `192.168.1.42:47200`).

### 1. Télécharger le programme

Dans un terminal, collez la ligne qui correspond à votre PC (`x86_64` ou `aarch64`) :

```bash
mkdir -p ~/bivouac-poste && cd ~/bivouac-poste
curl -fL -o bivouac-agent https://github.com/remichapeaublanc/bivouac-dit-unraid/releases/latest/download/bivouac-agent-linux-x86_64
chmod +x bivouac-agent
```

```bash
mkdir -p ~/bivouac-poste && cd ~/bivouac-poste
curl -fL -o bivouac-agent https://github.com/remichapeaublanc/bivouac-dit-unraid/releases/latest/download/bivouac-agent-linux-arm64
chmod +x bivouac-agent
```

*(Première ligne : Intel/AMD. Seconde : ARM.)*

### 2. Relier le poste au serveur

```bash
cd ~/bivouac-poste
mkdir -p etat
./bivouac-agent pair --state "$HOME/bivouac-poste/etat"
```

Le programme cherche le serveur sur le réseau. Quand il le propose, tapez **Entrée**. Si plusieurs serveurs sont trouvés, tapez le numéro du vôtre. Si vous lancez la commande depuis un script (sans terminal pour répondre), elle montre le serveur trouvé puis s'arrête : relancez-la avec `--server`. Tapez ensuite le **code** (DIT ou administrateur), puis **Entrée**. Le terminal affiche **Poste ajouté.** Sans code, le poste apparaît **En attente** : cliquez **Accepter** dans **Réglages › Postes**.

<details>
<summary>Le serveur n'est pas trouvé</summary>

Remplacez `ADRESSE` par l'adresse du serveur (ex. `192.168.1.42:47200`) :

```bash
./bivouac-agent pair --server ADRESSE --state "$HOME/bivouac-poste/etat"
```

</details>

### 3. Lancer la surveillance des cartes

Remplacez `Prénom` par le prénom de la personne qui décharge :

```bash
cd ~/bivouac-poste
./bivouac-agent watch --person Prénom --state "$HOME/bivouac-poste/etat"
```

Laissez cette fenêtre ouverte pendant le tournage.

### Premier démarrage et résultat visible

1. Sur la page web du serveur, **Réglages › Postes** : votre poste apparaît dans la liste.
2. Branchez une carte sur le poste. Sur la page web, **Import**, sous **Cartes branchées**, cliquez **Import**.
3. À la fin de la copie, le PC démonte la carte. Retirez-la ensuite du lecteur. Si vous cliquez sur **Revérifier** sur le serveur, le PC démonte puis remonte la carte pour la relire : laissez-la branchée.

Le PC ne se met pas en veille pendant un envoi.

*Arrêter la surveillance : **Ctrl + C** dans la fenêtre du terminal. Pour la relancer, refaites l'étape 3.*

**Au quotidien**

- Le programme trouve les cartes dans `/run/media/<votre nom>` (Fedora, Arch) ou `/media/<votre nom>` (Debian, Ubuntu, Linux Mint, Raspberry Pi OS), là où le bureau les monte quand vous branchez la carte.
- Le démontage utilise `udisksctl`, présent sur les bureaux Linux. Sans lui, la carte reste montée : la page web affiche **À éjecter**, démontez-la vous-même.
- Le même dossier `etat` sert à chaque lancement : ne refaites pas l'étape 2. Il garde aussi le journal du programme (`journal-1.txt`, `journal-2.txt`).

**Plan B**

- **« Ce serveur n'accepte pas ce code. »** : reprenez l'étape 2 avec le code du DIT ou de l'administrateur.
- **Le serveur ne répond pas** : vérifiez l'adresse (le port est `47200`) si vous l'avez écrite, que le PC et le serveur sont sur le même réseau, puis reprenez l'étape 2.
- **Mettre à jour** : le poste et le serveur doivent avoir les **deux mêmes premiers chiffres** de version (ex. `0.19.x`). Refaites l'étape 1, puis l'étape 3.
- **Désinstaller** : cliquez **Oublier** sur le poste dans **Réglages › Postes**, puis supprimez le dossier `~/bivouac-poste`.

</details>

Un souci ? → [Dépannage](depannage.md)
