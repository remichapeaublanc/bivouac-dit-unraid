#!/usr/bin/env bash
# ==============================================================================
# Bivouac-DIT — Assistant d'installation, mise à jour et désinstallation
# (Linux / Raspberry Pi / PC Linux de bureau)
#
# Installation :
#   curl -fsSL https://raw.githubusercontent.com/remichapeaublanc/bivouac-dit-unraid/main/install.sh | sudo bash
#
# Mise à jour :
#   curl -fsSL https://raw.githubusercontent.com/remichapeaublanc/bivouac-dit-unraid/main/install.sh | sudo bash -s -- --update
#
# Désinstallation :
#   curl -fsSL https://raw.githubusercontent.com/remichapeaublanc/bivouac-dit-unraid/main/install.sh | sudo bash -s -- --uninstall
# ==============================================================================

set -euo pipefail

BIVOUAC_REF="${BIVOUAC_REF:-main}"
RAW_BASE="https://raw.githubusercontent.com/remichapeaublanc/bivouac-dit-unraid/${BIVOUAC_REF}"
UDEV_RULE_DEST="/etc/udev/rules.d/99-bivouac-disques.rules"

# --- Fonctions d'affichage ----------------------------------------------------
info()  { printf "\n\033[1;34m▸ %s\033[0m\n" "$1"; }
ok()    { printf "\033[1;32m✓ %s\033[0m\n" "$1"; }
warn()  { printf "\033[1;33m! %s\033[0m\n" "$1"; }
err()   { printf "\033[1;31m✗ %s\033[0m\n" "$1" >&2; }

ask() {
  local prompt="$1"
  local reply=""
  if [ -r /dev/tty ]; then
    printf "%s" "$prompt" >/dev/tty
    IFS= read -r reply </dev/tty || true
  else
    printf "%s" "$prompt"
    IFS= read -r reply || true
  fi
  printf "%s" "$reply"
}

ask_yes_no() {
  local prompt="$1"
  local default="${2:-O}" # O ou N
  local hint="[O/n]"
  [ "$default" = "N" ] && hint="[o/N]"
  local ans
  ans="$(ask "${prompt} ${hint} : ")"
  ans="${ans:-$default}"
  case "$ans" in
    [OoYy]*) return 0 ;;
    *)       return 1 ;;
  esac
}

# --- Vérifications de base ----------------------------------------------------
# (BIVOUAC_SOURCE_ONLY=1 : l'essai charge les fonctions sans rien lancer)
if [ "${BIVOUAC_SOURCE_ONLY:-}" != "1" ] && [ "$(uname -s)" != "Linux" ]; then
  err "Ce script est prévu pour Linux et Raspberry Pi."
  err "Pour Mac ou Windows, suivez le guide Docker Desktop (docs/mac-windows.md)."
  exit 1
fi

if [ "${BIVOUAC_SOURCE_ONLY:-}" != "1" ] && [ "${EUID:-$(id -u)}" -ne 0 ]; then
  err "Ce script doit être lancé avec sudo :"
  printf "  curl -fsSL %s/install.sh | sudo bash\n" "$RAW_BASE" >&2
  exit 1
fi

# Déterminer le dossier d'installation (celui de l'utilisateur qui a appelé sudo)
TARGET_USER="${SUDO_USER:-root}"
if [ "$TARGET_USER" != "root" ]; then
  TARGET_HOME="$(getent passwd "$TARGET_USER" | cut -d: -f6 || true)"
  TARGET_GROUP="$(id -gn "$TARGET_USER" 2>/dev/null || echo "$TARGET_USER")"
else
  TARGET_HOME=""
  TARGET_GROUP="root"
fi

if [ -n "$TARGET_HOME" ] && [ -d "$TARGET_HOME" ]; then
  INSTALL_DIR="${BIVOUAC_DIR:-${TARGET_HOME}/bivouac}"
else
  INSTALL_DIR="${BIVOUAC_DIR:-/opt/bivouac-dit}"
fi

MODE="install"
for arg in "$@"; do
  case "$arg" in
    --update|-u)    MODE="update" ;;
    --uninstall|-r) MODE="uninstall" ;;
    --help|-h)
      printf "Usage : sudo bash install.sh [--update | --uninstall]\n"
      exit 0
      ;;
  esac
done

# --- Détection de l'adresse IP locale et de l'environnement -------------------
detect_ip() {
  local ip=""
  if command -v hostname >/dev/null 2>&1; then
    ip="$(hostname -I 2>/dev/null | awk '{print $1}' || true)"
  fi
  if [ -z "$ip" ] && command -v ip >/dev/null 2>&1; then
    ip="$(ip route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="src") {print $(i+1); exit}}' || true)"
  fi
  printf "%s" "${ip:-ADRESSE-DE-LA-MACHINE}"
}

is_desktop_linux() {
  if [ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}${XDG_CURRENT_DESKTOP:-}" ]; then
    return 0
  fi
  if command -v systemctl >/dev/null 2>&1 && systemctl is-active --quiet display-manager 2>/dev/null; then
    return 0
  fi
  if command -v pgrep >/dev/null 2>&1 && pgrep -x 'cinnamon|gnome-shell|plasmashell|xfce4-session|mate-session|lxqt-session|wayfire|labwc|openbox' >/dev/null 2>&1; then
    return 0
  fi
  return 1
}

# --- Compte et dossier des disques USB (D-9.83) -------------------------------
# PC avec bureau : le bureau range les disques USB (/media/<compte> ou /run/media/<compte>) et l'utilisateur en reste
# maître. Bivouac-DIT les lit là, avec le compte de l'utilisateur. Sans bureau : règle udev, /mnt/disks, compte de l'image.
DESKTOP_DISKS="no"
RUN_UID="65532"
RUN_GID="100"
DISKS_DIR="/mnt/disks"
if [ "$TARGET_USER" != "root" ] && is_desktop_linux && command -v udisksctl >/dev/null 2>&1; then
  DESKTOP_DISKS="yes"
  RUN_UID="$(id -u "$TARGET_USER")"
  RUN_GID="$(id -g "$TARGET_USER")"
  if [ ! -d "/run/media/${TARGET_USER}" ] && command -v apt-get >/dev/null 2>&1; then
    DISKS_DIR="/media/${TARGET_USER}"
  else
    DISKS_DIR="/run/media/${TARGET_USER}"
  fi
fi

# --- Vérification / installation de Docker + Compose v2 -----------------------
install_docker_ubuntu_derivative() {
  local codename="$1"
  info "Distribution basée sur Ubuntu (${codename}) détectée : ajout du dépôt officiel Docker Ubuntu..."
  # Nettoyer un éventuel dépôt Docker cassé (ex. Debian trixie ajouté par erreur)
  rm -f /etc/apt/sources.list.d/docker.list /etc/apt/sources.list.d/docker.sources
  apt-get update -qq </dev/null
  DEBIAN_FRONTEND=noninteractive apt-get install -y -qq ca-certificates curl </dev/null
  install -m 0755 -d /etc/apt/keyrings
  curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
  chmod a+r /etc/apt/keyrings/docker.asc
  local arch
  arch="$(dpkg --print-architecture)"
  printf 'deb [arch=%s signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu %s stable\n' \
    "$arch" "$codename" > /etc/apt/sources.list.d/docker.list
  apt-get update -qq </dev/null
  DEBIAN_FRONTEND=noninteractive apt-get install -y -qq \
    docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin </dev/null
}

# Docker présent, Compose absent : on ajoute le seul paquet Compose, rien d'autre (aucun téléchargement hors du gestionnaire de paquets).
install_compose_only() {
  info "Installation de Docker Compose..."
  if command -v apt-get >/dev/null 2>&1; then
    apt-get update -qq </dev/null || true
    DEBIAN_FRONTEND=noninteractive apt-get install -y -qq docker-compose-plugin </dev/null >/dev/null 2>&1 || true
    if ! docker compose version >/dev/null 2>&1; then
      DEBIAN_FRONTEND=noninteractive apt-get install -y -qq docker-compose-v2 </dev/null >/dev/null 2>&1 || true
    fi
  fi
  if ! docker compose version >/dev/null 2>&1; then
    if command -v dnf >/dev/null 2>&1; then
      dnf install -y -q docker-compose-plugin </dev/null >/dev/null 2>&1 || true
    elif command -v yum >/dev/null 2>&1; then
      yum install -y -q docker-compose-plugin </dev/null >/dev/null 2>&1 || true
    fi
  fi
  if ! docker compose version >/dev/null 2>&1; then
    err "Docker est installé mais 'docker compose' ne répond pas."
    err "Essayez : sudo apt update && sudo apt install -y docker-compose-plugin"
    exit 1
  fi
}

