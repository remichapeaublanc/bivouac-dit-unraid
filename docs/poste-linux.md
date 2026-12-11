# Poste Linux (PC ou Raspberry Pi, dans un terminal)

[← Accueil](../README.md)

À installer sur chaque PC Linux de décharge, une fois le serveur démarré. Le programme surveille les cartes branchées, les envoie au serveur et démonte chaque carte à la fin de sa copie.

*(Ce n'est pas le serveur : pour installer le serveur sur Linux, voir [Linux ou Raspberry Pi](linux.md).)*

## Prérequis

- Le serveur est démarré et vous connaissez son **code DIT** ou son **code administrateur**.
- Un PC Linux 64 bits : Intel/AMD (Debian, Ubuntu, Linux Mint, Fedora…) ou ARM (Raspberry Pi OS). Dans le terminal, `uname -m` affiche `x86_64` (Intel/AMD) ou `aarch64` (ARM).
- Le PC et le serveur sont sur le même réseau.
- L'adresse du serveur : sur sa page web, **Réglages › Postes de déchargement**, ligne **Adresse du serveur** (ex. `192.168.1.42:47200`).

## 1. Télécharger le programme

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

## 2. Relier le poste au serveur

Remplacez `ADRESSE` par l'adresse du serveur (ex. `192.168.1.42:47200`), puis `dit` par `admin` si vous avez le code administrateur :

```bash
cd ~/bivouac-poste
mkdir -p etat
./bivouac-agent pair --server ADRESSE --role dit --state "$HOME/bivouac-poste/etat"
```

Tapez le **code** du rôle choisi, puis **Entrée**. Le terminal affiche **Poste ajouté.**

## 3. Lancer la surveillance des cartes

Remplacez `Prénom` par le prénom de la personne qui décharge :

```bash
cd ~/bivouac-poste
./bivouac-agent watch --person Prénom --state "$HOME/bivouac-poste/etat"
```

Laissez cette fenêtre ouverte pendant le tournage.

## Premier démarrage et résultat visible

1. Sur la page web du serveur, **Réglages › Postes de déchargement** : votre PC apparaît dans la liste des postes.
2. Branchez une carte sur le PC : elle apparaît dans **Import**, sous **Cartes en cours**.
3. À la fin de la copie, le PC démonte la carte. Retirez-la ensuite du lecteur.

Le PC ne se met pas en veille pendant un envoi.

*Arrêter la surveillance : **Ctrl + C** dans la fenêtre du terminal. Pour la relancer, refaites l'étape 3.*

<details>
<summary>Au quotidien</summary>

- Le programme trouve les cartes dans `/run/media/<votre nom>` (Fedora, Arch) ou `/media/<votre nom>` (Debian, Ubuntu, Linux Mint, Raspberry Pi OS), là où le bureau les monte quand vous branchez la carte.
- Le démontage utilise `udisksctl`, présent sur les bureaux Linux. Sans lui, la carte reste montée : la page web affiche **À éjecter**, démontez-la vous-même.
- Le même dossier `etat` sert à chaque lancement : ne refaites pas l'étape 2.

</details>

<details>
<summary>Plan B</summary>

- **Le serveur refuse le code** : chaque rôle a son code, et le code du monteur n'ajoute pas de poste. Reprenez l'étape 2 avec le code du DIT ou de l'administrateur.
- **Le serveur ne répond pas** : vérifiez l'adresse (le port est `47200`), que le PC et le serveur sont sur le même réseau, puis reprenez l'étape 2.
- **Mettre à jour** : le poste et le serveur doivent avoir les **deux mêmes premiers chiffres** de version (ex. `0.19.x`). Refaites l'étape 1, puis l'étape 3.
- **Désinstaller** : retirez le poste dans **Réglages › Postes de déchargement**, puis supprimez le dossier `~/bivouac-poste`.

</details>

Un souci ? → [Dépannage](depannage.md)
