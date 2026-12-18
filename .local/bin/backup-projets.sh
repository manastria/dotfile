#!/usr/bin/env bash
# NAME
#     backup-projets.sh — sauvegarde miroir des projets vers une clé USB
#
# SYNOPSIS
#     backup-projets.sh [-c FICHIER] [-d DIR] [-o MOTIF] [-a] [-k N]
#                       [-r FICHIER] [-n] [-G] [-L] [-q] [-h]
#     backup-projets.sh --init POINT_DE_MONTAGE
#
# DESCRIPTION
#     Recopie sur une clé USB la liste de projets décrite dans un fichier de
#     configuration, en miroir incrémental : seuls les fichiers modifiés
#     depuis la sauvegarde précédente sont transférés. Pensé comme le dernier
#     geste avant d'éteindre la machine — si un commit n'a pas été poussé, ou
#     pas même commité, le travail est malgré tout sur la clé.
#
#     Le miroir conserve les répertoires .git (chaque projet reste clonable
#     depuis la clé) et écarte les artefacts d'environnement de développement
#     (node_modules, .venv, target, vendor…), comme le fait pack-project.sh.
#     À la différence de celui-ci, le résultat n'est pas une archive mais une
#     copie directement ouvrable : sur le poste de la classe, les fichiers se
#     lisent sans rien décompresser.
#
#     Une exclusion peut être levée pour un répertoire précis d'un projet :
#     une ligne « + » de la configuration le réintègre avec tout son contenu.
#     C'est le cas d'un vendor/ qui n'est pas le dossier de dépendances d'un
#     gestionnaire de paquets mais du code tiers embarqué, indispensable au
#     projet (reveal.js, par exemple, dont le dist/ est lui aussi réintégré).
#
#     Chaque projet est en outre inspecté côté Git — sans aucun accès réseau —
#     pour signaler ce qui n'a pas été publié. Cette information est
#     consultative : un projet non poussé est sauvegardé normalement, c'est
#     précisément la raison d'être du script.
#
#     La clé de destination est reconnue à un fichier marqueur déposé à sa
#     racine (voir --init), ce qui la rend indépendante de la lettre de
#     lecteur attribuée par Windows et interdit d'écrire sur le mauvais
#     disque. L'option -d force une destination quelconque.
#
#     Le script refuse d'écrire sur le système de fichiers racine. Sous WSL,
#     un lecteur branché après le démarrage n'est pas monté automatiquement
#     et /mnt/<lettre> n'est alors qu'un répertoire vide du disque virtuel :
#     la sauvegarde s'y déverserait sans que rien n'apparaisse sur la clé.
#     Le cas est détecté et la commande de montage est proposée. L'option
#     --allow-local lève ce garde-fou, pour un essai vers un répertoire local.
#
#     Le support doit également accepter que l'on fixe la date des fichiers,
#     sans quoi rsync ne peut plus distinguer ce qui a changé et recopie tout
#     à chaque passe. Un montage drvfs sans « uid= » produit exactement cet
#     effet : les fichiers appartiennent à root et leur date est verrouillée.
#     Le script sonde le support et propose la commande de remontage.
#
#     L'option -a ajoute, en plus du miroir, une archive .tar.zst horodatée
#     par projet — un instantané figé, auquel se raccrocher si un fichier est
#     abîmé côté source et que le miroir a déjà répercuté les dégâts.
#
#     Un projet contenant des données personnelles se marque « @ » dans la
#     configuration. Il ne passe alors jamais par le miroir : une archive
#     .tar.zst.age unique est produite directement depuis la source, chiffrée
#     par age pour les clés publiques du fichier de destinataires. Chiffrer
#     ne demande aucune passphrase, et rien de lisible n'atteint la clé ;
#     seule la restauration réclame la clé privée. Si le chiffrement est
#     impossible, le projet passe en échec : il n'est jamais copié en clair.
#
# CONFIGURATION
#     Fichier ~/.config/backup-projets/projets.conf (voir -c), une entrée par
#     ligne, « # » pour les commentaires :
#
#         ~/projets/*                      un glob : tous les projets
#         /mnt/f/_Obsidian/gclasse         un chemin précis
#         /mnt/f/_Obsidian/quatro|quatro-win   nom explicite sur la clé
#         !~/projets/gclasse-quartz        exclusion (motif glob)
#         @~/projets/etud-liste            chiffrement (motif glob)
#         +~/projets/diaporamas/vendor     réintégration (motif glob)
#
#     Le nom du répertoire sur la clé est le nom de base du projet, sauf
#     mention après une barre verticale. Les exclusions « ! » et les marques
#     de chiffrement « @ » s'appliquent aux chemins résolus, quel que soit
#     leur ordre dans le fichier. Une exclusion l'emporte sur « @ ». Un motif
#     « @ » ne liste pas le projet : si aucun projet ne lui correspond, le
#     script s'arrête avant toute copie, car une faute de frappe laisserait
#     partir en clair le projet que la ligne devait protéger.
#
#     Une ligne « + » désigne un répertoire (ou un fichier) situé dans un
#     projet, à sauvegarder malgré la liste d'artefacts écartés. Il est repris
#     avec tout son contenu, y compris les sous-répertoires que cette liste
#     écarte d'ordinaire (node_modules, dist…). Elle ne liste pas le projet et
#     ne vaut que pour la racine qu'elle désigne : un app/vendor homonyme reste
#     exclu. Elle vaut aussi pour un projet « @ ». Une exception sans projet,
#     sans correspondance, ou sous un répertoire lui-même exclu (dist/x), est
#     signalée sans rien bloquer : le pire est un répertoire absent de la clé,
#     et non une fuite.
#
# OPTIONS
#     -c, --config FICHIER  Liste des projets (défaut :
#                           ~/.config/backup-projets/projets.conf).
#     -d, --dest DIR        Destination explicite, court-circuite la
#                           détection par marqueur.
#     -o, --only MOTIF      Ne traiter que les projets dont le nom sur la clé
#                           correspond au motif glob (répétable).
#     -a, --archive         Créer aussi une archive .tar.zst par projet.
#     -k, --keep N          Nombre d'archives conservées par projet
#                           (défaut : 3). Sans effet sans -a.
#     -r, --recipients FICHIER
#                           Clés publiques age des projets « @ » (défaut :
#                           ~/.config/backup-projets/destinataires.txt).
#     -n, --dry-run         Simulation : affiche ce qui serait transféré,
#                           n'écrit rien sur la clé.
#     -G, --no-git          Ne pas inspecter l'état Git des projets (plus
#                           rapide sur les gros dépôts montés en 9p).
#     -L, --deref           Remplacer les liens symboliques par leur cible.
#                           Détecté automatiquement si la clé ne sait pas
#                           stocker de lien.
#     -q, --quiet           N'afficher que le récapitulatif final.
#         --allow-local     Autoriser une destination sur le système de
#                           fichiers racine (essai local, pas un support).
#         --no-times        Accepter un support qui refuse de dater les
#                           fichiers. La comparaison se fait alors sur la
#                           taille seule : une modification qui ne change
#                           pas la taille passe inaperçue. À éviter.
#         --init DIR        Déposer le fichier marqueur sur DIR et quitter.
#     -h, --help            Affiche cette aide.
#
# EXAMPLES
#     # Préparation, une seule fois, de la clé montée sur /mnt/e
#     backup-projets.sh --init /mnt/e
#
#     # Sauvegarde du soir : la clé est retrouvée toute seule
#     backup-projets.sh
#
#     # Vérifier ce qui partirait, sans rien écrire
#     backup-projets.sh --dry-run
#
#     # Sauvegarde avec instantané figé, 5 archives conservées par projet
#     backup-projets.sh --archive --keep 5
#
#     # Un seul projet, vers un disque externe
#     backup-projets.sh --only gclasse --dest /mnt/g/sauvegardes
#
#     # Enchaînement avec l'état de synchronisation des dépôts
#     backup-projets.sh && git-check-sync.sh ~/projets
#
#     # Préparation du chiffrement, une seule fois : note la clé publique
#     # affichée, puis enregistre-la dans le fichier de destinataires
#     age-keygen | age -p > ~/.config/backup-projets/identite.age
#     echo age1… > ~/.config/backup-projets/destinataires.txt
#
#     # Restaurer un projet chiffré depuis la clé
#     mkdir -p ~/restauration/etud-liste
#     age -d -i ~/.config/backup-projets/identite.age \
#         /mnt/e/backup-projets/chiffre/etud-liste.tar.zst.age \
#         | tar --zstd -xf - -C ~/restauration/etud-liste
#
# EXIT CODES
#     0   Tous les projets ont été sauvegardés.
#     1   Sauvegarde non garantie : au moins un projet en échec (chiffrement
#         impossible compris), ou un prérequis manquant (rsync absent, support
#         non inscriptible). L'état Git n'entre pas dans ce calcul : un projet
#         non publié est une sauvegarde réussie.
#     2   Erreur d'usage : option inconnue, configuration illisible ou vide,
#         motif « @ » sans projet correspondant, support de destination
#         introuvable, ambigu, ou non monté.
#   130   Interrompu au clavier (Ctrl+C). Un seul Ctrl+C arrête toute la
#         sauvegarde, pas seulement la copie en cours. Le récapitulatif
#         partiel est affiché ; aucun rapport n'est écrit sur le support.
set -euo pipefail

