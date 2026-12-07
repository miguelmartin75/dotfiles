project_setup_prepare() (
    result=$1 branches=$2 container=$3 url=$4
    if [[ -e "$result" ]] || ! mkdir -- "$result.claim"; then
        exit
    fi

    trap 'status=$?; printf "%s\n" "$status" > "$result.tmp" && mv -f -- "$result.tmp" "$result"' EXIT
    trap 'exit 130' INT
    set -o pipefail

    cd -- "$container" || exit "$?"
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
        git clone --bare --progress -- "$url" "$container/.bare" || exit "$?"
    else
        (set -x; git init --bare -- "$container/.bare") || exit "$?"
    fi

    (set -x; git -C "$container" --git-dir=.bare for-each-ref '--format=%(refname:short)' refs/heads) |
        tee -- "$branches"
    exit "$?"
)

project_setup_checkout() (
    result=$1 container=$2 target=$3 branch=$4 orphan=$5
    if [[ -e "$result" ]] || ! mkdir -- "$result.claim"; then
        exit
    fi

    trap 'status=$?; printf "%s\n" "$status" > "$result.tmp" && mv -f -- "$result.tmp" "$result"' EXIT
    trap 'exit 130' INT

    if [[ "$orphan" == 1 ]]; then
        (set -x; git -C "$container" --git-dir=.bare worktree add --orphan -b "$branch" -- "$target")
    else
        (set -x; git -C "$container" --git-dir=.bare worktree add -- "$target" "$branch")
    fi
    exit "$?"
)
