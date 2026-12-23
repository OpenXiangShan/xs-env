# Purge apt-installed Java tools; GraalVM under /opt is installed separately.

set -euo pipefail

SCRIPT_DIR="$(dirname "$(realpath "${BASH_SOURCE[0]}")")"
source "${SCRIPT_DIR}/utils.sh"
GIT_MIRROR="" source "${SCRIPT_DIR}/../install/utils.sh"

is_tool_alternative() {
    case "$1" in
        /usr/lib/jvm/*openjdk*/*|/usr/lib/jvm/default-java/*) return 0 ;;
    esac
    return 1
}

before_tool_purge() {
    cleanup_tool_alternatives java /opt/graalvm-jdk-21/bin 2100
}

purge_tool_packages "" 'openjdk-*' default-jdk 'default-jdk-*' default-jre 'default-jre-*'

cleanup_tool_alternatives java /opt/graalvm-jdk-21/bin 2100
repair_tool_links /opt/graalvm-jdk-21/bin