# -----------------------------------------------------------------------------
# Constantes
# -----------------------------------------------------------------------------
readonly DEFAULT_CONF="${HOME}/.config/backup-projets/projets.conf"
readonly DEFAULT_RECIPIENTS="${HOME}/.config/backup-projets/destinataires.txt"
readonly MARKER=".backup-projets"
readonly BACKUP_DIRNAME="backup-projets"
readonly MIRROR_DIRNAME="miroir"
readonly ARCHIVE_DIRNAME="archives"
readonly CRYPT_DIRNAME="chiffre"
readonly REPORT_NAME="DERNIERE-SAUVEGARDE.txt"
readonly DEFAULT_KEEP=3
readonly ZSTD_LEVEL="${PACK_ZSTD_LEVEL:-3}"
readonly STATE_WIDTH=10
# Espace libre en dessous duquel on prévient (2 Gio), sans bloquer : le
# volume réellement nécessaire dépend du différentiel, inconnu avant rsync.
readonly LOW_SPACE_BYTES=$(( 2 * 1024 * 1024 * 1024 ))

# Artefacts d'environnement de développement, jamais recopiés, sauf
# réintégration par une ligne « + » de la configuration. Liste alignée sur
# pack-project.sh : un motif sans « / » désigne le nom de base, à n'importe
# quelle profondeur. Elle sert de filtre à rsync, y compris pour dresser la
# liste des fichiers d'une archive chiffrée (voir list_source_files).
readonly -a DEV_EXCLUDES=(
    # Python
    ".venv" "venv" "env" ".env" "__pycache__" ".mypy_cache"
    ".pytest_cache" "*.pyc" "*.pyo" ".tox" "dist" "build" "*.egg-info" ".ruff_cache"
    # Node.js
    "node_modules" ".npm" ".yarn" ".pnp"
    # Java / Kotlin / Scala
    "target" ".gradle" "*.class" "*.jar" "*.war"
    # Go / PHP / Composer
    "vendor"
    # Divers
    ".DS_Store" "Thumbs.db"
)

# -----------------------------------------------------------------------------
# Couleurs et fonctions de log
# -----------------------------------------------------------------------------
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
RESET='\033[0m'

info()    { echo -e "${CYAN}[INFO]${RESET}      $*"; }
success() { echo -e "${GREEN}[OK]${RESET}        $*"; }
warn()    { echo -e "${YELLOW}[ATTENTION]${RESET} $*"; }
error()   { echo -e "${RED}[ERREUR]${RESET}    $*" >&2; }
die()     { error "$*"; exit 1; }

usage() {
    # Réimprime le bloc d'en-tête manpage (toutes les lignes de commentaire
    # qui suivent le shebang) en retirant le préfixe « # ». Extraction par
    # motif plutôt que par numéros de ligne : l'aide reste juste même si
    # l'en-tête grossit.
    awk 'NR == 1 { next } /^#/ { sub(/^# ?/, ""); print; next } { exit }' "$0"
}

usage_error() { error "$*"; echo "Essayez : $(basename "$0") --help" >&2; exit 2; }

# -----------------------------------------------------------------------------
# Options
# -----------------------------------------------------------------------------
CONF="${BACKUP_PROJETS_CONF:-$DEFAULT_CONF}"
DEST_ROOT="${BACKUP_PROJETS_DEST:-}"
RECIPIENTS="${BACKUP_PROJETS_RECIPIENTS:-$DEFAULT_RECIPIENTS}"
DO_ARCHIVE="no"
KEEP="$DEFAULT_KEEP"
DRY_RUN="no"
DO_GIT="yes"
DEREF="auto"
QUIET="no"
ALLOW_LOCAL="no"
NO_TIMES="no"
INIT_DIR=""
declare -a ONLY_PATTERNS=()

parse_args() {
    while [[ $# -gt 0 ]]; do
        case "$1" in
            -c|--config)  CONF="${2:-}"; shift 2 ;;
            -d|--dest)    DEST_ROOT="${2:-}"; shift 2 ;;
            -o|--only)    ONLY_PATTERNS+=("${2:-}"); shift 2 ;;
            -k|--keep)    KEEP="${2:-}"; shift 2 ;;
            -r|--recipients) RECIPIENTS="${2:-}"; shift 2 ;;
            -a|--archive) DO_ARCHIVE="yes"; shift ;;
            -n|--dry-run) DRY_RUN="yes"; shift ;;
            -G|--no-git)  DO_GIT="no"; shift ;;
            -L|--deref)   DEREF="yes"; shift ;;
            -q|--quiet)   QUIET="yes"; shift ;;
            --allow-local) ALLOW_LOCAL="yes"; shift ;;
            --no-times)   NO_TIMES="yes"; shift ;;
            --init)       INIT_DIR="${2:-}"; shift 2 ;;
            -h|--help)    usage; exit 0 ;;
            *)            usage_error "Option inconnue : $1" ;;
        esac
    done

    [[ "$KEEP" =~ ^[0-9]+$ ]] || usage_error "--keep attend un entier."
    (( KEEP >= 1 )) || usage_error "--keep attend au moins 1."
}

# -----------------------------------------------------------------------------
# Vérifications préalables
# -----------------------------------------------------------------------------

# Tier 3 : le script écrit dans le home de l'utilisateur (fichier journal
# temporaire) et sur une clé montée pour lui. En root, les fichiers du miroir
# appartiendraient à root, et une clé montée par l'utilisateur ne serait même
# pas visible dans l'environnement de sudo.
check_not_root() {
    if [ "$(id -u)" -eq 0 ]; then
        echo "ERREUR : Ce script ne doit pas être lancé en root." >&2
        echo "Relancez sans sudo, en tant qu'utilisateur normal." >&2
        exit 1
    fi
}

check_deps() {
    command -v rsync   >/dev/null 2>&1 || die "rsync est requis (apt install rsync)."
    command -v numfmt  >/dev/null 2>&1 || die "numfmt est requis (paquet coreutils)."
    if [[ "$DO_GIT" == "yes" ]] && ! command -v git >/dev/null 2>&1; then
        warn "git absent : l'état de publication ne sera pas rapporté."
        DO_GIT="no"
    fi
    if [[ "$DO_ARCHIVE" == "yes" ]]; then
        command -v tar  >/dev/null 2>&1 || die "tar est requis pour --archive."
        command -v zstd >/dev/null 2>&1 || die "zstd est requis pour --archive (apt install zstd)."
    fi
}

# -----------------------------------------------------------------------------
# Configuration
# -----------------------------------------------------------------------------
declare -a SPEC_PATH=() SPEC_LABEL=() EXCLUDE_PATTERNS=() ENCRYPT_PATTERNS=()
declare -a INCLUDE_PATTERNS=()

# Développe un « ~ » de tête. Volontairement limité à ce seul cas : évaluer
# la ligne (eval, guillemets) exposerait le fichier de configuration à une
# exécution de commande, pour un confort d'écriture marginal.
expand_tilde() {
    local p="$1"
    case "$p" in
        "~")   printf '%s' "$HOME" ;;
        "~/"*) printf '%s' "${HOME}/${p#\~/}" ;;
        *)     printf '%s' "$p" ;;
    esac
}

