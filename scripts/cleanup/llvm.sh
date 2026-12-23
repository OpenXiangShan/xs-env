# Purge apt-installed LLVM tools, retaining the active release after installation.

set -euo pipefail

SCRIPT_DIR="$(dirname "$(realpath "${BASH_SOURCE[0]}")")"
source "${SCRIPT_DIR}/utils.sh"
GIT_MIRROR="" source "${SCRIPT_DIR}/../install/utils.sh"

declare -A llvm_command_paths=()
record_tool_package_files() {
    local files path
    files="$(dpkg-query --listfiles "$@")"
    while IFS= read -r path; do
        case "$path" in
            /usr/bin/*|/usr/lib/llvm-*/bin/*) llvm_command_paths["$path"]=true ;;
        esac
    done <<< "$files"
}

is_tool_alternative() {
    local path="$1" name="${1##*/}"
    [ -z "${llvm_command_paths[$path]:-}" ] || return 0
    case "$path" in
        /usr/lib/llvm-[0-9]*|/usr/local/llvm/*|/usr/local/llvm-[0-9]*/*) return 0 ;;
    esac
    # Older scripts may register /usr/bin/clang-19 rather than its real path.
    [[ "$path" == /usr/bin/* || "$path" == /usr/local/bin/* ]] || return 1
    [[ "$name" =~ ^(.+)-[0-9]+$ ]] || return 1
    case "${BASH_REMATCH[1]}" in
        clang*|llvm-*|lld*|ld.lld|ld64.lld|opt|llc|lli|bugpoint|dsymutil|\
        scan-build*|scan-view|analyze-build|intercept-build|git-clang-format|\
        run-clang-tidy|find-all-symbols|c-index-test|FileCheck|yaml2obj|obj2yaml|\
        yaml-bench|count|not|split-file|verify-uselistorder|reduce-chunk-list|\
        sancov|sanstats|sanreport|diagtool|hmaptool|modularize)
            return 0 ;;
    esac
    return 1
}

before_tool_purge() {
    cleanup_tool_alternatives llvm /usr/local/llvm/bin "$priority"
}

keep_pattern=""
priority=0
if [ "${CLEANUP_KEEP_CURRENT:-false}" = true ]; then
    version="$(/usr/local/llvm/bin/clang -dumpversion)"
    if [[ ! "$version" =~ ^([0-9]+)(\.|$) ]]; then
        echo "Cannot determine the installed LLVM release: $version" >&2
        exit 1
    fi
    keep_pattern="(^|[^0-9])${BASH_REMATCH[1]}([^0-9]|$)"
    priority="$((${BASH_REMATCH[1]} * 100))"
fi

# Ubuntu's unversioned bolt package manages Thunderbolt devices, not LLVM BOLT.
purge_tool_packages "$keep_pattern" \
    clang 'clang-*' clangd 'clangd-*' \
    llvm 'llvm-*' 'bolt-*' lld 'lld-*' lldb 'lldb-*' \
    'libclang*-dev' 'libllvm*-dev' 'libbolt*-dev' 'liblld*-dev' 'libpolly*-dev' \
    'python3-clang*' 'python3-lldb*'

cleanup_tool_alternatives llvm /usr/local/llvm/bin "$priority"
repair_tool_links /usr/local/llvm/bin

if [ "${CLEANUP_KEEP_CURRENT:-false}" != true ]; then
    if [ -L /usr/local/llvm ] && [[ "$(readlink /usr/local/llvm)" == /usr/lib/llvm-* ]]; then
        rm -f -- /usr/local/llvm
    fi
    profile=/etc/profile.d/xs-env-llvm.sh
    if [ -f "$profile" ] && [[ "$(<"$profile")" == '# Managed by xs-env setup-tools.sh --setup-profile.'* ]]; then
        rm -f -- "$profile"
    fi
fi
