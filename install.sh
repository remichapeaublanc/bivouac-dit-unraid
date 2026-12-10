#!/usr/bin/env bash
# ==============================================================================
# Bivouac-DIT — Assistant d'installation et de mise à jour (Linux / Raspberry Pi)
#
# Installation :
#   curl -fsSL https://raw.githubusercontent.com/remichapeaublanc/bivouac-dit-unraid/parcours-debutant/install.sh | sudo bash
#
# Mise à jour :
#   curl -fsSL https://raw.githubusercontent.com/remichapeaublanc/bivouac-dit-unraid/parcours-debutant/install.sh | sudo bash -s -- --update
# ==============================================================================

set -euo pipefail

# NOTE BRANCHE DE TEST : repasser à "main" lors de la fusion sur main.
BIVOUAC_REF="${BIVOUAC_REF:-parcours-debutant}"
RAW_BASE="https://raw.githubusercontent.com/remichapeaublanc/bivouac-dit-unraid/${BIVOUAC_REF}"
IMAGE="ghcr.io/remichapeaublanc/bivouac-dit:latest"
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
    --update|-u) MODE="update" ;;
    --help|-h)
      printf "Usage : sudo bash install.sh [--update]\n"
      exit 0
      ;;
  esac
done

# --- Détection de l'adresse IP locale -----------------------------------------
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

# --- Vérification / installation de Docker + Compose v2 -----------------------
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

  info "Installation officielle de Docker en cours (cela peut prendre 1 à 2 minutes)..."
  curl -fsSL https://get.docker.com | sh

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

# --- Installation de la règle udev pour les disques USB -----------------------
install_udev_usb() {
  if ! command -v udevadm >/dev/null 2>&1 || ! command -v systemd-mount >/dev/null 2>&1; then
    warn "systemd-mount ou udevadm est absent sur ce système : montage USB automatique ignoré."
    return 1
  fi

  info "Configuration du montage automatique des disques USB dans /mnt/disks..."
  mkdir -p /mnt/disks
  curl -fsSL -o "$UDEV_RULE_DEST" "${RAW_BASE}/99-bivouac-disques.rules"
  udevadm control --reload
  udevadm trigger --action=add --subsystem-match=block || true
  ok "Les disques USB branchés apparaîtront automatiquement dans /mnt/disks."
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
    printf "  3) Annuler\n"
    local choice
    choice="$(ask "Votre choix [1] : ")"
    choice="${choice:-1}"
    case "$choice" in
      1) do_update; exit 0 ;;
      2) ;;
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
        # Retirer un éventuel slash final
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
  printf "Mettre à jour plus tard : curl -fsSL %s/install.sh | sudo bash -s -- --update\n\n" "$RAW_BASE"
}

if [ "$MODE" = "update" ]; then
  do_update
else
  do_install
fi
