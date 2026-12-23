# Shared helpers for tool installers; source this file from Bash.

GIT_MIRROR="${GIT_MIRROR:-}"
GIT_MIRROR_LOCAL=false
SETUP_PROFILE="${SETUP_PROFILE:-false}"
SETUP_ALTERNATIVE="${SETUP_ALTERNATIVE:-false}"

# Standalone installers also accept a relative mirror path through the environment.
if [ -n "$GIT_MIRROR" ]; then
    if [ -d "$GIT_MIRROR" ]; then
        GIT_MIRROR="$(realpath "$GIT_MIRROR")"
        GIT_MIRROR_LOCAL=true
    elif [[ "$GIT_MIRROR" != *://* && "$GIT_MIRROR" != *:* ]]; then
        echo "Git mirror directory does not exist: $GIT_MIRROR" >&2
        exit 1
    fi
fi

clone_tool() {
    local repo="$1" destination="$2" source candidate git_dir escaped_git_dir base
    if [ "$GIT_MIRROR_LOCAL" = true ]; then
        source=""
        for candidate in "$GIT_MIRROR/$repo" "$GIT_MIRROR/$repo.git" \
                         "$GIT_MIRROR/${repo##*/}" "$GIT_MIRROR/${repo##*/}.git"; do
            if [ -d "$candidate" ]; then
                source="$(realpath "$candidate")"
                break
            fi
        done
        if [ -z "$source" ]; then
            echo "No local mirror for $repo in $GIT_MIRROR (expected OWNER/REPO[.git] or REPO[.git])" >&2
            return 1
        fi
        # upload-pack treats the source as a Git directory, including .git in a
        # working tree. Resolve it with trust scoped to the supplied worktree.
        git_dir="$(git -c "safe.directory=$source" -C "$source" rev-parse --absolute-git-dir)"
        # --no-local avoids cross-owner hardlinks. Trust only this explicitly
        # supplied Git directory in upload-pack; clone's -c is not forwarded.
        # Quote for /bin/sh, including paths containing spaces or single quotes.
        escaped_git_dir="${git_dir//\'/\'\\\'\'}"
        git clone --no-local --upload-pack="git -c 'safe.directory=$escaped_git_dir' upload-pack" \
            -- "$source" "$destination"
    else
        base="${GIT_MIRROR:-https://github.com}"
        git clone -- "${base%/}/$repo" "$destination"
    fi
}

setup_tool_environment() {
    local tool="$1" bin_dir="$2" priority="$3" executable name profile
    local query key value rest slave
    local -a executables=() slave_args=()
    local -A slave_master=() slave_link=()
    if [ "$SETUP_ALTERNATIVE" = true ]; then
        # Use /usr/bin so a minimal non-login PATH=/usr/bin:/bin also works.
        bin_dir="$(realpath "$bin_dir")"
        for executable in "$bin_dir"/*; do
            [ -f "$executable" ] && [ -x "$executable" ] || continue
            name="${executable##*/}"
            # LLVM also ships aliases such as clang-19; leave those to apt.
            [[ "$name" =~ -[0-9]+$ ]] && continue
            if [ -e "/usr/bin/$name" ] && [ ! -L "/usr/bin/$name" ]; then
                echo "Cannot configure alternative $name: /usr/bin/$name is not a symlink" >&2
                return 1
            fi
            executables+=("$executable")
            # Preserve existing command groups, e.g. clang++ as a slave of clang.
            query="$(LC_ALL=C update-alternatives --query "$name" 2>/dev/null)" || continue
            while read -r key value rest; do
                case "$key" in
                    Status:) break ;;
                    *:) continue ;;
                esac
                [[ "$key" =~ -[0-9]+$ ]] && continue
                if [ -n "$value" ] && [ -f "$bin_dir/$key" ] && [ -x "$bin_dir/$key" ]; then
                    slave_master["$key"]="$name"
                    slave_link["$key"]="$value"
                fi
            done <<< "$query"
        done
        for executable in "${executables[@]}"; do
            name="${executable##*/}"
            [ -z "${slave_master[$name]:-}" ] || continue
            slave_args=()
            for slave in "${!slave_master[@]}"; do
                if [ "${slave_master[$slave]}" = "$name" ]; then
                    slave_args+=(--slave "${slave_link[$slave]}" "$slave" "$bin_dir/$slave")
                fi
            done
            update-alternatives --install "/usr/bin/$name" "$name" "$executable" "$priority" "${slave_args[@]}"
            # --install alone preserves a previously selected manual alternative.
            update-alternatives --set "$name" "$executable"
        done
    fi
    if [ "$SETUP_PROFILE" = true ]; then
        install -d -m 0755 /etc/profile.d
        profile="/etc/profile.d/xs-env-$tool.sh"
        case "$tool" in
            llvm)
                cat > "$profile" <<'EOF'
# Managed by xs-env setup-tools.sh --setup-profile.
case ":${PATH-}:" in
    *:/usr/local/llvm/bin:*) ;;
    *) PATH="/usr/local/llvm/bin${PATH:+:$PATH}" ;;
esac
export PATH
EOF
                ;;
            java)
                cat > "$profile" <<'EOF'
# Managed by xs-env setup-tools.sh --setup-profile.
JAVA_HOME=/opt/graalvm-jdk-21
case ":${PATH-}:" in
    *:/opt/graalvm-jdk-21/bin:*) ;;
    *) PATH="/opt/graalvm-jdk-21/bin${PATH:+:$PATH}" ;;
esac
export JAVA_HOME PATH
EOF
                ;;
        esac
        chmod 0644 "$profile"
        echo "Installed $profile; login shells load it on their next login."
    fi
}