ensure_docker() {
  if command -v docker >/dev/null 2>&1 && docker compose version >/dev/null 2>&1; then
    ok "Docker et Docker Compose sont déjà installés."
    return 0
  fi

  # Docker est là, seul Compose manque : on n'installe QUE Compose (réinstaller Docker redémarre le démon
  # et relance les autres conteneurs de la machine). Le service docker n'est jamais relancé ici.
  if command -v docker >/dev/null 2>&1; then
    install_compose_only
    ok "Docker Compose est installé et prêt."
    return 0
  fi

  info "Docker (avec Compose) est nécessaire pour faire tourner Bivouac-DIT."
  if ! ask_yes_no "Voulez-vous l'installer automatiquement maintenant ?" "O"; then
    err "Installation annulée. Installez Docker puis relancez ce script."
    exit 1
  fi

  # Contournement du bug get.docker.com sur les dérivés Ubuntu (Linux Mint, Pop!_OS, Zorin...)
  local os_id="" os_id_like="" ubuntu_codename=""
  if [ -r /etc/os-release ]; then
    os_id="$(. /etc/os-release && printf '%s' "${ID:-}")"
    os_id_like="$(. /etc/os-release && printf '%s' "${ID_LIKE:-}")"
    ubuntu_codename="$(. /etc/os-release && printf '%s' "${UBUNTU_CODENAME:-}")"
  fi

  if [ "$os_id" != "ubuntu" ] && [[ " ${os_id_like} " == *" ubuntu "* ]] && [ -n "$ubuntu_codename" ] && command -v apt-get >/dev/null 2>&1; then
    install_docker_ubuntu_derivative "$ubuntu_codename"
  else
    info "Installation officielle de Docker en cours (cela peut prendre 1 à 2 minutes)..."
    curl -fsSL https://get.docker.com | sh
  fi

  if command -v systemctl >/dev/null 2>&1; then
    systemctl enable --now docker >/dev/null 2>&1 || true
  fi

  if ! docker compose version >/dev/null 2>&1; then
    err "Docker est installé mais 'docker compose' ne répond pas."
    err "Essayez : sudo apt update && sudo apt install -y docker-compose-plugin"
    exit 1
  fi

  if [ "$TARGET_USER" != "root" ]; then
    usermod -aG docker "$TARGET_USER" 2>/dev/null || true
  fi
  ok "Docker est installé et prêt."
}

# --- Validation sécurisée d'un chemin de rushes -------------------------------
is_forbidden_path() {
  local p="${1%/}"
  [ -z "$p" ] && return 0 # "/"
  case "$p" in
    /bin|/boot|/dev|/etc|/home|/lib|/lib64|/mnt|/mnt/disks|/opt|/proc|/root|/run|/sbin|/srv|/sys|/tmp|/usr|/var)
      return 0 ;;
  esac
  return 1
}

# --- Disques non USB acceptés (D-9.88) -----------------------------------------
is_block_dev() { [ -b "$1" ]; } # (l'essai remplace cette fonction)
# Les UUID acceptés sont écrits dans la règle installée, une ligne chacun, avant le test ID_BUS.
accepted_uuids() {
  [ -f "$UDEV_RULE_DEST" ] || return 0
  sed -nE 's/^ENV\{ID_FS_UUID\}=="([A-Za-z0-9-]+)", GOTO="bivouac_disque"$/\1/p' "$UDEV_RULE_DEST"
}

# Taille lisible (unités décimales, comme sur les boîtes de disques) : 8000000000000 -> « 8 To ».
human_size() {
  awk -v b="$1" 'BEGIN {
    if (b >= 1e12) { v = b / 1e12; u = "To" } else if (b >= 1e9) { v = b / 1e9; u = "Go" } else { v = b / 1e6; u = "Mo" }
    s = sprintf("%.1f", v); sub(/\.0$/, "", s); sub(/\./, ",", s)
    printf "%s %s", s, u
  }'
}

human_fstype() {
  case "$1" in
    exfat) printf 'exFAT' ;;
    vfat)  printf 'FAT' ;;
    ntfs)  printf 'NTFS' ;;
    *)     printf '%s' "$1" ;;
  esac
}

# Disques (pas partitions) qui portent /, /boot, /boot/efi ou le swap, un par ligne. Code 1 si on n'a pas pu trouver celui de « / » :
# dans le doute, on ne propose rien.
system_disks() {
  local mp src dev found=0
  for mp in / /boot /boot/efi; do
    src="$(findmnt -rn -o SOURCE -T "$mp" 2>/dev/null | head -n 1 || true)"
    [ -n "$src" ] || continue
    src="${src%%\[*}"
    while read -r dev; do
      [ -n "$dev" ] || continue
      printf '%s\n' "$dev"
      [ "$mp" = "/" ] && found=1
    done < <(lsblk -srnpo NAME,TYPE "$src" 2>/dev/null | awk '$2=="disk"{print $1}')
  done
  if command -v swapon >/dev/null 2>&1; then
    while read -r src; do
      [ -n "$src" ] || continue
      while read -r dev; do
        [ -n "$dev" ] && printf '%s\n' "$dev"
      done < <(lsblk -srnpo NAME,TYPE "$src" 2>/dev/null | awk '$2=="disk"{print $1}')
    done < <(swapon --noheadings --raw --show=NAME 2>/dev/null || true)
  fi
  [ "$found" = "1" ]
}

# Partitions non USB qu'on peut proposer. Une ligne chacune : dev|uuid|nom|format|taille lisible.
# Jamais : disque du système, partition montée, membre RAID/LVM/chiffré, swap, EFI, étiquettes système, 0 octet, optique, loop/zram/ram.
list_other_partitions() {
  command -v lsblk >/dev/null 2>&1 || return 0
  command -v udevadm >/dev/null 2>&1 || return 0
  command -v findmnt >/dev/null 2>&1 || return 0
  local sysdisks
  sysdisks="$(system_disks)" || return 0

  local dev props bus usage label parttype uuid fstype bytes parent known
  known=" $(accepted_uuids | tr '\n' ' ') "
  while IFS= read -r dev; do
    is_block_dev "$dev" || continue
    case "${dev##*/}" in loop*|zram*|ram*|sr*|fd*|nbd*|md*|dm-*) continue ;; esac
    props="$(udevadm info --query=property --name="$dev" 2>/dev/null || true)"
    bus="$(printf '%s\n' "$props" | awk -F= '$1=="ID_BUS"{print $2; exit}')"
    usage="$(printf '%s\n' "$props" | awk -F= '$1=="ID_FS_USAGE"{print $2; exit}')"
    [ "$bus" != "usb" ] && [ "$usage" = "filesystem" ] || continue
    [ -z "$(printf '%s\n' "$props" | awk -F= '$1=="ID_CDROM"{print $2; exit}')" ] || continue

    fstype="$(printf '%s\n' "$props" | awk -F= '$1=="ID_FS_TYPE"{print $2; exit}')"
    case "$fstype" in
      ''|linux_raid_member|LVM2_member|crypto_LUKS|zfs_member|swap|swsuspend|isw_raid_member|ddf_raid_member|bcache) continue ;;
    esac
    label="$(printf '%s\n' "$props" | awk -F= '$1=="ID_FS_LABEL"{print $2; exit}')"
    case "$label" in
      rootfs|bootfs|system-boot|writable|cloudimg-rootfs|EFI|ESP) continue ;;
    esac
    parttype="$(printf '%s\n' "$props" | awk -F= '$1=="ID_PART_ENTRY_TYPE"{print $2; exit}')"
    case "$parttype" in
      c12a7328-f81f-11d2-ba4b-00a0c93ec93b|4f68bce3-e8cd-4db1-96e7-fbcaf984b709|b921b045-1df0-41c3-af44-4c6f280d3fae) continue ;;
    esac
    uuid="$(printf '%s\n' "$props" | awk -F= '$1=="ID_FS_UUID"{print $2; exit}')"
    [[ "$uuid" =~ ^[A-Za-z0-9-]+$ ]] || continue
    [[ "$known" == *" ${uuid} "* ]] && continue

    bytes="$(lsblk -bdnro SIZE "$dev" 2>/dev/null | head -n 1 || true)"
    [[ "$bytes" =~ ^[0-9]+$ ]] && [ "$bytes" -gt 0 ] || continue
    [ -z "$(findmnt -rn -o TARGET -S "$dev" 2>/dev/null | head -n 1 || true)" ] || continue
    parent="$(lsblk -dnro PKNAME "$dev" 2>/dev/null | head -n 1 || true)"
    [ -n "$parent" ] && parent="/dev/${parent}" || parent="$dev"
    case $'\n'"$sysdisks"$'\n' in *$'\n'"$parent"$'\n'*) continue ;; esac

    if [[ "$label" != [A-Za-z0-9]* ]]; then label="$uuid"; fi
    printf '%s|%s|%s|%s|%s\n' "$dev" "$uuid" "$label" "$(human_fstype "$fstype")" "$(human_size "$bytes")"
  done < <(lsblk -rnpo NAME,TYPE 2>/dev/null | awk '$2=="part" || $2=="disk" {print $1}')
}

