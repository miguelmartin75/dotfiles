project_setup_status() {
    local status=$1 state=$2 temporary
    temporary=$(mktemp "$status.XXXXXXXX") &&
        printf '%s\n' "$state" > "$temporary" &&
        mv -f -- "$temporary" "$status"
}

project_setup_prepare() (
    container=$1 url=$2 setup="$1/.project-setup"
    result="$setup/status"
    claim="$setup/prepare.claim"
    staging= started=
    if ! mkdir -- "$claim"; then
        printf 'Repository preparation is already running for %s\n' "$container" >&2
        exit 1
    fi

    trap 'status=$?; if [[ -n "$staging" ]]; then rm -rf -- "$staging"; fi
          if [[ $status != 0 && -n "$started" ]]; then project_setup_status "$result" prepare-failed; fi
          rmdir -- "$claim"' EXIT
    trap 'exit 130' INT
    trap 'exit 143' TERM
    trap 'exit 129' HUP

    cd -- "$container" || exit "$?"
    if [[ -e "$container/.bare" || -L "$container/.bare" ]]; then
        printf 'The repository path already exists: %s\n' "$container/.bare" >&2
        exit 1
    fi
    started=1
    project_setup_status "$result" preparing || exit "$?"
    staging=$(mktemp -d "$setup/git.XXXXXXXX") || exit "$?"

    if [[ -n "$url" ]]; then
        display_url=$url
        if [[ $url == *://* ]]; then
            address=${url#*://}
            authority=${address%%[/?#]*}
            if [[ $authority == *@* ]]; then
                display_url=${url%%://*}://${authority##*@}${address#"$authority"}
            fi
        fi
        printf '+ git clone --bare --progress -- %q %q\n' "$display_url" "$container/.bare"
        git clone --bare --progress -- "$url" "$staging/.bare" || exit "$?"
    else
        (set -x; git init --bare -- "$staging/.bare") || exit "$?"
    fi

    if [[ -e "$container/.git" || -L "$container/.git" ]]; then
        printf 'A checkout already exists at %s\n' "$container" >&2
        exit 1
    fi
    mv -n -- "$staging/.bare" "$container" || exit "$?"
    if [[ -d "$staging/.bare" ]]; then
        printf 'The repository path already exists: %s\n' "$container/.bare" >&2
        exit 1
    fi
    project_setup_status "$result" prepared
)

project_setup_checkout() (
    container=$1 target=$2 branch=$3 orphan=$4
    setup="$container/.project-setup"
    result="$setup/status"
    claim="$setup/checkout.claim"
    started=
    if ! mkdir -- "$claim"; then
        printf 'Checkout is already running for %s\n' "$container" >&2
        exit 1
    fi

    trap 'status=$?; if [[ $status != 0 && -n "$started" ]]; then project_setup_status "$result" checkout-failed; fi
          rmdir -- "$claim"' EXIT
    trap 'exit 130' INT
    trap 'exit 143' TERM
    trap 'exit 129' HUP

    [[ $(cat -- "$result") == checkout-pending ]] || exit 1
    started=1
    project_setup_status "$result" checking-out || exit "$?"
    if [[ "$orphan" == 1 ]]; then
        (set -x; git -C "$container" --git-dir=.bare worktree add --orphan -b "$branch" -- "$target") ||
            exit "$?"
    else
        (set -x; git -C "$container" --git-dir=.bare worktree add -- "$target" "$branch") ||
            exit "$?"
    fi
    project_setup_status "$result" complete
)
