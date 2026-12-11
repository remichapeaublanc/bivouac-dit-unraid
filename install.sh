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
if [ "$(uname -s)" != "Linux" ]; then
  err "Ce script est prévu pour Linux et Raspberry Pi."
  err "Pour Mac ou Windows, suivez le guide Docker Desktop (docs/mac-windows.md)."
  exit 1
fi

if [ "${EUID:-$(id -u)}" -ne 0 ]; then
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

# --- Vérification / installation de Docker + Compose v2 -----------------------
install_docker_ubuntu_derivative() {
  local codename="$1"
  info "Distribution basée sur Ubuntu (${codename}) détectée : ajout du dépôt officiel Docker Ubuntu..."
  # Nettoyer un éventuel dépôt Docker cassé (ex. Debian trixie ajouté par erreur)
  rm -f /etc/apt/sources.list.d/docker.list /etc/apt/sources.list.d/docker.sources
  apt-get update -qq
  DEBIAN_FRONTEND=noninteractive apt-get install -y -qq ca-certificates curl
  install -m 0755 -d /etc/apt/keyrings
  curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
  chmod a+r /etc/apt/keyrings/docker.asc
  local arch
  arch="$(dpkg --print-architecture)"
  printf 'deb [arch=%s signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu %s stable\n' \
    "$arch" "$codename" > /etc/apt/sources.list.d/docker.list
  apt-get update -qq
  DEBIAN_FRONTEND=noninteractive apt-get install -y -qq \
    docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
}