# Pose la question pour chaque disque proposable. UUID acceptés : variable NEW_UUIDS (séparés par des espaces). Sans bureau seulement.
NEW_UUIDS=""
offer_non_usb_disks() {
  NEW_UUIDS=""
  [ "$DESKTOP_DISKS" = "yes" ] && return 0
  local dev uuid name fstype size
  while IFS='|' read -r -u 3 dev uuid name fstype size; do
    [ -n "$dev" ] || continue
    if ask_yes_no "${name} (${size}, ${fstype}) n'est pas branché en USB. L'utiliser pour Bivouac ?" "N"; then
      NEW_UUIDS="${NEW_UUIDS:+$NEW_UUIDS }${uuid}"
    fi
  done 3< <(list_other_partitions)
  return 0
}

# Recopie la règle téléchargée en y ajoutant les UUID acceptés : leurs lignes juste avant le test ID_BUS, l'étiquette juste après.
# build_udev_rule <règle téléchargée> <destination> <uuid...>
build_udev_rule() {
  local src="$1" dest="$2" line u
  shift 2
  if [ "$#" -eq 0 ] || ! grep -q '^ENV{ID_BUS}!="usb"' "$src"; then
    cp "$src" "$dest"
    return 0
  fi
  while IFS= read -r line || [ -n "$line" ]; do
    if [[ "$line" == 'ENV{ID_BUS}!="usb"'* ]]; then
      printf '%s\n' "# Disques non USB acceptés à l'installation (un par UUID) : ils passent le test USB."
      for u in "$@"; do
        printf 'ENV{ID_FS_UUID}=="%s", GOTO="bivouac_disque"\n' "$u"
      done
      printf '%s\n' "$line" 'LABEL="bivouac_disque"'
    else
      printf '%s\n' "$line"
    fi
  done < "$src" > "$dest"
}

