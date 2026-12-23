# Shared helpers for apt package cleanup; source this file from Bash.

# The tool script defines is_tool_alternative and before_tool_purge.
# Capture registrations before apt maintainer scripts can remove their metadata.
cleanup_tool_alternatives() {
    local tool="$1" bin_dir="$2" priority="$3"
    local selections group status value query key path rest resolved candidate index
    local -a groups=() targets=() candidates=() registry=()
    local -A seen=()

    selections="$(LC_ALL=C update-alternatives --get-selections)"
    while read -r group status value; do
        [ -n "$group" ] || continue
        query="$(LC_ALL=C update-alternatives --query "$group")"
        candidates=()
        while read -r key path rest; do
            # --query omits nonexistent Alternative entries but still reports
            # a stale selected path in Value. Remove that registration too.
            [[ "$key" = Alternative: || "$key" = Value: ]] || continue
            candidates+=("$path")
        done <<< "$query"
        # Missing, unselected candidates are absent from --query as well.
        # In dpkg's registry each master target is followed by its priority;
        # link and slave paths are not followed by a numeric priority.
        if [ -r "/var/lib/dpkg/alternatives/$group" ]; then
            mapfile -t registry < "/var/lib/dpkg/alternatives/$group"
            for ((index=0; index+1<${#registry[@]}; index++)); do
                if [[ "${registry[$index]}" == /* && "${registry[$((index+1))]}" =~ ^-?[0-9]+$ ]]; then
                    candidates+=("${registry[$index]}")
                fi
            done
        fi
        for path in "${candidates[@]}"; do
            resolved="$(realpath -m -- "$path")"
            if is_tool_alternative "$path" || is_tool_alternative "$resolved"; then
                [ -z "${seen[$group:$path]:-}" ] || continue
                seen["$group:$path"]=true
                groups+=("$group")
                targets+=("$path")
            fi
        done
    done <<< "$selections"

    if [ "${CLEANUP_KEEP_CURRENT:-false}" = true ]; then
        GIT_MIRROR="" source "$(dirname "$(realpath "${BASH_SOURCE[0]}")")/../install/utils.sh"
        # Preserve a previous --setup-alternative installation even when the
        # administrator does not repeat that flag during this update.
        if [ "${#groups[@]}" -gt 0 ]; then
            SETUP_ALTERNATIVE=true
        fi
        setup_tool_environment "$tool" "$bin_dir" "$priority"
        bin_dir="$(realpath "$bin_dir")"
    fi

    for candidate in "${!groups[@]}"; do
        path="${targets[$candidate]}"
        resolved="$(realpath -m -- "$path")"
        if [ "${CLEANUP_KEEP_CURRENT:-false}" = true ] \
            && [[ "$resolved" == "$bin_dir/"* ]] && [ -x "$path" ]; then
            continue
        fi
        if [ -f "/var/lib/dpkg/alternatives/${groups[$candidate]}" ]; then
            update-alternatives --remove "${groups[$candidate]}" "$path"
        fi
    done
}

repair_tool_links() {
    local bin_dir="$1" link target resolved name replacement
    if [ "${CLEANUP_KEEP_CURRENT:-false}" = true ]; then
        bin_dir="$(realpath "$bin_dir")"
    fi
    # Visit command links before /etc/alternatives so their old targets can
    # still be resolved. This also handles links with no alternatives metadata.
    for link in /usr/bin/* /usr/local/bin/* /etc/alternatives/*; do
        [ -L "$link" ] || continue
        target="$(readlink -- "$link")"
        resolved="$(realpath -m -- "$link")"
        if ! is_tool_alternative "$target" && ! is_tool_alternative "$resolved"; then
            continue
        fi
        if [ "${CLEANUP_KEEP_CURRENT:-false}" = true ] \
            && [[ "$resolved" == "$bin_dir/"* ]] && [ -x "$link" ]; then
            continue
        fi
        name="${link##*/}"
        replacement="$bin_dir/$name"
        if [ "${CLEANUP_KEEP_CURRENT:-false}" = true ] \
            && [[ ! "$name" =~ -[0-9]+$ ]] && [ -x "$replacement" ]; then
            ln -sfnT -- "$replacement" "$link"
        else
            rm -f -- "$link"
        fi
    done
}

purge_tool_packages() {
    local keep_pattern="$1" pattern package name status inventory plan action rest
    shift
    local -a packages=()
    local -A selected=()

    # Query the full database so an empty match is distinct from a query failure.
    inventory="$(dpkg-query --show --showformat='${binary:Package}\t${db:Status-Status}\n')"
    while IFS=$'\t' read -r package status; do
        [ "$status" != not-installed ] || continue
        name="${package%%:*}"
        for pattern in "$@"; do
            [[ "$name" == $pattern ]] || continue
            if [ -n "$keep_pattern" ] && [[ "$name" =~ $keep_pattern ]]; then
                break
            fi
            packages+=("$package")
            selected["$name"]=true
            break
        done
    done <<< "$inventory"

    if [ "${#packages[@]}" -eq 0 ]; then
        echo "No apt tool packages to purge."
        if declare -F before_tool_purge >/dev/null; then
            before_tool_purge
        fi
        return 0
    fi

    # Refuse dependency cascades into other applications or the new toolchain.
    # Never autoremove unrelated packages on a shared machine.
    plan="$(LC_ALL=C apt-get --simulate --no-auto-remove purge "${packages[@]}")"
    while read -r action package rest; do
        case "$action" in
            Remv|Purg)
                if [ -z "${selected[${package%%:*}]:-}" ]; then
                    echo "Cleanup would also remove $package; leaving packages installed." >&2
                    return 1
                fi
                ;;
            Inst|Conf)
                echo "Cleanup would change $package; leaving packages installed." >&2
                return 1
                ;;
        esac
    done <<< "$plan"

    if declare -F record_tool_package_files >/dev/null; then
        record_tool_package_files "${packages[@]}"
    fi
    if declare -F before_tool_purge >/dev/null; then
        before_tool_purge
    fi
    apt-get -y --no-auto-remove --no-download purge "${packages[@]}"
}