ensure_docker() {
  if command -v docker >/dev/null 2>&1 && docker compose version >/dev/null 2>&1; then
    ok "Docker et Docker Compose sont déjà installés."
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

# --- Détection des partitions USB (hors partitions système) -------------------
# Affiche une ligne par partition USB : dev|uuid|label|fstype|size|mountpoint
list_usb_partitions() {
  command -v lsblk >/dev/null 2>&1 || return 0
  command -v udevadm >/dev/null 2>&1 || return 0

  local dev props bus usage label parttype uuid fstype size mp
  while IFS= read -r dev; do
    [ -b "$dev" ] || continue
    props="$(udevadm info --query=property --name="$dev" 2>/dev/null || true)"
    bus="$(printf '%s\n' "$props" | awk -F= '$1=="ID_BUS"{print $2; exit}')"
    usage="$(printf '%s\n' "$props" | awk -F= '$1=="ID_FS_USAGE"{print $2; exit}')"
    [ "$bus" = "usb" ] && [ "$usage" = "filesystem" ] || continue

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

# --- Remontage des disques USB déjà montés ailleurs que /mnt/disks ------------
handle_already_mounted_usb() {
  local uuid_filter="${1:-}" # vide = tous les disques USB, sinon UUID1|UUID2
  local dev uuid label fstype size mp name new_mp

  # La liste arrive sur le canal 3 : les questions posées dans la boucle ne peuvent pas la consommer.
  while IFS='|' read -r -u 3 dev uuid label fstype size mp; do
    [ -n "$dev" ] || continue
    [ -n "$mp" ] || continue
    [[ "$mp" == /mnt/disks/* ]] && continue

    if [ -n "$uuid_filter" ]; then
      # Comparaison exacte (pas d'expression régulière : un « . » ne doit jamais servir de joker)
      case "|${uuid_filter}|" in
        *"|${uuid}|"*) ;;
        *) continue ;;
      esac
    fi

    name="${label:-${uuid:-$dev}}"
    warn "Disque USB déjà monté ailleurs : ${name} (${mp})."
    printf "  Tant qu'il reste monté dans %s, Bivouac-DIT ne peut pas le voir.\n" "$mp"
    if ask_yes_no "Le démonter et le remonter dans /mnt/disks maintenant ?" "O"; then
      local unmounted="no"
      if command -v udisksctl >/dev/null 2>&1 && udisksctl unmount -b "$dev" >/dev/null 2>&1; then
        unmounted="yes"
      elif umount "$dev" >/dev/null 2>&1; then
        unmounted="yes"
      fi

      if [ "$unmounted" = "yes" ]; then
        udevadm trigger --action=add "$dev" >/dev/null 2>&1 || true
        sleep 2
        new_mp="$(findmnt -rn -o TARGET -S "$dev" 2>/dev/null | head -n 1 || true)"
        if [[ "$new_mp" == /mnt/disks/* ]]; then
          ok "${name} est maintenant monté dans ${new_mp}."
        else
          warn "Débranchez ${name} 3 secondes puis rebranchez-le pour qu'il apparaisse dans /mnt/disks."
        fi
      else
        warn "Impossible de démonter ${name} (un fichier est peut-être ouvert)."
        printf "  Éjectez-le depuis le bureau, débranchez-le 3 secondes puis rebranchez-le.\n"
      fi
    else
      printf "  Pensez à l'éjecter depuis le bureau, le débrancher 3 secondes puis le rebrancher.\n"
    fi
  done 3< <(list_usb_partitions)

  return 0
}

# --- Installation de la règle udev pour les disques USB -----------------------
install_udev_usb() {
  if ! command -v udevadm >/dev/null 2>&1 || ! command -v systemd-mount >/dev/null 2>&1; then
    warn "systemd-mount ou udevadm est absent sur ce système : montage USB automatique ignoré."
    return 1
  fi

  local uuid_filter=""

  if is_desktop_linux; then
    info "PC Linux avec bureau détecté : comment gérer les disques USB ?"
    printf "  1) Serveur dédié tournage — tous les disques USB vont dans Bivouac\n"
    printf "     (ils n'apparaîtront plus dans le gestionnaire de fichiers du bureau)\n"
    printf "  2) PC personnel — uniquement le(s) disque(s) USB choisi(s) maintenant\n"
    printf "     (vos autres clés et disques USB gardent leur comportement normal)\n"
    local usb_mode
    while true; do
      usb_mode="$(ask "Votre choix [2] : ")"
      usb_mode="${usb_mode:-2}"
      case "$usb_mode" in
        1|2) break ;;
        *) err "Tapez 1 ou 2." ;;
      esac
    done

    if [ "$usb_mode" = "2" ]; then
      while true; do
        local -a devs=() uuids=() labels=() fstypes=() sizes=() mps=()
        local dev uuid label fstype size mp
        while IFS='|' read -r dev uuid label fstype size mp; do
          [ -n "$dev" ] && [ -n "$uuid" ] || continue
          devs+=("$dev")
          uuids+=("$uuid")
          labels+=("${label:-sans-nom}")
          fstypes+=("${fstype:-?}")
          sizes+=("$size")
          mps+=("$mp")
        done < <(list_usb_partitions)

        if [ "${#uuids[@]}" -eq 0 ]; then
          warn "Aucun disque USB détecté pour l'instant."
          local retry
          retry="$(ask "Branchez votre disque de rushes puis appuyez sur Entrée (ou tapez 'tous') : ")"
          if [ "$retry" = "tous" ]; then
            uuid_filter=""
            break
          fi
          sleep 2
          continue
        fi

        printf "\nDisques USB détectés :\n"
        local i
        for i in "${!uuids[@]}"; do
          local status=""
          [ -n "${mps[$i]}" ] && status=" [monté sur ${mps[$i]}]"
          printf "  %d) %s — %s (%s)%s\n" "$((i + 1))" "${labels[$i]}" "${sizes[$i]}" "${fstypes[$i]}" "$status"
        done

        local sel
        sel="$(ask "Numéro(s) à réserver à Bivouac (ex. 1 ou 1,2 — ou 'tous') : ")"
        if [ "$sel" = "tous" ]; then
          uuid_filter=""
          break
        fi

        local selected_uuids="" token idx chosen_uuid
        local -a tokens=()
        IFS=',' read -r -a tokens <<< "$sel"
        for token in "${tokens[@]}"; do
          token="${token// /}"
          if [[ "$token" =~ ^[0-9]+$ ]] && [ "$token" -ge 1 ] && [ "$token" -le "${#uuids[@]}" ]; then
            idx=$((token - 1))
            chosen_uuid="${uuids[$idx]}"
            if [[ "$chosen_uuid" =~ ^[A-Za-z0-9._-]+$ ]]; then
              selected_uuids="${selected_uuids:+${selected_uuids}|}${chosen_uuid}"
            fi
          fi
        done

        if [ -n "$selected_uuids" ]; then
          uuid_filter="$selected_uuids"
          ok "La règle USB sera limitée au(x) disque(s) sélectionné(s)."
          break
        fi
        err "Choix invalide. Indiquez un numéro de la liste (ex. 1)."
      done
    fi
  fi

  info "Configuration du montage automatique des disques USB dans /mnt/disks..."
  mkdir -p /mnt/disks

  local tmp_rule
  tmp_rule="$(mktemp)"
  curl -fsSL -o "$tmp_rule" "${RAW_BASE}/99-bivouac-disques.rules"

  if [ -n "$uuid_filter" ]; then
    awk -v uf="$uuid_filter" '
      { print }
      /ENV\{ID_FS_USAGE\}!="filesystem"/ {
        print ""
        print "# Mode PC personnel : limité au(x) disque(s) sélectionné(s) lors de l'\''installation."
        print "ENV{ID_FS_UUID}!=\"" uf "\", GOTO=\"bivouac_fin\""
      }
    ' "$tmp_rule" > "$UDEV_RULE_DEST"
  else
    cp "$tmp_rule" "$UDEV_RULE_DEST"
  fi
  rm -f "$tmp_rule"
  chmod 644 "$UDEV_RULE_DEST"

  udevadm control --reload
  udevadm trigger --action=add --subsystem-match=block || true
  ok "Règle de montage USB activée (/mnt/disks)."

  # Détecter et proposer de remonter les disques USB déjà branchés avant l'installation
  handle_already_mounted_usb "$uuid_filter"
  return 0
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
  (cd "$INSTALL_DIR" && docker compose pull && docker compose up -d)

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

  if [ -f "$UDEV_RULE_DEST" ]; then
    info "Retrait de la règle de montage USB..."
    rm -f "$UDEV_RULE_DEST"
    if command -v udevadm >/dev/null 2>&1; then
      udevadm control --reload || true
    fi
    ok "Règle USB retirée (vos disques USB reviennent au comportement normal au prochain branchement)."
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
  printf "   (Docker n'est pas désinstallé au cas où d'autres logiciels l'utilisent.)\n"
  printf "============================================================\n\n"
}

# --- Installation guidée ------------------------------------------------------
do_install() {
  printf "\n============================================================\n"
  printf "   Installation de Bivouac-DIT (Linux / Raspberry Pi)\n"
  printf "============================================================\n"

  ensure_docker

  if [ -f "${INSTALL_DIR}/docker-compose.yml" ]; then
    info "Une installation existe déjà dans ${INSTALL_DIR}."
    printf "  1) Mettre à jour Bivouac-DIT (recommandé — garde vos réglages)\n"
    printf "  2) Reconfigurer l'installation\n"
    printf "  3) Désinstaller Bivouac-DIT\n"
    printf "  4) Annuler\n"
    local choice
    choice="$(ask "Votre choix [1] : ")"
    choice="${choice:-1}"
    case "$choice" in
      1) do_update; exit 0 ;;
      2) ;;
      3) do_uninstall; exit 0 ;;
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

  case "$storage_choice" in
    2)
      enable_usb="yes"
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
        chown 65532:100 "$rushes_path"
        ok "Dossier prêt et autorisé pour Bivouac-DIT : ${rushes_path}"
        break
      done

      info "Disques externes USB (pour les copies de sauvegarde ou cartes)"
      if ask_yes_no "Activer la détection automatique des disques USB branchés ?" "O"; then
        enable_usb="yes"
      fi
      ;;
  esac

  # 2. Règle udev si USB activé
  local mount_disks_in_compose="no"
  if [ "$enable_usb" = "yes" ]; then
    if install_udev_usb; then
      mount_disks_in_compose="yes"
    fi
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
      printf '      - /mnt/disks:/disks:rslave\n'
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
  (cd "$INSTALL_DIR" && docker compose pull && docker compose up -d)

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
  printf "👉 Ouvrez cette adresse dans votre navigateur (dans les 30 minutes) :\n\n"
  printf "   http://%s:47100\n\n" "$ip"
  printf "Ensuite :\n"
  printf "  1. Choisissez votre code administrateur (4 caractères minimum) et notez-le.\n"
  if [ -n "$rushes_path" ]; then
    printf "  2. Dans l'assistant, sélectionnez /main comme dossier des rushes.\n"
  else
    printf "  2. Branchez votre disque USB puis choisissez-le dans l'assistant.\n"
    printf "     (Si le disque est formaté en ext4 : sudo chown 65532:100 /mnt/disks/NOM-DU-DISQUE)\n"
  fi
  printf "\nDossier d'installation : %s\n" "$INSTALL_DIR"
  printf "Mettre à jour : curl -fsSL %s/install.sh | sudo bash -s -- --update\n" "$RAW_BASE"
  printf "Désinstaller  : curl -fsSL %s/install.sh | sudo bash -s -- --uninstall\n\n" "$RAW_BASE"
}

case "$MODE" in
  update)    do_update ;;
  uninstall) do_uninstall ;;
  *)         do_install ;;
esac