# --- Détection des partitions USB (hors partitions système) -------------------
# Affiche une ligne par partition USB : dev|uuid|label|fstype|size|mountpoint
list_usb_partitions() {
  command -v lsblk >/dev/null 2>&1 || return 0
  command -v udevadm >/dev/null 2>&1 || return 0

  local dev props bus usage label parttype uuid fstype size mp extra
  extra="${BIVOUAC_EXTRA_UUIDS:-} $(accepted_uuids)"
  while IFS= read -r dev; do
    is_block_dev "$dev" || continue
    props="$(udevadm info --query=property --name="$dev" 2>/dev/null || true)"
    bus="$(printf '%s\n' "$props" | awk -F= '$1=="ID_BUS"{print $2; exit}')"
    usage="$(printf '%s\n' "$props" | awk -F= '$1=="ID_FS_USAGE"{print $2; exit}')"
    [ "$usage" = "filesystem" ] || continue
    if [ "$bus" != "usb" ]; then
      # Disque non USB accepté à l'installation (D-9.88) : reconnu par son UUID seulement.
      uuid="$(printf '%s\n' "$props" | awk -F= '$1=="ID_FS_UUID"{print $2; exit}')"
      [ -n "$uuid" ] && [[ " ${extra} " == *" ${uuid} "* ]] || continue
    fi

    label="$(printf '%s\n' "$props" | awk -F= '$1=="ID_FS_LABEL"{print $2; exit}')"
    case "$label" in
      rootfs|bootfs|system-boot|writable|cloudimg-rootfs|EFI|ESP) continue ;;
    esac
    # Partitions système (EFI, démarrage), exclues comme dans 99-bivouac-disques.rules
    parttype="$(printf '%s\n' "$props" | awk -F= '$1=="ID_PART_ENTRY_TYPE"{print $2; exit}')"
    case "$parttype" in
      c12a7328-f81f-11d2-ba4b-00a0c93ec93b|4f68bce3-e8cd-4db1-96e7-fbcaf984b709|b921b045-1df0-41c3-af44-4c6f280d3fae) continue ;;
    esac

    uuid="$(printf '%s\n' "$props" | awk -F= '$1=="ID_FS_UUID"{print $2; exit}')"
    fstype="$(printf '%s\n' "$props" | awk -F= '$1=="ID_FS_TYPE"{print $2; exit}')"
    size="$(lsblk -dnro SIZE "$dev" 2>/dev/null || echo "?")"
    mp="$(findmnt -rn -o TARGET -S "$dev" 2>/dev/null | head -n 1 || true)"

    # Ne jamais lister une partition système montée sur / ou /boot
    case "$mp" in
      /|/boot|/boot/*) continue ;;
    esac

    printf '%s|%s|%s|%s|%s|%s\n' "$dev" "$uuid" "$label" "$fstype" "$size" "$mp"
  done < <(lsblk -rnpo NAME,TYPE 2>/dev/null | awk '$2=="part" || $2=="disk" {print $1}')
}

# --- Attente d'un disque (Linux le vérifie avant de le monter : 11 s pour 8 To) ----
# wait_for_disk <périphérique> <nom> <dossier attendu> : 0 dès que le disque y est monté, 1 après 30 secondes.
wait_for_disk() {
  local dev="$1" name="$2" dir="$3" mp="" try
  printf "  Vérification du disque %s…\n" "$name"
  for try in {1..30}; do
    mp="$(findmnt -rn -o TARGET -S "$dev" 2>/dev/null | head -n 1 || true)"
    if [[ "$mp" == "$dir"/* ]]; then
      ok "${name} est maintenant prêt pour Bivouac."
      return 0
    fi
    # PC avec bureau : si le bureau ne l'a pas encore rangé, on le lui demande au nom de l'utilisateur.
    if [ "$DESKTOP_DISKS" = "yes" ] && [ -z "$mp" ] && [ "$try" -ge 3 ]; then
      runuser -u "$TARGET_USER" -- udisksctl mount -b "$dev" --no-user-interaction >/dev/null 2>&1 || true
    fi
    sleep 1
  done
  warn "Débranchez ${name} 3 secondes puis rebranchez-le."
  return 1
}

# --- Retrait de la règle udev : les disques de /mnt/disks sont démontés et rendus ---
# Affiche une ligne par disque démonté : périphérique|nom. Un disque occupé reste monté (code de retour 1).
remove_udev_rule() {
  local dev uuid label fstype size mp busy=0 extra
  # Les disques non USB acceptés (D-9.88) sont rendus comme les disques USB : on retient leurs UUID avant d'effacer la règle.
  extra="$(accepted_uuids | tr '\n' ' ')"
  rm -f "$UDEV_RULE_DEST"
  command -v udevadm >/dev/null 2>&1 || return 0
  udevadm control --reload >/dev/null 2>&1 || true
  while IFS='|' read -r -u 3 dev uuid label fstype size mp; do
    [[ "$mp" == /mnt/disks/* ]] || continue
    if umount "$dev" >/dev/null 2>&1; then
      rmdir "$(printf '%b' "$mp")" 2>/dev/null || true
      # « change » : le système oublie la consigne qui cachait ce disque au bureau.
      udevadm trigger --action=change "$dev" >/dev/null 2>&1 || true
      printf '%s|%s\n' "$dev" "${label:-${uuid:-$dev}}"
    else
      busy=1
    fi
  done 3< <(BIVOUAC_EXTRA_UUIDS="$extra" list_usb_partitions)
  udevadm settle --timeout=10 >/dev/null 2>&1 || true
  rmdir /mnt/disks 2>/dev/null || true
  return "$busy"
}

# --- PC avec bureau : reprendre une installation qui réservait les disques ----
# Les fichiers écrits par Bivouac (compte 65532) passent au compte de l'utilisateur ; leur contenu n'est jamais touché.
give_to_user() {
  chown -R --from=65532 "${RUN_UID}:${RUN_GID}" "$1/" 2>/dev/null || true
}

# À chaque mise à jour : un disque ext4 absent la fois d'avant retrouve aussi le bon compte (exFAT, FAT et NTFS n'en ont pas).
give_present_disks_to_user() {
  local fstype mp
  while IFS='|' read -r -u 3 _ _ _ fstype _ mp; do
    case "$fstype" in exfat|vfat|ntfs) continue ;; esac
    if [[ "$mp" == "$DISKS_DIR"/* ]]; then
      give_to_user "$(printf '%b' "$mp")"
    fi
  done 3< <(list_usb_partitions)
}

use_desktop_disks() {
  mkdir -p "$DISKS_DIR"
  [ -f "$UDEV_RULE_DEST" ] || return 0
  local dev name released mp
  released="$(remove_udev_rule || true)"
  while IFS='|' read -r -u 3 dev name; do
    [ -n "$dev" ] || continue
    wait_for_disk "$dev" "$name" "$DISKS_DIR" || true
  done 3<<< "$released"
  # Un disque occupé est resté dans /mnt/disks : le bureau le reprendra au prochain branchement.
  while IFS='|' read -r -u 3 dev _ name _ _ mp; do
    if [[ "$mp" == /mnt/disks/* ]]; then
      warn "Débranchez ${name:-$dev} 3 secondes puis rebranchez-le."
    fi
  done 3< <(list_usb_partitions)
  return 0
}

# La base de réglages (volume Docker) doit appartenir au compte qui fait tourner Bivouac-DIT.
own_appdata() {
  local data
  data="$(docker volume inspect -f '{{.Mountpoint}}' bivouac-dit_bivouac-appdata)"
  chown -R "${RUN_UID}:${RUN_GID}" "$data"
}

# --- Remontage des disques USB déjà montés ailleurs que /mnt/disks (sans bureau) ---
handle_already_mounted_usb() {
  local dev uuid label fstype size mp name

  # La liste arrive sur le canal 3 : les questions posées dans la boucle ne peuvent pas la consommer.
  while IFS='|' read -r -u 3 dev uuid label fstype size mp; do
    [ -n "$dev" ] || continue
    [ -n "$mp" ] || continue
    [[ "$mp" == /mnt/disks/* ]] && continue

    name="${label:-${uuid:-$dev}}"
    warn "Disque USB déjà monté ailleurs : ${name} (${mp})."
    printf "  Tant qu'il reste monté dans %s, Bivouac-DIT ne peut pas le voir.\n" "$mp"
    if ask_yes_no "Le démonter et le remonter dans /mnt/disks maintenant ?" "O"; then
      if umount "$dev" >/dev/null 2>&1; then
        udevadm trigger --action=add "$dev" >/dev/null 2>&1 || true
        wait_for_disk "$dev" "$name" /mnt/disks || true
      else
        warn "Impossible de démonter ${name} (un fichier est peut-être ouvert)."
        printf "  Débranchez-le 3 secondes puis rebranchez-le.\n"
      fi
    else
      printf "  Pensez à le débrancher 3 secondes puis le rebrancher.\n"
    fi
  done 3< <(list_usb_partitions)

  return 0
}

# --- Installation de la règle udev pour les disques USB (machine sans bureau) -
install_udev_usb() {
  if ! command -v udevadm >/dev/null 2>&1 || ! command -v systemd-mount >/dev/null 2>&1; then
    warn "systemd-mount ou udevadm est absent sur ce système : montage USB automatique ignoré."
    return 1
  fi

  info "Configuration du montage automatique des disques USB dans /mnt/disks..."
  mkdir -p /mnt/disks

  # Disques non USB : ceux déjà acceptés (relus dans la règle installée) et ceux que l'on accepte maintenant.
  local keep new u
  keep="$(accepted_uuids | tr '\n' ' ')"
  offer_non_usb_disks
  new="$NEW_UUIDS"

  local tmp_rule
  tmp_rule="$(mktemp)"
  curl -fsSL -o "$tmp_rule" "${RAW_BASE}/99-bivouac-disques.rules"

  # shellcheck disable=SC2086
  build_udev_rule "$tmp_rule" "$UDEV_RULE_DEST" $keep $new
  rm -f "$tmp_rule"
  chmod 644 "$UDEV_RULE_DEST"

  udevadm control --reload
  udevadm trigger --action=add --subsystem-match=block || true
  ok "Règle de montage USB activée (/mnt/disks)."

  # Un disque non USB accepté à l'instant, déjà branché : on attend qu'il soit monté, comme pour un disque USB.
  for u in $new; do
    local ndev
    ndev="$(blkid -U "$u" 2>/dev/null || true)"
    [ -n "$ndev" ] && wait_for_disk "$ndev" "$(blkid -s LABEL -o value "$ndev" 2>/dev/null || echo "$u")" /mnt/disks || true
  done

  # Détecter et proposer de remonter les disques USB déjà branchés avant l'installation
  handle_already_mounted_usb
  return 0
}

# --- Partages réseau SMB comme stockage (D-9.87) ------------------------------
# Tout est dans /etc/bivouac-dit (table au format fstab + un fichier de mot de passe par partage, lisible par root seul)
# et /mnt/bivouac-partages (un point de montage par partage). /etc/fstab n'est jamais touché.
SHARES_CONF_DIR="${BIVOUAC_CONF_DIR:-/etc/bivouac-dit}"
SHARES_MNT="${BIVOUAC_SHARES_MNT:-/mnt/bivouac-partages}"
SHARES_UNIT_DIR="${BIVOUAC_UNIT_DIR:-/etc/systemd/system}"
SHARES_TAB="${SHARES_CONF_DIR}/partages.fstab"
SHARES_CRED_DIR="${SHARES_CONF_DIR}/partages"

# Lecture d'un mot de passe sans écho.
ask_secret() {
  local prompt="$1" reply=""
  if [ -r /dev/tty ]; then
    printf "%s" "$prompt" >/dev/tty
    IFS= read -rs reply </dev/tty || true
    printf "\n" >/dev/tty
  else
    printf "%s" "$prompt"
    IFS= read -rs reply || true
    printf "\n"
  fi
  printf "%s" "$reply"
}

# Adresse saisie sous l'une des formes //hote/partage, smb://hote/partage, \\hote\partage, hote/partage
# -> affiche //hote/partage[/sous-dossier] ; code 1 s'il manque l'hôte ou le partage.
share_normalize_address() {
  local a="$1" host rest
  a="${a#"${a%%[![:space:]]*}"}"
  a="${a%"${a##*[![:space:]]}"}"
  case "$a" in
    [Ss][Mm][Bb]://*|[Cc][Ii][Ff][Ss]://*) a="${a#*://}" ;;
  esac
  a="${a//\\//}"
  while [[ "$a" == /* ]]; do a="${a#/}"; done
  while [[ "$a" == */ ]]; do a="${a%/}"; done
  while [[ "$a" == *//* ]]; do a="${a//\/\//\/}"; done
  [[ "$a" == */* ]] || return 1
  host="${a%%/*}"
  rest="${a#*/}"
  [ -n "$host" ] && [ -n "$rest" ] || return 1
  [[ "$host" =~ ^[A-Za-z0-9._-]+$ ]] || return 1
  [[ "$rest" =~ [[:cntrl:]] ]] && return 1
  case "/${rest}/" in
    */../*|*/./*) return 1 ;;
  esac
  printf '//%s/%s' "$host" "$rest"
}

# Chemin écrit dans la table fstab : les espaces s'écrivent \040.
share_fstab_escape() {
  local s="$1"
  s="${s// /\\040}"
  printf '%s' "$s"
}

# Nom du partage = dernier élément de l'adresse, réduit à lettres, chiffres, point, tiret et tiret bas.
share_make_name() {
  local n="${1##*/}"
  n="$(printf '%s' "$n" | sed -E 's/[^A-Za-z0-9._-]+/-/g; s/^[^A-Za-z0-9]+//; s/-+$//' | cut -c1-40)"
  printf '%s' "${n:-partage}"
}

# Nom déjà donné à cette adresse (même nom : on remplace), sinon nom libre (-2, -3...).
share_pick_name() {
  local addr="$1" base="$2" esc existing n cand
  esc="$(share_fstab_escape "$addr")"
  if [ -f "$SHARES_TAB" ]; then
    existing="$(A="$esc" P="${SHARES_MNT}/" awk '$1==ENVIRON["A"] && index($2,ENVIRON["P"])==1 {print substr($2,length(ENVIRON["P"])+1); exit}' "$SHARES_TAB" || true)"
    if [ -n "$existing" ]; then
      printf '%s' "$existing"
      return 0
    fi
  fi
  cand="$base"
  n=2
  while [ -f "$SHARES_TAB" ] && MP="${SHARES_MNT}/${cand}" awk '$2==ENVIRON["MP"] {f=1} END {exit !f}' "$SHARES_TAB"; do
    cand="${base}-${n}"
    n=$((n + 1))
  done
  printf '%s' "$cand"
}

# Ligne de la table : share_fstab_line <adresse> <nom> <guest|login>
share_fstab_line() {
  local addr="$1" name="$2" mode="$3" auth
  if [ "$mode" = "guest" ]; then
    auth="guest"
  else
    auth="credentials=${SHARES_CRED_DIR}/${name}.cred"
  fi
  printf '%s %s/%s cifs %s,uid=%s,gid=%s,file_mode=0664,dir_mode=0775,nosuid,nodev,noexec,iocharset=utf8,_netdev,nofail 0 0\n' \
    "$(share_fstab_escape "$addr")" "$SHARES_MNT" "$name" "$auth" "$RUN_UID" "$RUN_GID"
}

# Message de mount.cifs -> phrase claire (le message brut si on ne le reconnaît pas).
share_explain_error() {
  local raw="$1" low
  low="${raw,,}"
  case "$low" in
    *"error(13)"*|*"permission denied"*)
      printf '%s' "Utilisateur ou mot de passe refusé." ;;
    *"error(2)"*|*"no such file"*)
      printf '%s' "Partage introuvable." ;;
    *"error(112)"*|*"error(113)"*|*"host is down"*|*"no route"*|*"could not resolve"*)
      printf '%s' "Ordinateur injoignable : vérifiez l'adresse." ;;
    *"error(95)"*)
      printf '%s' "Version de SMB trop ancienne." ;;
    *)
      if [ -n "$raw" ]; then
        printf '%s' "$raw"
      else
        printf '%s' "Branchement impossible."
      fi ;;
  esac
}