trim() {
    local s="$1"
    s="${s%$'\r'}"                          # fichier édité sous Windows
    s="${s#"${s%%[![:space:]]*}"}"
    s="${s%"${s##*[![:space:]]}"}"
    printf '%s' "$s"
}

load_config() {
    [[ -f "$CONF" ]] || {
        error "Fichier de configuration introuvable : $CONF"
        echo "Créez-le à partir de ~/.config/backup-projets/projets.conf.sample" >&2
        exit 2
    }

    local line path label
    while IFS= read -r line || [[ -n "$line" ]]; do
        line="$(trim "$line")"
        [[ -z "$line" || "$line" == \#* ]] && continue

        if [[ "$line" == '!'* ]]; then
            EXCLUDE_PATTERNS+=("$(expand_tilde "$(trim "${line#!}")")")
            continue
        fi

        if [[ "$line" == '@'* ]]; then
            ENCRYPT_PATTERNS+=("$(expand_tilde "$(trim "${line#@}")")")
            continue
        fi

        if [[ "$line" == '+'* ]]; then
            INCLUDE_PATTERNS+=("$(expand_tilde "$(trim "${line#+}")")")
            continue
        fi

        # La barre verticale sépare le chemin de son nom sur la clé. Ce
        # séparateur plutôt qu'une espace : les chemins Windows en
        # contiennent régulièrement (« Atomic Thinking - Obsidian Expert »).
        if [[ "$line" == *'|'* ]]; then
            label="$(trim "${line##*|}")"
            path="$(trim "${line%|*}")"
        else
            label=""
            path="$line"
        fi

        SPEC_PATH+=("$(expand_tilde "$path")")
        SPEC_LABEL+=("$label")
    done < "$CONF"

    (( ${#SPEC_PATH[@]} > 0 )) || usage_error "Aucun projet listé dans $CONF"
}

# -----------------------------------------------------------------------------
# Résolution de la liste des projets
# -----------------------------------------------------------------------------
declare -a PROJ_PATH=() PROJ_LABEL=()

is_excluded() {
    local path="$1" pattern
    for pattern in ${EXCLUDE_PATTERNS[@]+"${EXCLUDE_PATTERNS[@]}"}; do
        # Motif non quoté à droite de == : c'est ce qui active la
        # correspondance glob plutôt qu'une égalité littérale.
        [[ "$path" == $pattern ]] && return 0
    done
    return 1
}

is_encrypted() {
    local path="$1" pattern
    for pattern in ${ENCRYPT_PATTERNS[@]+"${ENCRYPT_PATTERNS[@]}"}; do
        [[ "$path" == $pattern ]] && return 0
    done
    return 1
}

# Une marque « @ » sans projet correspondant est presque toujours une faute de
# frappe, et la conséquence serait grave : le glob « ~/projets/* » ramènerait
# le vrai projet, qui partirait en clair sur la clé. Une copie ne se rattrape
# pas, d'où l'arrêt avant la première écriture plutôt qu'un simple
# avertissement. Un projet exclu par « ! » ne part nulle part : rien à bloquer.
check_encrypt_patterns() {
    local pattern path found
    for pattern in ${ENCRYPT_PATTERNS[@]+"${ENCRYPT_PATTERNS[@]}"}; do
        found="no"
        for path in ${PROJ_PATH[@]+"${PROJ_PATH[@]}"}; do
            [[ "$path" == $pattern ]] && { found="yes"; break; }
        done
        [[ "$found" == "yes" ]] && continue
        is_excluded "$pattern" && continue
        usage_error "Marque de chiffrement sans projet correspondant : « @${pattern} ». Rien n'a été copié."
    done
}

# Développe un glob en un élément par correspondance, espaces compris : l'IFS
# vide interdit le découpage en mots sans empêcher le développement de nom de
# chemin. Local à cette fonction pour ne pas déteindre sur l'appelant ; le
# résultat est rendu dans GLOB_RESULT (nullglob doit être actif chez l'appelant).
declare -a GLOB_RESULT=()
glob_expand() {
    local IFS=
    GLOB_RESULT=( $1 )
}

# Vrai si le nom correspond à l'un des artefacts de DEV_EXCLUDES.
is_dev_artifact() {
    local name="$1" pattern
    for pattern in "${DEV_EXCLUDES[@]}"; do
        [[ "$name" == $pattern ]] && return 0
    done
    return 1
}

# Les chemins « + », réellement existants et rangés par projet au moment de
# bâtir le filtre. Calculés une fois pour toutes les passes.
declare -a INCLUDE_PATHS=()

# Développe les motifs « + » puis vérifie que chacun tombe dans un projet.
# Un chemin hors de tout projet n'aurait aucun effet : on le dit, plutôt que
# de laisser croire à une exception active. Simple avertissement, contrairement
# à « @ » : la faute de frappe coûte ici un répertoire absent de la clé, qui se
# voit à chaque passe, et non une fuite en clair que rien ne rattrape.
#
# Un parent exclu rend l'exception inopérante : rsync n'entre jamais dans un
# répertoire écarté, et le rouvrir réintégrerait tout ce qu'il contient, pas
# seulement le chemin voulu. Mieux vaut le refuser, bruyamment, que de
# sauvegarder plus (ou moins) que ce que la ligne annonce.
resolve_includes() {
    local pattern path proj candidate rel part
    local -a parts

    shopt -s nullglob
    for pattern in ${INCLUDE_PATTERNS[@]+"${INCLUDE_PATTERNS[@]}"}; do
        while [[ "$pattern" == */ ]]; do pattern="${pattern%/}"; done

        if [[ "$pattern" == *[*?[]* ]]; then
            glob_expand "$pattern"
            (( ${#GLOB_RESULT[@]} > 0 )) || { warn "Aucune correspondance pour « +${pattern} »."; continue; }
        else
            GLOB_RESULT=("$pattern")
            [[ -e "$pattern" ]] || { warn "« +${pattern} » est introuvable : sans effet."; continue; }
        fi

        for path in "${GLOB_RESULT[@]}"; do
            proj=""
            for candidate in ${PROJ_PATH[@]+"${PROJ_PATH[@]}"}; do
                [[ "$path" == "${candidate}/"* ]] && { proj="$candidate"; break; }
            done
            if [[ -z "$proj" ]]; then
                warn "« +${path} » n'est dans aucun projet listé : sans effet."
                continue
            fi

            # Tous les composants sauf le dernier : le chemin réintégré
            # lui-même peut très bien s'appeler « vendor » ou « dist ».
            rel="${path#"${proj}"/}"
            IFS=/ read -ra parts <<< "$rel"
            for part in "${parts[@]:0:${#parts[@]}-1}"; do
                if is_dev_artifact "$part"; then
                    warn "« +${path} » est sous « ${part} », lui-même exclu : sans effet."
                    continue 2
                fi
            done

            INCLUDE_PATHS+=("$path")
        done
    done
    shopt -u nullglob
}

matches_only() {
    local label="$1" pattern
    (( ${#ONLY_PATTERNS[@]} == 0 )) && return 0
    for pattern in "${ONLY_PATTERNS[@]}"; do
        [[ "$label" == $pattern ]] && return 0
    done
    return 1
}

# Ajoute un projet, en réglant deux collisions que la configuration rend
# inévitables :
#   - le même chemin listé deux fois (nommément ET pris par un glob) : une
#     seule entrée, et c'est le nom explicite qui l'emporte ;
#   - deux chemins différents de même nom de base — « gclasse » existe aussi
#     bien dans ~/projets que sur /mnt/f — auquel cas le second écraserait le
#     miroir du premier s'il n'était pas désambiguïsé.
add_project() {
    local path="$1" label="$2" explicit="no" i

    if [[ -n "$label" ]]; then
        explicit="yes"
    else
        label="$(basename "$path")"
    fi

    for i in ${PROJ_PATH[@]+"${!PROJ_PATH[@]}"}; do
        if [[ "${PROJ_PATH[$i]}" == "$path" ]]; then
            # Déjà connu : on ne garde que le nom explicite s'il en arrive un.
            [[ "$explicit" == "yes" ]] && PROJ_LABEL[$i]="$label"
            return 0
        fi
    done

    for i in ${PROJ_LABEL[@]+"${!PROJ_LABEL[@]}"}; do
        if [[ "${PROJ_LABEL[$i]}" == "$label" ]]; then
            local parent
            parent="$(basename "$(dirname "$path")")"
            warn "Nom « $label » déjà pris par ${PROJ_PATH[$i]} — celui-ci devient « ${parent}-${label} »."
            label="${parent}-${label}"
            break
        fi
    done

    PROJ_PATH+=("$path")
    PROJ_LABEL+=("$label")
}

# Deux passes : les chemins nommés d'abord, les globs ensuite. Ainsi une
# ligne « /mnt/f/_Obsidian/quatro|quatro-win » impose son nom même si un glob
# plus haut dans le fichier ramène déjà ce répertoire.
resolve_projects() {
    local pass i spec label path
    local -a matches

    shopt -s nullglob
    for pass in explicite glob; do
    for i in "${!SPEC_PATH[@]}"; do
        spec="${SPEC_PATH[$i]}"
        label="${SPEC_LABEL[$i]}"

        if [[ "$spec" == *[*?[]* ]]; then
            [[ "$pass" == "glob" ]] || continue
            # IFS vide : la substitution ne subit plus de découpage en mots,
            # mais la développement de nom de chemin s'applique toujours et
            # produit un élément par correspondance. C'est ce qui permet à un
            # glob de rendre des chemins contenant des espaces.
            local IFS=
            matches=( $spec )
            unset IFS

            (( ${#matches[@]} > 0 )) || { warn "Aucune correspondance pour « $spec »."; continue; }
            for path in "${matches[@]}"; do
                [[ -d "$path" ]] || continue
                is_excluded "$path" && continue
                add_project "$path" ""      # un glob ne peut pas nommer
            done
        else
            [[ "$pass" == "explicite" ]] || continue
            is_excluded "$spec" && continue
            add_project "$spec" "$label"
        fi
    done
    done
    shopt -u nullglob

    # Avant --only : la marque se vérifie sur toute la liste, sans quoi une
    # passe ciblée sur un autre projet la signalerait à tort. Même raison
    # pour les réintégrations « + ».
    check_encrypt_patterns
    resolve_includes

    # Filtrage --only après résolution, pour que le motif porte sur le nom
    # tel qu'il apparaîtra sur la clé.
    if (( ${#ONLY_PATTERNS[@]} > 0 )); then
        local -a kp=() kl=()
        for i in "${!PROJ_LABEL[@]}"; do
            if matches_only "${PROJ_LABEL[$i]}"; then
                kp+=("${PROJ_PATH[$i]}")
                kl+=("${PROJ_LABEL[$i]}")
            fi
        done
        PROJ_PATH=( ${kp[@]+"${kp[@]}"} )
        PROJ_LABEL=( ${kl[@]+"${kl[@]}"} )
    fi

    (( ${#PROJ_PATH[@]} > 0 )) || usage_error "Aucun projet à sauvegarder après résolution de $CONF"
}

# -----------------------------------------------------------------------------
# Destination
# -----------------------------------------------------------------------------

# Cherche le marqueur sur les points de montage plausibles. Chaque test est
# borné par timeout : sous WSL, /mnt/ contient les lecteurs réseau Windows,
# dont un seul déconnecté suffirait à figer le script.
detect_dest() {
    local cand
    local -a found=()

    shopt -s nullglob
    for cand in /media/"$USER"/* /run/media/"$USER"/* /media/* /mnt/*; do
        [[ -d "$cand" ]] || continue
        case "$cand" in
            /mnt/wsl|/mnt/wslg) continue ;;
        esac
        # Un marqueur déposé par erreur dans le disque de WSL ne doit jamais
        # faire élire cette destination : elle n'est pas un support.
        [[ "$ALLOW_LOCAL" == "no" ]] && is_on_root_fs "$cand" && continue
        if timeout 3 test -e "${cand}/${MARKER}" 2>/dev/null; then
            found+=("$cand")
        fi
    done
    shopt -u nullglob

    case "${#found[@]}" in
        0) return 1 ;;
        1) printf '%s' "${found[0]}"; return 0 ;;
        *)
            error "Plusieurs supports portent le marqueur ${MARKER} :"
            printf '  %s\n' "${found[@]}" >&2
            echo "Désignez celui à utiliser avec --dest." >&2
            exit 2
            ;;
    esac
}

# Le système de fichiers qui porte réellement un répertoire. « / » signale
# que le chemin n'est adossé à aucun montage propre : sous WSL, c'est la
# signature d'un /mnt/<lettre> laissé vide par un montage précédent, et donc
# d'une sauvegarde qui partirait dans le disque virtuel au lieu de la clé.
mount_point_of() { stat -c %m "$1" 2>/dev/null; }

is_on_root_fs() { [[ "$(mount_point_of "$1")" == "/" ]]; }

# Refus commenté, avec la commande de montage quand le chemin ressemble à une
# lettre de lecteur Windows : c'est l'unique manœuvre à connaître, et elle
# n'est pas devinable au moment où l'on est pressé de partir.
reject_local_dest() {
    local dir="$1"
    error "« ${dir} » n'est pas un support monté : ce chemin appartient au système de fichiers racine."
    echo "Y écrire remplirait le disque de WSL sans rien déposer sur la clé." >&2
    if [[ "$dir" =~ ^(/mnt/([a-z]))(/|$) ]]; then
        local mnt="${BASH_REMATCH[1]}" letter="${BASH_REMATCH[2]}"
        echo "" >&2
        echo "Sous WSL, un lecteur branché après le démarrage n'est pas monté tout seul." >&2
        echo "Montez-le, puis relancez :" >&2
        echo "    sudo mount -t drvfs ${letter^^}: ${mnt}" >&2
    fi
    echo "" >&2
    echo "Pour une destination locale assumée (essai, disque interne), ajoutez --allow-local." >&2
    exit 2
}

check_real_medium() {
    local dir="$1"
    [[ "$ALLOW_LOCAL" == "yes" ]] && return 0
    is_on_root_fs "$dir" && reject_local_dest "$dir"
    return 0
}

init_dest() {
    local dir="$1"
    [[ -d "$dir" ]] || die "Répertoire introuvable : $dir"
    [[ -w "$dir" ]] || die "Répertoire non inscriptible : $dir"
    check_real_medium "$dir"

    if [[ -e "${dir}/${MARKER}" ]]; then
        info "Marqueur déjà présent : ${dir}/${MARKER}"
    else
        printf 'Support de sauvegarde de backup-projets.sh — ne pas supprimer.\n' \
            > "${dir}/${MARKER}"
        success "Marqueur créé : ${BOLD}${dir}/${MARKER}${RESET}"
    fi
    info "Ce support sera désormais retrouvé automatiquement."
}

# Certains systèmes de fichiers (exFAT, FAT32, et les partages Windows selon
# la configuration) refusent les liens symboliques. Plutôt que de deviner
# d'après le type de montage — « v9fs » ne dit rien de la partition Windows
# sous-jacente — on tente réellement d'en créer un.
detect_deref() {
    # Sonde posée à la racine du support et non dans BACKUP_ROOT : celui-ci
    # n'existe pas encore en simulation, où l'on n'écrit rien.
    local probe="${DEST_ROOT}/.probe-lien-$$"
    if ln -s cible "$probe" 2>/dev/null; then
        rm -f "$probe"
        DEREF="no"
    else
        DEREF="yes"
        info "La clé ne stocke pas les liens symboliques : ils seront remplacés par leur cible."
    fi
}

# rsync décide de recopier ou non un fichier en comparant sa taille et sa
# date. Si le support refuse qu'on lui fixe une date, la destination porte
# celle de la copie : toujours différente de la source, donc tout est recopié
# à chaque passe, indéfiniment. Le symptôme visible est une avalanche de
# « failed to set times … Operation not permitted » et un état PARTIEL, mais
# le vrai dégât est la perte silencieuse du caractère incrémental.
#
# Cause de loin la plus fréquente sous WSL : un montage drvfs manuel sans
# « uid= ». Les répertoires sont en 777, on peut donc y créer des fichiers,
# mais ceux-ci appartiennent à root — et seul le propriétaire d'un fichier
# peut en fixer la date.
detect_times() {
    local probe="${DEST_ROOT}/.probe-date-$$"
    local owner=""

    : > "$probe" 2>/dev/null || return 0     # l'inscriptibilité est testée ailleurs
    owner="$(stat -c %u "$probe" 2>/dev/null || true)"

    if touch -d '2001-02-03 04:05:00' "$probe" 2>/dev/null; then
        rm -f "$probe"
        return 0
    fi
    rm -f "$probe"

    if [[ "$NO_TIMES" == "yes" ]]; then
        warn "Support incapable de dater les fichiers : comparaison sur la taille seule."
        warn "Une modification qui ne change pas la taille d'un fichier passera inaperçue."
        return 0
    fi

    error "Le support « ${DEST_ROOT} » refuse que l'on fixe la date des fichiers."
    echo "Sans date conservée, rsync ne distingue plus ce qui a changé : chaque" >&2
    echo "sauvegarde recopierait l'intégralité des projets." >&2

    if [[ -n "$owner" && "$owner" != "$(id -u)" ]]; then
        local mnt letter
        mnt="$(mount_point_of "$DEST_ROOT")"
        echo "" >&2
        echo "Les fichiers y appartiennent à l'utilisateur ${owner}, pas à vous (${USER}, $(id -u))." >&2
        echo "Le support est monté sans « uid= » ; seul le propriétaire d'un fichier peut le dater." >&2
        if [[ "$mnt" =~ ^/mnt/([a-z])$ ]]; then
            letter="${BASH_REMATCH[1]}"
            echo "Remontez-le avec votre identité :" >&2
            echo "    sudo umount ${mnt}" >&2
            echo "    sudo mount -t drvfs ${letter^^}: ${mnt} -o uid=$(id -u),gid=$(id -g),noatime" >&2
        fi
    fi

    echo "" >&2
    echo "Pour passer outre malgré tout, ajoutez --no-times (comparaison sur la taille)." >&2
    exit 2
}

prepare_dest() {
    if [[ -z "$DEST_ROOT" ]]; then
        DEST_ROOT="$(detect_dest || true)"
        [[ -n "$DEST_ROOT" ]] || {
            error "Aucun support portant le marqueur ${MARKER} n'a été trouvé."
            echo "Branchez la clé, ou préparez-la une fois pour toutes :" >&2
            echo "    $(basename "$0") --init /mnt/e" >&2
            echo "Une destination ponctuelle reste possible avec --dest DIR." >&2
            exit 2
        }
        info "Support détecté : ${BOLD}${DEST_ROOT}${RESET}"
    else
        [[ -d "$DEST_ROOT" ]] || usage_error "Destination introuvable : $DEST_ROOT"
        check_real_medium "$DEST_ROOT"
        info "Destination imposée : ${BOLD}${DEST_ROOT}${RESET}"
    fi

    [[ -w "$DEST_ROOT" ]] || die "Destination non inscriptible : $DEST_ROOT"
    info "Montage       : $(mount_point_of "$DEST_ROOT")"

    BACKUP_ROOT="${DEST_ROOT}/${BACKUP_DIRNAME}"
    MIRROR_ROOT="${BACKUP_ROOT}/${MIRROR_DIRNAME}"
    ARCHIVE_ROOT="${BACKUP_ROOT}/${ARCHIVE_DIRNAME}"
    CRYPT_ROOT="${BACKUP_ROOT}/${CRYPT_DIRNAME}"

    if [[ "$DRY_RUN" == "no" ]]; then
        mkdir -p "$MIRROR_ROOT"
        [[ "$DO_ARCHIVE" == "yes" ]] && mkdir -p "$ARCHIVE_ROOT"
        [[ "$HAS_ENCRYPTED" == "yes" ]] && mkdir -p "$CRYPT_ROOT"
    fi

    [[ "$DEREF" == "auto" ]] && detect_deref
    detect_times

    local avail
    avail="$(df -B1 --output=avail "$DEST_ROOT" 2>/dev/null | tail -1 | tr -dc '0-9')"
    if [[ -n "$avail" ]]; then
        info "Espace libre  : $(human "$avail")"
        if (( avail < LOW_SPACE_BYTES )); then
            warn "Moins de $(human "$LOW_SPACE_BYTES") disponibles — la sauvegarde peut échouer."
        fi
    fi
}

# -----------------------------------------------------------------------------
# Outils d'affichage
# -----------------------------------------------------------------------------

# Complète une chaîne jusqu'à N colonnes. On n'utilise pas « printf %-Ns » :
# celui-ci compte les octets, ce qui décale les colonnes dès qu'un nom de
# projet contient un accent (UTF-8 = plusieurs octets par caractère), alors
# que ${#s} compte bien les caractères.
pad() {
    local s="$1" w="$2" n
    n=$(( w - ${#s} ))
    if (( n > 0 )); then
        printf '%s%*s' "$s" "$n" ""
    else
        printf '%s' "$s"
    fi
}

human() { numfmt --to=iec-i --format='%.1f' --suffix=o "${1:-0}" 2>/dev/null || printf '%s o' "${1:-0}"; }

# -----------------------------------------------------------------------------
# État Git (hors ligne)
# -----------------------------------------------------------------------------
GIT_LABEL="-"
GIT_SEV=0

git_state() {
    local dir="$1"
    GIT_LABEL="-"
    GIT_SEV=0

    [[ "$DO_GIT" == "yes" ]] || return 0

    # .git testé en -e et non en -d : dans un worktree lié ou un submodule,
    # c'est un fichier contenant « gitdir: … ».
    if [[ ! -e "$dir/.git" ]]; then
        GIT_LABEL="hors git"
        return 0
    fi

    if ! git -C "$dir" rev-parse --verify -q HEAD >/dev/null 2>&1; then
        GIT_LABEL="aucun commit"
        GIT_SEV=1
        return 0
    fi

    local dirty notes=""
    # --porcelain : format stable et non traduit, une ligne par fichier.
    dirty="$(git -C "$dir" status --porcelain --untracked-files=normal 2>/dev/null | wc -l || echo 0)"
    if (( dirty > 0 )); then
        notes="${dirty} modif(s)"
        GIT_SEV=1
    fi

    local upstream ahead
    if upstream="$(git -C "$dir" rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null)"; then
        # Aucun fetch : on compare au dernier état connu du distant. C'est
        # suffisant pour ce que le script cherche à dire — « ces commits ne
        # sont sûrement pas publiés » — et ça garde la sauvegarde hors ligne.
        ahead="$(git -C "$dir" rev-list --count "${upstream}..HEAD" 2>/dev/null || echo 0)"
        if (( ahead > 0 )); then
            [[ -n "$notes" ]] && notes+=", "
            notes+="${ahead} à pousser"
            GIT_SEV=1
        fi
    else
        [[ -n "$notes" ]] && notes+=", "
        notes+="sans upstream"
        GIT_SEV=1
    fi

    GIT_LABEL="${notes:-publié}"
}

# -----------------------------------------------------------------------------
# Synchronisation
# -----------------------------------------------------------------------------
FILTER_FILE=""
FILTER_INCLUDED=""
RSYNC_LOG=""
TMP_DIR=""

cleanup() {
    [[ -n "$TMP_DIR" && -d "$TMP_DIR" ]] && rm -rf "$TMP_DIR"
    [[ -n "$CURRENT_PART" ]] && rm -f "$CURRENT_PART"
    return 0
}

setup_workdir() {
    TMP_DIR="$(mktemp -d)"
    RSYNC_LOG="${TMP_DIR}/rsync.log"
}

# Échappe les jokers de rsync dans un chemin : sans cela, un répertoire nommé
# « a[1] » serait lu comme une classe de caractères, et « * » comme un joker.
rsync_escape() {
    local s="$1"
    s="${s//\\/\\\\}"
    s="${s//\*/\\*}"
    s="${s//\?/\\?}"
    s="${s//\[/\\[}"
    printf '%s' "$s"
}

# Écrit dans FILTER_FILE le filtre rsync du projet : d'abord les
# réintégrations « + » qui le concernent, puis les artefacts exclus. rsync
# retient la PREMIÈRE règle qui correspond, c'est tout l'objet de cet ordre :
# « + /vendor/*** » admet vendor et tout ce qu'il contient, dist/ compris,
# avant que « dist » ou « node_modules » n'aient l'occasion de le refuser.
#
# Le filtre est propre au projet et réécrit à chaque tour : une exception
# valable pour diaporamas ne doit pas réintégrer le vendor d'un autre projet.
# Ancré par « / » sur la racine du transfert, il laisse app/vendor exclu.
build_filter() {
    local src="$1" inc rel esc

    FILTER_FILE="${TMP_DIR}/filtre"
    FILTER_INCLUDED=""

    {
        for inc in ${INCLUDE_PATHS[@]+"${INCLUDE_PATHS[@]}"}; do
            [[ "$inc" == "${src}/"* ]] || continue
            rel="${inc#"${src}"/}"
            esc="/$(rsync_escape "$rel")"
            FILTER_INCLUDED+="${FILTER_INCLUDED:+, }${rel}"
            # Deux règles : « /x » admet un fichier ou le répertoire lui-même,
            # « /x/*** » tout ce qu'il contient. « /x/*** » seul ne retiendrait
            # pas un fichier désigné par une ligne « + ».
            printf '+ %s\n+ %s/***\n' "$esc" "$esc"
        done
        printf '%s\n' "${DEV_EXCLUDES[@]}"
    } > "$FILTER_FILE"
}

# Résultat de la dernière synchronisation (globaux : bash ne rend qu'un entier).
# CUR_SEV : 0 rien à signaler, 1 remarque sans conséquence, 2 sauvegarde non
# garantie — seul ce dernier niveau pèse sur le code de sortie.
CUR_STATE="OK"
CUR_COLOR="$GREEN"
CUR_DETAIL=""
CUR_SEV=0

# Contrôle commun au miroir et à l'archive chiffrée. Rend 1 après avoir
# renseigné CUR_* si la source n'est pas exploitable.
#
# Garde-fou contre le pire scénario : un disque Windows non monté laisse un
# point de montage vide. Avec --delete, rsync viderait alors le miroir de tout
# le projet, et une archive vide remplacerait la dernière archive chiffrée :
# dans les deux cas, c'est la sauvegarde elle-même qui disparaîtrait.
#
# Encore faut-il distinguer ce cas d'un répertoire réellement vide, qu'un glob
# « ~/projets/* » ramène tôt ou tard : il n'y a alors rien à sauver, et faire
# échouer la passe entière pour ça serait une fausse alerte.
check_source() {
    local src="$1" has_copy="$2" detail="$3"

    if [[ ! -d "$src" ]]; then
        CUR_STATE="ABSENT"; CUR_COLOR="$RED"; CUR_SEV=2
        CUR_DETAIL="répertoire introuvable"
        return 1
    fi

    if [[ -z "$(ls -A "$src" 2>/dev/null)" ]]; then
        CUR_STATE="VIDE"
        if [[ "$has_copy" == "yes" ]]; then
            CUR_COLOR="$RED"; CUR_SEV=2
            CUR_DETAIL="$detail"
        else
            CUR_COLOR="$YELLOW"; CUR_SEV=1
            CUR_DETAIL="répertoire vide, rien à sauvegarder"
        fi
        return 1
    fi
}

sync_project() {
    local src="$1" label="$2"
    local dst="${MIRROR_ROOT}/${label}"

    CUR_STATE="OK"
    CUR_COLOR="$GREEN"
    CUR_DETAIL=""
    CUR_SEV=0

    local has_copy="no"
    [[ -d "$dst" && -n "$(ls -A "$dst" 2>/dev/null)" ]] && has_copy="yes"
    check_source "$src" "$has_copy" \
        "source vide alors que le miroir ne l'est pas — disque non monté ? miroir laissé intact" \
        || return 1

    local -a opts=(
        --recursive
        --delete --delete-excluded
        --exclude-from="$FILTER_FILE"
        --stats
    )

    if [[ "$NO_TIMES" == "yes" ]]; then
        # Support incapable de dater : comparer les dates n'aurait aucun sens,
        # elles seraient toutes fausses. La taille reste le seul critère
        # exploitable — imparfait, mais déterministe.
        opts+=(--no-times --size-only)
    else
        # Horodatages FAT/exFAT à la granularité de 2 s : sans cette tolérance,
        # rsync retransfère indéfiniment les mêmes fichiers.
        opts+=(--times --modify-window=2)
    fi

    if [[ "$DEREF" == "yes" ]]; then
        opts+=(--copy-links)
    else
        opts+=(--links)
    fi
    [[ "$DRY_RUN" == "yes" ]] && opts+=(--dry-run)
    if [[ "$QUIET" == "no" && -t 1 ]]; then
        opts+=(--info=progress2 --human-readable)
    fi

    [[ "$DRY_RUN" == "no" ]] && mkdir -p "$dst"

    local rc=0 files=0 bytes=0
    run_rsync "$src" "$dst" "${opts[@]}"
    rc=$RSYNC_RC
    parse_rsync_stats
    files=$RSYNC_FILES
    bytes=$RSYNC_BYTES

    # Liens symboliques cassés : en mode --copy-links, rsync veut recopier la
    # cible d'un lien, ne la trouve pas, et rend 23. Il va plus loin — « IO
    # error encountered » lui fait aussi abandonner la purge du miroir, qui
    # accumule alors les fichiers supprimés côté source.
    #
    # Or un lien mort ne contient aucune donnée : il n'y a rien à sauvegarder
    # et rien à perdre. Plutôt que de faire échouer le projet, on relance la
    # copie une fois en excluant nommément ces liens. La passe supplémentaire
    # ne coûte que dans ce cas précis, rare, et elle rétablit la purge.
    local broken_count=0
    if (( rc == 23 )); then
        local -a broken=()
        mapfile -t broken < <(sed -n 's/^symlink has no referent: "\(.*\)"$/\1/p' "$RSYNC_LOG" || true)

        if (( ${#broken[@]} > 0 )); then
            broken_count=${#broken[@]}
            local b rel
            local -a skip=()
            for b in "${broken[@]}"; do
                # Motif ancré sur la racine du transfert : « /a/b/lien »
                # désigne ce lien précis, et non tout fichier de même nom.
                rel="${b#"${src}"/}"
                skip+=(--exclude="/${rel}")
            done
            # EN TÊTE des options, et non à la suite : rsync retient la
            # première règle qui correspond. Un lien mort situé dans un
            # répertoire réintégré (« + ») serait sinon admis par le filtre
            # avant que cette exclusion ne soit lue, et la seconde passe
            # échouerait comme la première.
            opts=("${skip[@]}" "${opts[@]}")
            [[ "$QUIET" == "no" ]] && warn "${broken_count} lien(s) symbolique(s) cassé(s) — seconde passe sans eux."
            run_rsync "$src" "$dst" "${opts[@]}"
            rc=$RSYNC_RC

            # La première passe a déjà transféré ce qu'elle pouvait : sans ce
            # cumul, le récapitulatif n'annoncerait que le reliquat de la
            # seconde, soit presque toujours zéro.
            parse_rsync_stats
            files=$(( files + RSYNC_FILES ))
            bytes=$(( bytes + RSYNC_BYTES ))
        fi
    fi

    CUR_DETAIL="${files} fichier(s), $(human "${bytes}")"

    if (( broken_count > 0 )); then
        CUR_DETAIL+=" | ${broken_count} lien(s) cassé(s) ignoré(s)"
        CUR_SEV=1       # une remarque, pas un échec : le case peut encore aggraver
    fi

    # Signalé explicitement : sans purge, le miroir conserve des fichiers
    # supprimés côté source et ne reflète plus l'état réel du projet.
    if grep -q 'IO error encountered' "$RSYNC_LOG" 2>/dev/null; then
        CUR_DETAIL+=" | purge du miroir désactivée par rsync"
    fi

    case "$rc" in
        0)  ;;
        24) # Des fichiers ont disparu entre l'inventaire et la copie : normal
            # si un éditeur écrit pendant la sauvegarde, sans conséquence.
            CUR_DETAIL+=" — fichiers disparus pendant la copie"
            ;;
        20|130|143)
            # rsync rend 20 quand il a reçu SIGINT, 128+n quand le shell
            # constate qu'un signal l'a tué. Dans les deux cas l'utilisateur
            # a demandé l'arrêt : on le note pour que la boucle s'interrompe.
            CUR_STATE="INTERROMPU"; CUR_COLOR="$RED"; CUR_SEV=2
            CUR_DETAIL="copie interrompue — miroir incomplet"
            INTERRUPTED="yes"
            return 1
            ;;
        23) CUR_STATE="PARTIEL"; CUR_COLOR="$YELLOW"; CUR_SEV=2
            CUR_DETAIL+=" — $(first_rsync_error)"
            return 1
            ;;
        *)  CUR_STATE="ÉCHEC"; CUR_COLOR="$RED"; CUR_SEV=2
            CUR_DETAIL="rsync code ${rc} — $(first_rsync_error)"
            return 1
            ;;
    esac

    return 0
}

# Relit la section --stats du dernier rsync. Le format est figé par LC_ALL=C
# dans run_rsync ; ces libellés ne sont pas traduits.
RSYNC_FILES=0
RSYNC_BYTES=0
parse_rsync_stats() {
    local f b
    f="$(grep -m1 '^Number of regular files transferred:' "$RSYNC_LOG" | tr -dc '0-9' || true)"
    b="$(grep -m1 '^Total transferred file size:' "$RSYNC_LOG" \
        | sed 's/.*: *//; s/ bytes.*//' | tr -dc '0-9' || true)"
    RSYNC_FILES="${f:-0}"
    RSYNC_BYTES="${b:-0}"
}

# Un seul point d'appel à rsync, pour que la seconde passe (exclusion des
# liens morts) soit rigoureusement identique à la première.
RSYNC_RC=0
run_rsync() {
    local src="$1" dst="$2"
    shift 2

    # LC_ALL=C : la section --stats et les messages d'erreur sont relus plus
    # bas, on fige leur format.
    set +e
    if [[ "$QUIET" == "no" ]]; then
        LC_ALL=C rsync "$@" "${src}/" "${dst}/" 2>&1 | tee "$RSYNC_LOG"
        RSYNC_RC=${PIPESTATUS[0]}
    else
        LC_ALL=C rsync "$@" "${src}/" "${dst}/" > "$RSYNC_LOG" 2>&1
        RSYNC_RC=$?
    fi
    set -e
    return 0
}

first_rsync_error() {
    local msg
    msg="$(grep -m1 '^rsync: ' "$RSYNC_LOG" | sed 's/^rsync: //; s/ (in main.*//' || true)"
    printf '%s' "${msg:-cause inconnue, voir la sortie ci-dessus}"
}

# Liste ce que le miroir contiendrait : une ligne par fichier, lien ou
# répertoire retenu par le filtre du projet, relatif à la racine. Sert de
# liste d'entrée à tar pour les projets « @ ».
#
# rsync joue ici les éclaireurs : une simulation vers un répertoire vide, sans
# rien copier ni rien écrire. tar ne sait pas réintégrer un fichier que
# --exclude a écarté, alors que le filtre de rsync le sait ; plutôt que de
# maintenir deux moteurs de règles qui divergeraient un jour, un seul décide
# de ce qui est sauvegardé, pour le miroir comme pour l'archive chiffrée.
#
# -8 : sans lui, rsync remplace les octets non ASCII par des « \#303 », et
# tar ne retrouverait plus « é » dans « résumé.txt ». Un nom contenant un
# caractère de contrôle (un retour à la ligne) reste échappé de la sorte :
# tar ne le trouvera pas et échouera, ce qui est voulu, le projet ne partant
# jamais amputé en silence.
list_source_files() {
    local src="$1" empty="${TMP_DIR}/vide"
    mkdir -p "$empty"
    LC_ALL=C rsync --recursive --links --dry-run --8-bit-output \
        --exclude-from="$FILTER_FILE" --out-format='%n' "${src}/" "${empty}/"
}

# -----------------------------------------------------------------------------
# Chiffrement (projets marqués « @ »)
# -----------------------------------------------------------------------------
HAS_ENCRYPTED="no"
CRYPT_ERROR=""
CURRENT_PART=""

# Une erreur ici n'arrête pas la passe : les autres projets doivent partir
# quand même, un soir où l'on est pressé. Elle est conservée dans CRYPT_ERROR,
# et encrypt_project fera échouer chaque projet concerné au lieu de le copier.
check_encryption() {
    local path count=0
    for path in "${PROJ_PATH[@]}"; do
        is_encrypted "$path" && count=$(( count + 1 ))
    done
    (( count > 0 )) || return 0
    HAS_ENCRYPTED="yes"

    if ! command -v age >/dev/null 2>&1; then
        CRYPT_ERROR="age absent (apt install age)"
    elif ! command -v tar >/dev/null 2>&1 || ! command -v zstd >/dev/null 2>&1; then
        CRYPT_ERROR="tar ou zstd absent (apt install zstd)"
    elif [[ ! -r "$RECIPIENTS" ]]; then
        CRYPT_ERROR="clé publique introuvable (${RECIPIENTS})"
    fi

    if [[ -n "$CRYPT_ERROR" ]]; then
        warn "Chiffrement impossible : ${CRYPT_ERROR}."
        warn "${count} projet(s) à chiffrer seront en échec. Ils ne sont jamais copiés en clair."
    else
        info "À chiffrer    : ${count} projet(s)"
    fi
}

# Archive chiffrée d'un projet. Elle part de la source et non du miroir,
# contrairement à archive_project : ce projet n'a justement pas de miroir, et
# toute étape intermédiaire sur la clé y déposerait une copie lisible, qu'un
# simple effacement ne fait pas disparaître d'une mémoire flash. Le tube ne
# matérialise rien en clair, ni sur le support, ni dans le répertoire temporaire.
#
# L'archive est écrite dans un .part renommé à la fin : un échec ou un Ctrl+C
# laisse la précédente intacte au lieu de la remplacer par un fichier tronqué.
encrypt_project() {
    local src="$1" label="$2"
    local archive="${CRYPT_ROOT}/${label}.tar.zst.age"
    local part="${archive}.part"
    local log="${TMP_DIR}/chiffrement.log"

    CUR_STATE="CHIFFRÉ"
    CUR_COLOR="$GREEN"
    CUR_DETAIL=""
    CUR_SEV=0

    if [[ -n "$CRYPT_ERROR" ]]; then
        CUR_STATE="ÉCHEC"; CUR_COLOR="$RED"; CUR_SEV=2
        CUR_DETAIL="non sauvegardé : ${CRYPT_ERROR}"
        return 1
    fi

    local has_copy="no" previous="aucune archive sur le support"
    if [[ -s "$archive" ]]; then
        has_copy="yes"
        previous="archive précédente conservée"
    fi
    check_source "$src" "$has_copy" \
        "source vide alors qu'une archive existe — disque non monté ? archive laissée intacte" \
        || return 1

    if [[ "$DRY_RUN" == "yes" ]]; then
        CUR_DETAIL="chiffrement simulé"
        return 0
    fi

    : > "$log"
    CURRENT_PART="$part"

    # La liste des fichiers retenus vient de rsync (voir list_source_files),
    # gardée dans une variable : un fichier, même temporaire, déposerait dans
    # TMP_DIR les noms des fichiers d'un projet à données personnelles. Elle
    # est ensuite transmise à tar par le tube, qui ne matérialise toujours rien.
    #
    # « . » ouvre la liste : le répertoire racine est archivé comme avec
    # « -C src . », et la liste n'est jamais vide, un projet dont tout le
    # contenu est exclu donnant une archive valide plutôt qu'un refus de tar.
    # --no-recursion, parce que rsync a déjà énuméré chaque répertoire et son
    # contenu : sans lui, tar redescendrait dans les répertoires exclus.
    # --verbatim-files-from : un nom commençant par « - » reste un nom.
    local list="" list_rc=0
    set +e
    list="$(list_source_files "$src" 2>>"$log")"
    list_rc=$?
    local -a rcs=("$list_rc" 0 0 0)
    # rsync 24 : un fichier a disparu pendant l'inventaire, sans conséquence.
    if (( list_rc == 0 || list_rc == 24 )); then
        { printf '.\n'; [[ -z "$list" ]] || printf '%s\n' "$list"; } \
            | tar --create --file=- --no-recursion --verbatim-files-from \
                  -C "$src" --files-from=- 2>>"$log" \
            | zstd -q -T0 "-${ZSTD_LEVEL}" --long 2>>"$log" \
            | age --encrypt --recipients-file "$RECIPIENTS" 2>>"$log" > "$part"
        # Le premier maillon n'est que le « printf » : seul l'inventaire compte.
        rcs=("$list_rc" "${PIPESTATUS[@]:1}")
    fi
    set -e

    local tar_rc=${rcs[1]} zstd_rc=${rcs[2]} age_rc=${rcs[3]} rc interrupted="no"

    # rsync rend 20 quand il a reçu SIGINT ; les autres maillons, 128+signal.
    (( list_rc == 20 )) && interrupted="yes"
    for rc in "${rcs[@]}"; do
        (( rc == 130 || rc == 143 )) && interrupted="yes"
    done
    if [[ "$interrupted" == "yes" ]]; then
        rm -f "$part"
        CURRENT_PART=""
        CUR_STATE="INTERROMPU"; CUR_COLOR="$RED"; CUR_SEV=2
        CUR_DETAIL="chiffrement interrompu — ${previous}"
        INTERRUPTED="yes"
        return 1
    fi

    # tar rend 1 si un fichier change pendant sa lecture : l'archive reste
    # valide. Le journal n'est montré qu'à l'écran : il peut citer des noms de
    # fichiers, qui n'ont rien à faire dans le rapport déposé en clair sur la clé.
    if (( (list_rc != 0 && list_rc != 24) || tar_rc > 1 || zstd_rc != 0 || age_rc != 0 )) \
            || ! mv -f "$part" "$archive"; then
        rm -f "$part"
        CURRENT_PART=""
        [[ "$QUIET" == "no" ]] && cat "$log" >&2
        CUR_STATE="ÉCHEC"; CUR_COLOR="$RED"; CUR_SEV=2
        CUR_DETAIL="rsync ${list_rc}, tar ${tar_rc}, zstd ${zstd_rc}, age ${age_rc} — ${previous}"
        return 1
    fi
    CURRENT_PART=""

    local size
    size="$(stat -c %s "$archive" 2>/dev/null || echo 0)"
    CUR_DETAIL="archive $(human "$size")"
    (( tar_rc == 1 )) && CUR_DETAIL+=" — fichiers modifiés pendant la lecture"
    return 0
}

# Option -a pour un projet chiffré : une copie horodatée de l'archive du jour,
# qui est déjà chiffrée. archive_project ne doit jamais traiter ce projet : il
# lit le miroir, et produirait une archive en clair à partir d'un reste de miroir.
snapshot_encrypted() {
    local label="$1"
    local stamp snapshot

    if [[ "$DRY_RUN" == "yes" ]]; then
        CUR_DETAIL+=" | instantané simulé"
        return 0
    fi

    stamp="$(date +%Y%m%d_%H%M)"
    snapshot="${ARCHIVE_ROOT}/${label}_${stamp}.tar.zst.age"

    if cp "${CRYPT_ROOT}/${label}.tar.zst.age" "$snapshot" 2>/dev/null; then
        CUR_DETAIL+=" | instantané conservé"
        rotate_archives "$label" ".tar.zst.age"
    else
        rm -f "$snapshot"
        CUR_DETAIL+=" | instantané ÉCHOUÉ"
        CUR_STATE="PARTIEL"; CUR_COLOR="$YELLOW"; CUR_SEV=2
        return 1
    fi
}

# -----------------------------------------------------------------------------
# Archives horodatées (option -a)
# -----------------------------------------------------------------------------

# L'archive est construite depuis le MIROIR, jamais depuis la source : le
# miroir est déjà expurgé des artefacts de développement, et il est local au
# support — relire 1 Go à travers un montage 9p une seconde fois coûterait
# une minute pour un résultat identique.
archive_project() {
    local label="$1"
    local stamp archive
    stamp="$(date +%Y%m%d_%H%M)"
    archive="${ARCHIVE_ROOT}/${label}_${stamp}.tar.zst"

    if [[ "$DRY_RUN" == "yes" ]]; then
        CUR_DETAIL+=" | archive simulée"
        return 0
    fi

    if tar --create --ignore-failed-read \
            -C "$MIRROR_ROOT" "./${label}" 2>/dev/null \
            | zstd -q -T0 "-${ZSTD_LEVEL}" --long > "$archive"; then
        local size
        size="$(stat -c %s "$archive" 2>/dev/null || echo 0)"
        CUR_DETAIL+=" | archive $(human "$size")"
        rotate_archives "$label"
    else
        rm -f "$archive"
        CUR_DETAIL+=" | archive ÉCHOUÉE"
        [[ "$CUR_STATE" == "OK" ]] && { CUR_STATE="PARTIEL"; CUR_COLOR="$YELLOW"; }
        CUR_SEV=2
        return 1
    fi
}

# Ne conserve que les KEEP archives les plus récentes du projet. Le tri se
# fait sur le nom : l'horodatage AAAAMMJJ_HHMM est trié lexicographiquement
# comme chronologiquement, ce qui évite de dépendre des dates de la clé —
# souvent fausses sur un système de fichiers FAT.
rotate_archives() {
    local label="$1" ext="${2:-.tar.zst}" old
    local -a archives=()

    shopt -s nullglob
    archives=( "${ARCHIVE_ROOT}/${label}"_[0-9]*"$ext" )
    shopt -u nullglob

    (( ${#archives[@]} > KEEP )) || return 0

    local -a sorted=()
    mapfile -t sorted < <(printf '%s\n' "${archives[@]}" | sort)
    for old in "${sorted[@]:0:$(( ${#sorted[@]} - KEEP ))}"; do
        rm -f "$old"
    done
}

# -----------------------------------------------------------------------------
# Interruption
# -----------------------------------------------------------------------------
INTERRUPTED="no"
CURRENT_LABEL=""

# Sortie propre sur Ctrl+C. Deux chemins y mènent, et il en faut deux :
#
#   - le trap INT/TERM, déclenché entre deux commandes ;
#   - le code de retour de rsync, qui rend 20 lorsqu'il a reçu SIGINT (ou
#     128+signal si le shell constate qu'il a été tué).
#
# Le trap seul ne suffit pas : bash n'exécute un gestionnaire qu'une fois la
# commande courante terminée, et rien ne garantit que le signal atteigne le
# script lui-même plutôt que le seul rsync — c'est le cas lorsque le script
# n'est pas au premier plan d'un terminal. Sans le second chemin, la boucle
# repartirait alors sur le projet suivant, et il faudrait un Ctrl+C par
# projet : exactement le comportement à corriger.
finish_interrupted() {
    trap - INT TERM     # un second Ctrl+C doit tuer sans discuter

    echo ""
    warn "${BOLD}Interruption${RESET} — la sauvegarde s'arrête."

    if (( ${#R_LABEL[@]} > 0 )); then
        echo ""
        echo -e "${BOLD}=== RÉCAPITULATIF PARTIEL ===${RESET}"
        render_table couleur
        echo ""
    fi

    if [[ -n "$CURRENT_PART" ]]; then
        warn "« ${CURRENT_LABEL} » était en cours de chiffrement : aucune nouvelle archive n'a été écrite."
    elif [[ -n "$CURRENT_LABEL" ]]; then
        warn "« ${CURRENT_LABEL} » était en cours de copie : son miroir est incomplet."
    fi

    local total=${#PROJ_LABEL[@]} done_count=${#R_LABEL[@]} remaining
    remaining=$(( total - done_count ))
    if (( remaining > 0 )); then
        warn "${remaining} projet(s) sur ${total} n'ont pas été traités."
    fi

    # Le rapport déposé sur le support décrit une sauvegarde complète. En
    # écrire un partiel ferait passer une sauvegarde tronquée pour la
    # dernière en date ; celui de la passe précédente reste plus honnête.
    warn "Aucun rapport n'a été écrit sur le support : celui de la sauvegarde précédente est conservé."

    exit 130
}

on_interrupt() {
    INTERRUPTED="yes"
    finish_interrupted
}

# -----------------------------------------------------------------------------
# Récapitulatif
# -----------------------------------------------------------------------------
declare -a R_LABEL=() R_STATE=() R_COLOR=() R_SEV=() R_GIT=() R_GITSEV=() R_DETAIL=()
NAME_WIDTH=6
GIT_WIDTH=3

# Les colonnes ne sont dimensionnées qu'une fois toutes les lignes connues :
# l'état Git d'un projet (« 12 modif(s), 3 à pousser ») n'est pas prévisible
# avant de l'avoir inspecté.
compute_widths() {
    local i
    NAME_WIDTH=6      # largeur mini = longueur de l'en-tête « PROJET »
    GIT_WIDTH=3
    for i in ${R_LABEL[@]+"${!R_LABEL[@]}"}; do
        (( ${#R_LABEL[$i]} > NAME_WIDTH )) && NAME_WIDTH=${#R_LABEL[$i]}
        (( ${#R_GIT[$i]}   > GIT_WIDTH ))  && GIT_WIDTH=${#R_GIT[$i]}
    done
    return 0
}

# Rend le tableau final. Le paramètre décide de l'habillage : « couleur »
# pour le terminal, « brut » pour le fichier déposé sur la clé, qui doit
# rester lisible dans le Bloc-notes de n'importe quel poste.
render_table() {
    local mode="$1" i state git

    compute_widths

    if [[ "$mode" == "couleur" ]]; then
        echo -e "${BOLD}$(pad "PROJET" "$NAME_WIDTH")  $(pad "COPIE" "$STATE_WIDTH")  $(pad "GIT" "$GIT_WIDTH")  DÉTAIL${RESET}"
    else
        printf '%s  %s  %s  %s\n' \
            "$(pad "PROJET" "$NAME_WIDTH")" "$(pad "COPIE" "$STATE_WIDTH")" \
            "$(pad "GIT" "$GIT_WIDTH")" "DÉTAIL"
    fi
    printf '%*s\n' "$(( NAME_WIDTH + STATE_WIDTH + GIT_WIDTH + 30 ))" '' | tr ' ' '-'

    for i in ${R_LABEL[@]+"${!R_LABEL[@]}"}; do
        state="$(pad "${R_STATE[$i]}" "$STATE_WIDTH")"
        git="$(pad "${R_GIT[$i]}" "$GIT_WIDTH")"
        if [[ "$mode" == "couleur" ]]; then
            local gitcol="$RESET"
            (( R_GITSEV[i] > 0 )) && gitcol="$YELLOW"
            echo -e "$(pad "${R_LABEL[$i]}" "$NAME_WIDTH")  ${R_COLOR[$i]}${state}${RESET}  ${gitcol}${git}${RESET}  ${R_DETAIL[$i]}"
        else
            printf '%s  %s  %s  %s\n' \
                "$(pad "${R_LABEL[$i]}" "$NAME_WIDTH")" "$state" "$git" "${R_DETAIL[$i]}"
        fi
    done
}

# Un projet retiré de la configuration, ou renommé, laisse son miroir sur la
# clé : il occupe de la place et fait croire à une sauvegarde à jour. On le
# signale sans jamais y toucher — c'est peut-être la seule copie restante
# d'un projet effacé côté source, exactement ce que la clé sert à garder.
warn_orphans() {
    [[ "$DRY_RUN" == "yes" ]] && return 0
    # Avec --only, tout le reste paraîtrait orphelin : rien à conclure.
    (( ${#ONLY_PATTERNS[@]} > 0 )) && return 0
    [[ -d "$MIRROR_ROOT" ]] || return 0

    local dir name i known
    local -a orphans=()

    shopt -s nullglob
    for dir in "$MIRROR_ROOT"/*/; do
        name="$(basename "$dir")"
        known="no"
        for i in ${R_LABEL[@]+"${!R_LABEL[@]}"}; do
            [[ "${R_LABEL[$i]}" == "$name" ]] && { known="yes"; break; }
        done
        [[ "$known" == "no" ]] && orphans+=("$name")
    done
    shopt -u nullglob

    (( ${#orphans[@]} > 0 )) || return 0

    echo ""
    warn "Miroir(s) sans projet correspondant dans ${CONF} :"
    printf '            %s\n' "${orphans[@]}"
    warn "Conservés tels quels. À supprimer à la main de ${MIRROR_ROOT} si inutiles."
}

# Un projet passé en chiffré laisse derrière lui son miroir et ses archives en
# clair, et warn_orphans ne les voit pas : le projet figure bien dans la liste.
# Le script n'y touche pas plus qu'aux orphelins, mais ces copies sont
# précisément ce que le chiffrement devait éviter : elles doivent se voir.
warn_clear_copies() {
    local i label
    local -a leftovers=()

    shopt -s nullglob
    for i in "${!PROJ_PATH[@]}"; do
        is_encrypted "${PROJ_PATH[$i]}" || continue
        label="${PROJ_LABEL[$i]}"
        [[ -d "${MIRROR_ROOT}/${label}" ]] && leftovers+=("${MIRROR_ROOT}/${label}")
        leftovers+=( "${ARCHIVE_ROOT}/${label}"_[0-9]*.tar.zst )
    done
    shopt -u nullglob

    (( ${#leftovers[@]} > 0 )) || return 0

    echo ""
    warn "${BOLD}Copie(s) en clair${RESET} d'un projet à chiffrer encore présente(s) sur le support :"
    printf '            %s\n' "${leftovers[@]}"
    warn "À supprimer à la main. Sur une clé, un effacement ne rend pas les données irrécupérables."
}

write_report() {
    local report="${BACKUP_ROOT}/${REPORT_NAME}"

    [[ "$DRY_RUN" == "yes" ]] && return 0

    {
        echo "Sauvegarde des projets — $(date '+%A %d %B %Y à %H:%M')"
        echo "Machine : $(hostname)   Utilisateur : ${USER}"
        echo "Liste    : ${CONF}"
        echo ""
        render_table brut
        echo ""
        echo "Colonne GIT : état au moment de la sauvegarde, sans accès réseau."
        echo "  « publié »     = rien en attente vis-à-vis du dernier état connu du distant"
        echo "  « N à pousser »= commits présents ici et probablement nulle part ailleurs"
        echo ""
        echo "Récupérer un projet depuis cette clé :"
        echo "  - ouvrir directement les fichiers dans ${BACKUP_DIRNAME}/${MIRROR_DIRNAME}/<projet>/"
        echo "  - ou récupérer l'historique : git clone ${BACKUP_DIRNAME}/${MIRROR_DIRNAME}/<projet> <destination>"
        if [[ "$HAS_ENCRYPTED" == "yes" ]]; then
            echo ""
            echo "Récupérer un projet chiffré (état CHIFFRÉ) ; il faut age et la clé privée :"
            echo "  mkdir -p <destination>"
            echo "  age -d -i identite.age ${BACKUP_DIRNAME}/${CRYPT_DIRNAME}/<projet>.tar.zst.age | tar --zstd -xf - -C <destination>"
        fi
    } > "$report" 2>/dev/null || warn "Rapport non écrit sur la clé."
}

# -----------------------------------------------------------------------------
# Point d'entrée
# -----------------------------------------------------------------------------
main() {
    trap cleanup EXIT
    trap on_interrupt INT TERM

    parse_args "$@"
    check_not_root

    if [[ -n "$INIT_DIR" ]]; then
        init_dest "$INIT_DIR"
        exit 0
    fi

    check_deps
    load_config
    resolve_projects

    echo -e "\n${BOLD}=== Sauvegarde des projets ===${RESET}"
    [[ "$DRY_RUN" == "yes" ]] && warn "Mode simulation (--dry-run) : rien ne sera écrit."
    info "Liste         : ${CONF}"
    info "Projets       : ${#PROJ_PATH[@]}"
    check_encryption

    prepare_dest
    setup_workdir
    echo ""

    local i label src started elapsed
    for i in "${!PROJ_PATH[@]}"; do
        src="${PROJ_PATH[$i]}"
        label="${PROJ_LABEL[$i]}"
        CURRENT_LABEL="$label"
        started=$SECONDS

        [[ "$QUIET" == "no" ]] && info "${BOLD}${label}${RESET}  ←  ${src}"

        git_state "$src"
        build_filter "$src"
        if [[ "$QUIET" == "no" && -n "$FILTER_INCLUDED" ]]; then
            info "Réintégré     : ${FILTER_INCLUDED}"
        fi

        # « || true » : sync_project rend 1 sur incident, ce qui sous set -e
        # interromprait la sauvegarde des projets suivants — exactement ce
        # qu'il ne faut pas faire un soir où l'on est pressé.
        if is_encrypted "$src"; then
            encrypt_project "$src" "$label" || true
        else
            sync_project "$src" "$label" || true
        fi

        if [[ "$DO_ARCHIVE" == "yes" && "$CUR_STATE" != "ABSENT" && "$CUR_STATE" != "VIDE" && "$CUR_STATE" != "ÉCHEC" && "$CUR_STATE" != "INTERROMPU" ]]; then
            if is_encrypted "$src"; then
                snapshot_encrypted "$label" || true
            else
                archive_project "$label" || true
            fi
        fi

        elapsed=$(( SECONDS - started ))
        (( elapsed >= 5 )) && CUR_DETAIL+=" | ${elapsed}s"

        R_LABEL+=("$label")
        R_STATE+=("$CUR_STATE")
        R_COLOR+=("$CUR_COLOR")
        R_SEV+=("$CUR_SEV")
        R_GIT+=("$GIT_LABEL")
        R_GITSEV+=("$GIT_SEV")
        R_DETAIL+=("$CUR_DETAIL")
        CURRENT_LABEL=""    # le projet est comptabilisé, plus rien « en cours »

        [[ "$QUIET" == "no" ]] && echo ""

        # Le trap n'a pas pu s'exécuter (signal reçu par rsync seul) : c'est
        # ici que l'arrêt est honoré, une fois le projet consigné.
        [[ "$INTERRUPTED" == "yes" ]] && finish_interrupted
    done

    echo -e "${BOLD}=== RÉCAPITULATIF ===${RESET}"
    render_table couleur
    write_report
    warn_orphans
    warn_clear_copies

    local failed=0 unpublished=0
    for i in "${!R_SEV[@]}"; do
        (( R_SEV[i] >= 2 )) && failed=$(( failed + 1 ))
        (( R_GITSEV[i] > 0 )) && unpublished=$(( unpublished + 1 ))
    done

    echo ""
    if (( unpublished > 0 )); then
        warn "${unpublished} projet(s) non publié(s) — c'est bien pour eux que la clé existe."
    fi

    if (( failed > 0 )); then
        warn "${BOLD}${failed} projet(s) en échec${RESET} sur ${#R_LABEL[@]}. Rien n'est garanti pour eux."
        exit 1
    fi

    if [[ "$DRY_RUN" == "yes" ]]; then
        success "${BOLD}Simulation terminée.${RESET} ${#R_LABEL[@]} projet(s) seraient sauvegardés."
    else
        success "${BOLD}Sauvegarde terminée.${RESET} ${#R_LABEL[@]} projet(s) sur ${DEST_ROOT}."
    fi
    exit 0
}

main "$@"
