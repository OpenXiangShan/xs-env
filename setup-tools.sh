# This script will setup tools used by XiangShan
# tested on ubuntu 20/22/24.04 Docker image

set -euo pipefail

SCRIPT_PATH="${BASH_SOURCE[0]:-$0}"
SCRIPT_DIR="$(dirname "$(realpath "$SCRIPT_PATH")")"

# make apt non-interactive to avoid tzdata prompt
export DEBIAN_FRONTEND=noninteractive

# Default values, can be overridden by command line options below
TARGET=default
GIT_MIRROR=""
SETUP_PROFILE=false
SETUP_ALTERNATIVE=false
LOCAL_INSTALL=false
CLEANUP=false
CLEANUP_ONLY=false

print_usage() {
    cat <<EOF
Usage: $0 [OPTIONS]
  --target TARGET         install only TARGET (default, all, base, optional, llvm, jdk, mill, verilator, gsim, grhsim)
  --git-mirror BASE       clone GitHub repos from a URL prefix or local directory
                          URLs use BASE/OWNER/REPO; local dirs also support BASE/REPO[.git]
  --setup-alternative     select installed LLVM/JDK commands in /usr/bin using update-alternatives
  --setup-profile         configure LLVM PATH and JAVA_HOME in /etc/profile.d (login shells)
  --local                 install the Mill wrapper without pre-downloading or patching it
  --cleanup               purge old apt tool packages after a successful installation
  --cleanup-only          purge apt tool packages without installing anything
  -h, --help              show this help message
EOF
}

while [ $# -gt 0 ]; do
    case "$1" in
        --target|--git-mirror)
            if [ $# -lt 2 ] || [ -z "$2" ] || [[ "$2" == --* ]]; then
                echo "Missing value for $1" >&2
                print_usage
                exit 1
            fi
            case "$1" in
                --target) TARGET="$2" ;;
                --git-mirror) GIT_MIRROR="$2" ;;
            esac
            shift
            ;;
        --setup-profile)
            SETUP_PROFILE=true
            ;;
        --setup-alternative)
            SETUP_ALTERNATIVE=true
            ;;
        --local)
            LOCAL_INSTALL=true
            ;;
        --cleanup)
            CLEANUP=true
            ;;
        --cleanup-only)
            CLEANUP_ONLY=true
            ;;
        -h|--help)
            print_usage;
            exit 0 ;;
        *)
            echo "Unknown option: $1";
            print_usage;
            exit 1 ;;
    esac
    shift
done

if [ "$CLEANUP" = true ] && [ "$CLEANUP_ONLY" = true ]; then
    echo "Use either --cleanup or --cleanup-only." >&2
    exit 1
fi

# Resolve local mirrors before installers change the working directory.
if [ "$CLEANUP_ONLY" = false ] && [ -n "$GIT_MIRROR" ]; then
    if [ -d "$GIT_MIRROR" ]; then
        GIT_MIRROR="$(realpath "$GIT_MIRROR")"
    elif [[ "$GIT_MIRROR" != *://* && "$GIT_MIRROR" != *:* ]]; then
        echo "Git mirror directory does not exist: $GIT_MIRROR" >&2
        exit 1
    fi
fi

run_script() {
    GIT_MIRROR="$GIT_MIRROR" \
        SETUP_PROFILE="$SETUP_PROFILE" \
        SETUP_ALTERNATIVE="$SETUP_ALTERNATIVE" \
        LOCAL_INSTALL="$LOCAL_INSTALL" \
        CLEANUP_KEEP_CURRENT="$CLEANUP" \
        bash "$1"
}

run_cleanup() {
    local script="${SCRIPT_DIR}/scripts/cleanup/$1.sh"
    if [ -f "$script" ]; then
        run_script "$script"
    else
        echo "No cleanup script for $1."
    fi
}

run_target() {
    case "$1" in
        base|llvm|jdk|mill|verilator|gsim|grhsim|optional)
            if [ "$CLEANUP_ONLY" = true ]; then
                run_cleanup "$1"
                return 0
            fi
            if [ "$1" = grhsim ]; then
                # GRHSIM v0.3.0 requires Python 3.10 or newer.
                if ! python3 -c 'import sys; sys.exit(sys.version_info < (3, 10))'; then
                    echo "Skipping GRHSIM: Python 3.10 or newer is required."
                    return 0
                fi
            fi
            run_script "${SCRIPT_DIR}/scripts/install/$1.sh"
            if [ "$CLEANUP" = true ]; then
                run_cleanup "$1"
            fi
            # Keep only the tool environment needed by subsequent installers.
            case "$1" in
                llvm)
                    export PATH="/usr/local/llvm/bin:${PATH}"
                    ;;
                jdk)
                    export JAVA_HOME="/opt/graalvm-jdk-21"
                    export PATH="${JAVA_HOME}/bin:${PATH}"
                    ;;
            esac
            ;;
        all)
            run_target default
            run_target optional
            ;;
        default)
            # without optional tools
            run_target base
            run_target llvm
            run_target jdk
            run_target mill
            run_target verilator
            run_target gsim
            run_target grhsim
            ;;
        *)
            echo "Unknown target: $1" >&2
            print_usage
            exit 1
            ;;
    esac
}

run_target "$TARGET"