shares_table_has_lines() {
  [ -f "$SHARES_TAB" ] && grep -qE '^[^#[:space:]]' "$SHARES_TAB"
}

# mount.cifs est nécessaire : on installe cifs-utils si possible, sinon on renonce au partage.
ensure_cifs_utils() {
  if command -v mount.cifs >/dev/null 2>&1 || [ -x /sbin/mount.cifs ] || [ -x /usr/sbin/mount.cifs ]; then
    return 0
  fi
  info "Installation de cifs-utils..."
  if command -v apt-get >/dev/null 2>&1; then
    DEBIAN_FRONTEND=noninteractive apt-get install -y -qq cifs-utils </dev/null >/dev/null 2>&1 \
      || { apt-get update -qq </dev/null >/dev/null 2>&1 && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq cifs-utils </dev/null >/dev/null 2>&1; } \
      || true
  elif command -v dnf >/dev/null 2>&1; then
    dnf install -y -q cifs-utils </dev/null >/dev/null 2>&1 || true
  elif command -v zypper >/dev/null 2>&1; then
    zypper --non-interactive install cifs-utils </dev/null >/dev/null 2>&1 || true
  elif command -v pacman >/dev/null 2>&1; then
    pacman -S --noconfirm --needed cifs-utils </dev/null >/dev/null 2>&1 || true
  fi
  if command -v mount.cifs >/dev/null 2>&1 || [ -x /sbin/mount.cifs ] || [ -x /usr/sbin/mount.cifs ]; then
    ok "cifs-utils installé."
    return 0
  fi
  warn "cifs-utils impossible à installer : partage réseau ignoré."
  return 1
}

# Le montage demande le module noyau nls_utf8 (noms accentués). Le noyau Ubuntu des machines virtuelles
# (linux-image-virtual) ne l'a pas : il est dans linux-modules-extra-<noyau>. Sans lui, le montage échoue
# avec le message brut de mount.cifs. Limite : le paquet vise le noyau en cours ; après une mise à jour du
# noyau, relancer l'installeur (sauf si le système a linux-image-generic, qui l'apporte seul).
ensure_nls_utf8() {
  modprobe -n -q nls_utf8 >/dev/null 2>&1 && return 0
  command -v apt-get >/dev/null 2>&1 || return 0
  info "Installation de linux-modules-extra..."
  DEBIAN_FRONTEND=noninteractive apt-get install -y -qq "linux-modules-extra-$(uname -r)" </dev/null >/dev/null 2>&1 \
    || { apt-get update -qq </dev/null >/dev/null 2>&1 \
         && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq "linux-modules-extra-$(uname -r)" </dev/null >/dev/null 2>&1; } \
    || true
  return 0
}

# Unités systemd : un minuteur rebranche les partages au démarrage, puis toutes les minutes (NAS allumé plus tard).
write_shares_units() {
  local mount_bin
  mount_bin="$(command -v mount || echo /usr/bin/mount)"
  mkdir -p "$SHARES_UNIT_DIR"
  cat > "${SHARES_UNIT_DIR}/bivouac-partages.service" <<UNIT
[Unit]
Description=Bivouac-DIT : branche les partages réseau
After=network-online.target
Wants=network-online.target

[Service]
Type=oneshot
TimeoutStartSec=120
ExecStart=-${mount_bin} --all --fstab ${SHARES_TAB}
UNIT
  cat > "${SHARES_UNIT_DIR}/bivouac-partages.timer" <<UNIT
[Unit]
Description=Bivouac-DIT : rebranche les partages réseau

[Timer]
OnBootSec=20s
OnUnitActiveSec=60s

[Install]
WantedBy=timers.target
UNIT
  chmod 644 "${SHARES_UNIT_DIR}/bivouac-partages.service" "${SHARES_UNIT_DIR}/bivouac-partages.timer"
}

enable_shares_timer() {
  write_shares_units
  if command -v systemctl >/dev/null 2>&1; then
    systemctl daemon-reload >/dev/null 2>&1 || true
    if ! systemctl enable --now bivouac-partages.timer >/dev/null 2>&1; then
      warn "Le partage ne se rebranchera pas seul au redémarrage."
    fi
  else
    warn "Le partage ne se rebranchera pas seul au redémarrage."
  fi
}

# Mot de passe dans un fichier que root seul lit.
share_write_cred() {
  local name="$1" user="$2" pw="$3" domain="$4" f
  f="${SHARES_CRED_DIR}/${name}.cred"
  (
    umask 077
    {
      printf 'username=%s\n' "$user"
      printf 'password=%s\n' "$pw"
      [ -z "$domain" ] || printf 'domain=%s\n' "$domain"
    } > "$f"
  )
  chmod 600 "$f"
}

