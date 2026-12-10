set -e

check_checkout() (
    scratch=$(mktemp -d -t project-check-index.XXXXXXXXXX)
    trap 'rm -rf -- "$scratch"' EXIT
    status=(-c core.fsmonitor=false status --porcelain=v1 -z
            --untracked-files=all --ignored --ignore-submodules=none)

    GIT_OPTIONAL_LOCKS=0 git "${status[@]}" > "$scratch/status"
    if [[ -s $scratch/status ]]; then
        printf 'Commit changes and move untracked or ignored files out of %q first\n' "$PWD" >&2
        exit 1
    fi

    git ls-files -v -z > "$scratch/entries"
    while IFS= read -r -d '' entry; do
        path=${entry:2}
        case ${entry:0:1} in
            S|s) [[ -e ./$path || -L ./$path ]] || continue ;;
            [a-z]) ;;
            *) continue ;;
        esac
        printf '%s\0' "$path"
    done < "$scratch/entries" > "$scratch/flagged"

    if [[ -s $scratch/flagged ]]; then
        index=$(git rev-parse --path-format=absolute --git-path index)
        cp -- "$index" "$scratch/index"
        export GIT_INDEX_FILE=$scratch/index
        git update-index --no-assume-unchanged -z --stdin < "$scratch/flagged"
        git update-index --no-skip-worktree -z --stdin < "$scratch/flagged"
        GIT_OPTIONAL_LOCKS=0 git "${status[@]}" > "$scratch/status"
        if [[ -s $scratch/status ]]; then
            printf 'Commit changes hidden by Git index flags in %q first\n' "$PWD" >&2
            exit 1
        fi
    fi
)

mode=$1
shift
if [[ $mode == submodule ]]; then
    check_checkout
else
    for tree in "$@"; do
        (
            cd -- "$tree"
            check_checkout
            if [[ $mode == recursive && -e .gitmodules ]]; then
                export PROJECT_CHECK_BASH=$BASH_EXECUTION_STRING
                git submodule foreach --quiet --recursive 'bash -c "$PROJECT_CHECK_BASH" bash submodule'
            fi
        )
    done
fi