# Écrit (ou remplace) la ligne du partage dans la table.
share_table_put() {
  local name="$1" line="$2" tmp
  tmp="$(mktemp "${SHARES_TAB}.XXXXXX")"
  if [ -f "$SHARES_TAB" ]; then
    MP="${SHARES_MNT}/${name}" awk '$2!=ENVIRON["MP"]' "$SHARES_TAB" > "$tmp" || true
  fi
  printf '%s\n' "$line" >> "$tmp"
  chmod 644 "$tmp"
  mv -f "$tmp" "$SHARES_TAB"
}

# Retire un partage : sa ligne, son fichier de mot de passe et son point de montage (rien d'autre).
share_remove() {
  local name="${1:?}" tmp
  if [ -f "$SHARES_TAB" ]; then
    tmp="$(mktemp "${SHARES_TAB}.XXXXXX")"
    MP="${SHARES_MNT}/${name}" awk '$2!=ENVIRON["MP"]' "$SHARES_TAB" > "$tmp" || true
    chmod 644 "$tmp"
    mv -f "$tmp" "$SHARES_TAB"
  fi
  rm -f "${SHARES_CRED_DIR:?}/${name:?}.cred"
  if ! mountpoint -q "${SHARES_MNT}/${name}" 2>/dev/null; then
    rmdir "${SHARES_MNT}/${name}" 2>/dev/null || true
  fi
}

# Pose les questions, écrit la table, essaie de brancher. Code 0 : partage branché.
add_network_share() {
  ensure_cifs_utils || return 1
  ensure_nls_utf8

  local raw addr user="" domain="" pw="" mode="login" base name mp out
  info "Ajout d'un partage réseau (SMB)."
  while true; do
    raw="$(ask "Adresse (ex. //192.168.1.20/rushes) : ")"
    if addr="$(share_normalize_address "$raw")"; then
      break
    fi
    err "Adresse incomplète (ex. //192.168.1.20/rushes)."
    ask_yes_no "Réessayer ?" "O" || return 1
  done

  user="$(ask "Utilisateur (vide si invité) : ")"
  if [ -z "$user" ]; then
    mode="guest"
  else
    if [[ "$user" == *\\* ]]; then
      domain="${user%%\\*}"
      user="${user#*\\}"
    fi
    pw="$(ask_secret "Mot de passe : ")"
  fi

  base="$(share_make_name "$addr")"
  name="$(share_pick_name "$addr" "$base")"
  mp="${SHARES_MNT}/${name}"

  # Même adresse déjà branchée : on la libère pour que le nouveau mot de passe serve.
  if mountpoint -q "$mp" 2>/dev/null && ! umount "$mp" 2>/dev/null; then
    err "Partage ${name} occupé : lancez sudo docker stop bivouac-dit, puis recommencez."
    return 1
  fi

  install -d -m 0755 "$SHARES_CONF_DIR" "$SHARES_MNT" "$mp"
  install -d -m 0700 "$SHARES_CRED_DIR"
  if [ "$mode" = "login" ]; then
    share_write_cred "$name" "$user" "$pw" "$domain"
  fi
  share_table_put "$name" "$(share_fstab_line "$addr" "$name" "$mode")"

  while true; do
    if out="$(mount --fstab "$SHARES_TAB" "$mp" 2>&1 </dev/null)"; then
      break
    fi
    err "$(share_explain_error "$out")"
    if ! ask_yes_no "Réessayer ?" "O"; then
      share_remove "$name"
      return 1
    fi
    if [ "$mode" = "login" ] && [[ "${out,,}" == *"permission denied"* || "$out" == *"error(13)"* ]]; then
      pw="$(ask_secret "Mot de passe : ")"
      share_write_cred "$name" "$user" "$pw" "$domain"
    fi
  done

  ok "Partage ${name} branché."
  enable_shares_timer
  return 0
}

# Questions en boucle : un partage, puis « un autre ? ».
add_network_shares_loop() {
  while true; do
    add_network_share || true
    ask_yes_no "Ajouter un autre partage ?" "N" || break
  done
}

# Le Compose doit donner /shares au conteneur dès qu'un partage existe (rien d'autre n'est changé).
ensure_shares_in_compose() {
  local f="$1" line
  line="      - ${SHARES_MNT}:/shares:rslave"
  shares_table_has_lines || return 0
  [ -f "$f" ] || return 0
  if grep -qxF "$line" "$f"; then
    return 0
  fi
  sed -i "s|^      - bivouac-appdata:/appdata\$|&\n${line}|" "$f"
  if ! grep -qxF "$line" "$f"; then
    warn "Ajoutez à « volumes » dans ${f} : ${line#      }"
  fi
}

# Désinstallation : débranche et retire seulement ce que l'installeur a créé (jamais rien dans un partage).
remove_network_shares() {
  [ -f "$SHARES_TAB" ] || return 0
  info "Retrait des partages réseau..."
  if command -v systemctl >/dev/null 2>&1; then
    systemctl disable --now bivouac-partages.timer >/dev/null 2>&1 || true
    systemctl stop bivouac-partages.service >/dev/null 2>&1 || true
  fi
  local mp name
  while IFS= read -r -u 3 mp; do
    mp="$(printf '%b' "$mp")"
    [[ "$mp" == "${SHARES_MNT}/"* ]] || continue
    name="${mp#"${SHARES_MNT}"/}"
    [ -n "$name" ] || continue
    if mountpoint -q "$mp" 2>/dev/null; then
      umount -l "$mp" >/dev/null 2>&1 || true
    fi
    rm -f "${SHARES_CRED_DIR:?}/${name:?}.cred"
    if ! mountpoint -q "$mp" 2>/dev/null; then
      rmdir "$mp" 2>/dev/null || true
    fi
  done 3< <(awk '$1 !~ /^#/ && NF >= 2 {print $2}' "$SHARES_TAB")
  rm -f "${SHARES_UNIT_DIR:?}/bivouac-partages.service" "${SHARES_UNIT_DIR:?}/bivouac-partages.timer" "${SHARES_TAB:?}"
  rmdir "$SHARES_MNT" "$SHARES_CRED_DIR" "$SHARES_CONF_DIR" 2>/dev/null || true
  if command -v systemctl >/dev/null 2>&1; then
    systemctl daemon-reload >/dev/null 2>&1 || true
  fi
  ok "Partages réseau débranchés, rien n'est effacé."
}

# --- Mise à jour --------------------------------------------------------------
do_update() {
  if [ ! -f "${INSTALL_DIR}/docker-compose.yml" ]; then
    err "Aucune installation trouvée dans ${INSTALL_DIR}."
    err "Si vous avez installé Bivouac-DIT ailleurs, relancez avec : BIVOUAC_DIR=/votre/dossier sudo -E bash ..."
    exit 1
  fi

  info "Mise à jour de Bivouac-DIT (${INSTALL_DIR})..."
  (cd "$INSTALL_DIR" && docker compose stop)

  # Sauvegarde des réglages (/appdata)
  local vol_name
  vol_name="$(docker volume ls --format '{{.Name}}' | grep -E '(^|_)bivouac-appdata$' | head -n 1 || true)"
  if [ -n "$vol_name" ]; then
    local backup_base="${TARGET_HOME:-/root}"
    local backup_dir="${backup_base}/bivouac-sauvegarde-$(date +%F-%H%M)"
    info "Sauvegarde de vos réglages et de la base dans ${backup_dir}..."
    mkdir -p "$backup_dir"
    if docker run --rm --volume "${vol_name}:/appdata:ro" --volume "${backup_dir}:/out" alpine cp -a /appdata /out; then
      if [ "$TARGET_USER" != "root" ]; then
        chown -R "${TARGET_USER}:${TARGET_GROUP}" "$backup_dir" 2>/dev/null || true
      fi
      ok "Sauvegarde réussie : ${backup_dir}"
    else
      warn "Impossible de sauvegarder automatiquement (image alpine non téléchargeable hors-ligne ?)."
      if ! ask_yes_no "Continuer la mise à jour sans nouvelle sauvegarde ?" "N"; then
        (cd "$INSTALL_DIR" && docker compose up -d)
        exit 1
      fi
    fi
  fi

  info "Téléchargement de la dernière version..."
  if ! (cd "$INSTALL_DIR" && docker compose pull); then
    # Sans Internet : l'ancienne version repart.
    (cd "$INSTALL_DIR" && docker compose up -d)
    exit 1
  fi

  # PC avec bureau installé avant la 0.20.2 : les disques étaient réservés à Bivouac, on les rend au bureau.
  if [ "$DESKTOP_DISKS" = "yes" ] && grep -qx '      - /mnt/disks:/disks:rslave' "${INSTALL_DIR}/docker-compose.yml"; then
    (cd "$INSTALL_DIR" && docker compose down)
    use_desktop_disks
    local main_dir
    main_dir="$(sed -nE 's|^      - "?([^"#]*):/main"?$|\1|p' "${INSTALL_DIR}/docker-compose.yml")"
    [ -n "$main_dir" ] && give_to_user "$main_dir"
    own_appdata
    sed -i \
      -e "s|^      - /mnt/disks:/disks:rslave\$|      - \"${DISKS_DIR}:/disks:rslave\"|" \
      -e "s|^    container_name: bivouac-dit\$|&\n    user: \"${RUN_UID}:${RUN_GID}\"|" \
      "${INSTALL_DIR}/docker-compose.yml"
  fi
  [ "$DESKTOP_DISKS" = "yes" ] && grep -q '^    user: ' "${INSTALL_DIR}/docker-compose.yml" && give_present_disks_to_user
  ensure_shares_in_compose "${INSTALL_DIR}/docker-compose.yml"
  (cd "$INSTALL_DIR" && docker compose up -d)

  local ip
  ip="$(detect_ip)"
  printf "\n============================================================\n"
  ok "Bivouac-DIT est à jour et redémarré !"
  printf "   Interface web : http://%s:47100\n" "$ip"
  printf "============================================================\n\n"
}

# --- Désinstallation propre (ne touche jamais aux rushes) ---------------------
do_uninstall() {
  printf "\n============================================================\n"
  printf "   Désinstallation de Bivouac-DIT\n"
  printf "   Vos dossiers et disques de rushes ne seront JAMAIS touchés.\n"
  printf "============================================================\n\n"

  if ! ask_yes_no "Confirmer la désinstallation de Bivouac-DIT ?" "N"; then
    printf "Annulé.\n"
    exit 0
  fi

  if command -v docker >/dev/null 2>&1; then
    if [ -f "${INSTALL_DIR}/docker-compose.yml" ]; then
      info "Arrêt et suppression du conteneur..."
      (cd "$INSTALL_DIR" && docker compose down) || true
    elif docker ps -a --format '{{.Names}}' 2>/dev/null | grep -qx 'bivouac-dit'; then
      info "Arrêt et suppression du conteneur..."
      docker rm -f bivouac-dit >/dev/null || true
    fi
  fi

  remove_network_shares

  if [ -f "$UDEV_RULE_DEST" ]; then
    info "Retrait de la règle de montage USB..."
    if remove_udev_rule >/dev/null; then
      ok "Règle USB retirée (vos disques USB reviennent au comportement normal)."
    else
      ok "Règle USB retirée (vos disques USB reviennent au comportement normal au prochain branchement)."
    fi
  fi

  if command -v docker >/dev/null 2>&1; then
    local vol_name
    vol_name="$(docker volume ls --format '{{.Name}}' 2>/dev/null | grep -E '(^|_)bivouac-appdata$' | head -n 1 || true)"
    if [ -n "$vol_name" ] || [ -d "$INSTALL_DIR" ]; then
      if ask_yes_no "Supprimer aussi la base de réglages (${vol_name:-appdata}) et ${INSTALL_DIR}/docker-compose.yml ? (Vos rushes restent intacts)" "N"; then
        if [ -n "$vol_name" ]; then
          docker volume rm "$vol_name" >/dev/null 2>&1 || true
        fi
        # Jamais de suppression récursive : le dossier peut contenir des rushes (ex. ~/bivouac/rushes).
        rm -f "${INSTALL_DIR}/docker-compose.yml"
        rmdir "$INSTALL_DIR" 2>/dev/null || true
        if [ -d "$INSTALL_DIR" ]; then
          ok "Réglages supprimés. ${INSTALL_DIR} contient d'autres fichiers : il est conservé."
        else
          ok "Réglages et dossier de configuration supprimés."
        fi
      else
        ok "Réglages conservés."
      fi
    fi

    if docker images -q ghcr.io/remichapeaublanc/bivouac-dit 2>/dev/null | grep -q .; then
      if ask_yes_no "Supprimer aussi l'image Docker téléchargée ?" "O"; then
        docker rmi ghcr.io/remichapeaublanc/bivouac-dit:latest >/dev/null 2>&1 || true
        ok "Image Docker supprimée."
      fi
    fi
  fi

  printf "\n============================================================\n"
  ok "Bivouac-DIT est désinstallé. Vos rushes sont intacts."
  printf "   Une petite étiquette Bivouac (.bivouac-principal) reste sur le disque des rushes. Elle ne gêne rien.\n"
  printf "   (Docker n'est pas désinstallé au cas où d'autres logiciels l'utilisent.)\n"
  printf "============================================================\n\n"
}

# Menu « installation existante » : ajoute des partages ; le conteneur n'est recréé que si le Compose a changé.
add_shares_to_existing() {
  add_network_shares_loop
  if shares_table_has_lines; then
    ensure_shares_in_compose "${INSTALL_DIR}/docker-compose.yml"
    (cd "$INSTALL_DIR" && docker compose up -d)
    ok "Partages réseau prêts."
  fi
}

# Le serveur déjà installé a-t-il son code administrateur ? Preuve : sa page /login répond 200 (en attente de
# l'assistant, ou en secours, elle renvoie ailleurs). Injoignable ou doute : non, donc la fin d'une première installation.
server_is_configured() {
  local code
  code="$(curl -s -o /dev/null -m 5 -w '%{http_code}' "http://127.0.0.1:47100/login" 2>/dev/null || true)"
  [ "$code" = "200" ]
}

shares_count() {
  if [ -f "$SHARES_TAB" ]; then grep -cE '^[^#[:space:]]' "$SHARES_TAB" || true; else echo 0; fi
}

# Fin de l'installation : première installation, ou « Reconfigurer » d'un serveur dont le code est gardé.
# print_final_message <reconfigure oui|non> <ip> <dossier des rushes ou vide> <stockage ajouté oui|non>
print_final_message() {
  local reconfigure="$1" ip="$2" rushes="$3" added="$4"
  printf "👉 Ouvrez cette adresse dans votre navigateur"
  if [ "$reconfigure" = "oui" ]; then
    printf " :\n\n   http://%s:47100\n\n" "$ip"
    printf "Votre code et vos réglages sont gardés.\n"
    if [ "$added" = "oui" ]; then
      printf "Pour utiliser le disque ou le partage ajouté : Réglages › Stockages.\n"
    fi
  else
    printf " (dans les 30 minutes) :\n\n   http://%s:47100\n\n" "$ip"
    printf "Ensuite :\n"
    printf "  1. Choisissez votre code administrateur (4 caractères minimum) et notez-le.\n"
    if [ -n "$rushes" ]; then
      printf "  2. Dans l'assistant, sélectionnez /main comme dossier des rushes.\n"
    else
      printf "  2. Branchez votre disque USB puis choisissez-le dans l'assistant.\n"
      printf "     (Si le disque est formaté en ext4 : sudo chown %s:%s %s/NOM-DU-DISQUE)\n" "$RUN_UID" "$RUN_GID" "$DISKS_DIR"
      if [ "$DESKTOP_DISKS" = "yes" ]; then
        printf "     Après un redémarrage, ouvrez votre session : vos disques USB reviennent à ce moment-là.\n"
      fi
    fi
  fi
}

# --- Installation guidée ------------------------------------------------------
do_install() {
  printf "\n============================================================\n"
  printf "   Installation de Bivouac-DIT (Linux / Raspberry Pi)\n"
  printf "============================================================\n"

  ensure_docker

  local reconfigure="non"
  if [ -f "${INSTALL_DIR}/docker-compose.yml" ]; then
    info "Une installation existe déjà dans ${INSTALL_DIR}."
    printf "  1) Mettre à jour Bivouac-DIT (recommandé — garde vos réglages)\n"
    printf "  2) Reconfigurer l'installation\n"
    printf "  3) Ajouter un partage réseau\n"
    printf "  4) Désinstaller Bivouac-DIT\n"
    printf "  5) Annuler\n"
    local choice
    choice="$(ask "Votre choix [1] : ")"
    choice="${choice:-1}"
    case "$choice" in
      1) do_update; exit 0 ;;
      2) server_is_configured && reconfigure="oui" ;;
      3) add_shares_to_existing; exit 0 ;;
      4) do_uninstall; exit 0 ;;
      *) printf "Annulé.\n"; exit 0 ;;
    esac
  fi

  # 1. Choix du stockage des rushes
  info "Où souhaitez-vous stocker vos rushes principaux ?"
  printf "  1) Dans un dossier sur un gros disque interne (ex. /mnt/disque/rushes)\n"
  printf "  2) Sur un disque dur externe USB (recommandé sur Raspberry Pi)\n"
  local storage_choice
  storage_choice="$(ask "Votre choix [1/2] : ")"

  local rushes_path=""
  local enable_usb="no"
  local added="non"

  case "$storage_choice" in
    2)
      enable_usb="yes"
      added="oui"
      ok "Vous choisirez votre disque USB directement dans l'assistant web au premier démarrage."
      ;;
    *)
      while true; do
        rushes_path="$(ask "Chemin complet du dossier des rushes (ex. /mnt/disque/rushes) : ")"
        rushes_path="${rushes_path%/}"
        if [[ "$rushes_path" != /* ]]; then
          err "Le chemin doit commencer par / (exemple : /mnt/disque/rushes)."
          continue
        fi
        if is_forbidden_path "$rushes_path"; then
          err "Ce chemin est un dossier système protégé. Choisissez un sous-dossier dédié (ex. /mnt/disque/rushes)."
          continue
        fi

        # Prévenir si le dossier est sur le disque système / carte SD
        local probe="$rushes_path"
        while [ ! -e "$probe" ] && [ "$probe" != "/" ]; do
          probe="$(dirname "$probe")"
        done
        local mount_target
        mount_target="$(df -P "$probe" 2>/dev/null | awk 'NR==2 {print $6}' || true)"
        if [ "$mount_target" = "/" ]; then
          local avail
          avail="$(df -h "$probe" 2>/dev/null | awk 'NR==2 {print $4}' || echo "?")"
          warn "Attention : ${rushes_path} se trouve sur le disque système / la carte SD (espace libre : ${avail})."
          warn "Un tournage remplit très vite le disque système."
          if ! ask_yes_no "Voulez-vous vraiment utiliser ce dossier malgré tout ?" "N"; then
            continue
          fi
        fi

        if [ -d "$rushes_path" ] && [ -n "$(ls -A "$rushes_path" 2>/dev/null || true)" ]; then
          warn "Le dossier ${rushes_path} contient déjà des fichiers. Il est recommandé d'utiliser un dossier vide."
          if ! ask_yes_no "Continuer quand même avec ${rushes_path} ?" "N"; then
            continue
          fi
        fi

        mkdir -p "$rushes_path"
        # PC avec bureau : le compte du dossier change plus bas, une fois l'ancien serveur arrêté.
        [ "$DESKTOP_DISKS" = "yes" ] || chown "${RUN_UID}:${RUN_GID}" "$rushes_path"
        ok "Dossier prêt et autorisé pour Bivouac-DIT : ${rushes_path}"
        added="oui"
        break
      done

      info "Disques externes USB (pour les copies de sauvegarde ou cartes)"
      if ask_yes_no "Activer la détection automatique des disques USB branchés ?" "O"; then
        enable_usb="yes"
      fi
      ;;
  esac

  # 2. Disques USB : laissés au bureau s'il y en a un, sinon règle udev
  local mount_disks_in_compose="no"
  if [ "$DESKTOP_DISKS" = "yes" ]; then
    if docker inspect bivouac-dit >/dev/null 2>&1; then
      docker pull ghcr.io/remichapeaublanc/bivouac-dit:latest
      docker stop -t 40 bivouac-dit >/dev/null
      docker rm bivouac-dit >/dev/null
    fi
    if [ -n "$rushes_path" ]; then
      give_to_user "$rushes_path"
      chown "${RUN_UID}:${RUN_GID}" "$rushes_path"
    fi
    use_desktop_disks
    give_present_disks_to_user
    mount_disks_in_compose="$enable_usb"
  elif [ "$enable_usb" = "yes" ]; then
    if install_udev_usb; then
      mount_disks_in_compose="yes"
    fi
  fi

  # 2 bis. Partages réseau (NAS, autre ordinateur)
  local shares_before
  shares_before="$(shares_count)"
  if ask_yes_no "Ajouter un partage réseau comme stockage ?" "N"; then
    add_network_shares_loop
    [ "$(shares_count)" -gt "$shares_before" ] && added="oui"
  fi

  # 3. Génération du docker-compose.yml
  info "Création de la configuration dans ${INSTALL_DIR}/docker-compose.yml..."
  mkdir -p "$INSTALL_DIR"

  {
    cat <<'EOF'
# Généré par l'assistant d'installation Bivouac-DIT
name: bivouac-dit

services:
  bivouac-dit:
    image: ghcr.io/remichapeaublanc/bivouac-dit:latest
    container_name: bivouac-dit
EOF
    if [ "$DESKTOP_DISKS" = "yes" ]; then
      printf '    user: "%s:%s"\n' "$RUN_UID" "$RUN_GID"
    fi
    cat <<'EOF'
    network_mode: host
    read_only: true
    cap_drop: [ALL]
    security_opt: ["no-new-privileges:true"]
    restart: unless-stopped
    stop_grace_period: 40s
    logging:
      driver: json-file
      options:
        max-size: 10m
        max-file: "3"
    volumes:
      - bivouac-appdata:/appdata
EOF
    if [ -n "$rushes_path" ]; then
      printf '      - "%s:/main"\n' "$rushes_path"
    fi
    if [ "$mount_disks_in_compose" = "yes" ]; then
      if [ "$DESKTOP_DISKS" = "yes" ]; then
        printf '      - "%s:/disks:rslave"\n' "$DISKS_DIR"
      else
        printf '      - /mnt/disks:/disks:rslave\n'
      fi
    fi
    if shares_table_has_lines; then
      printf '      - %s:/shares:rslave\n' "$SHARES_MNT"
    fi
    cat <<'EOF'

volumes:
  bivouac-appdata:
EOF
  } > "${INSTALL_DIR}/docker-compose.yml"

  if [ "$TARGET_USER" != "root" ]; then
    chown -R "${TARGET_USER}:${TARGET_GROUP}" "$INSTALL_DIR" 2>/dev/null || true
  fi
  ok "Configuration écrite : ${INSTALL_DIR}/docker-compose.yml"

  # 4. Téléchargement et démarrage
  info "Téléchargement et démarrage de Bivouac-DIT..."
  (cd "$INSTALL_DIR" && docker compose pull && docker compose create)
  own_appdata
  (cd "$INSTALL_DIR" && docker compose up -d)

  # 5. Vérification rapide
  sleep 2
  local state
  state="$(docker inspect -f '{{.State.Status}}' bivouac-dit 2>/dev/null || echo "inconnu")"
  local ip
  ip="$(detect_ip)"

  printf "\n============================================================\n"
  if [ "$state" = "running" ]; then
    ok "Bivouac-DIT est installé et démarré !"
  else
    warn "Le conteneur a été créé (état : ${state}). Vérifiez les logs avec : sudo docker logs bivouac-dit"
  fi
  printf "============================================================\n\n"
  print_final_message "$reconfigure" "$ip" "$rushes_path" "$added"
  printf "\nDossier d'installation : %s\n" "$INSTALL_DIR"
  printf "Mettre à jour : curl -fsSL %s/install.sh | sudo bash -s -- --update\n" "$RAW_BASE"
  printf "Désinstaller  : curl -fsSL %s/install.sh | sudo bash -s -- --uninstall\n\n" "$RAW_BASE"
}

if [ "${BIVOUAC_SOURCE_ONLY:-}" = "1" ]; then
  return 0 2>/dev/null || exit 0
fi

case "$MODE" in
  update)    do_update ;;
  uninstall) do_uninstall ;;
  *)         do_install ;;
esac
