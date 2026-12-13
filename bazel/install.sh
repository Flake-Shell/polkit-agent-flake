#!/usr/bin/env bash
set -euo pipefail

runfiles=${RUNFILES_DIR:-"$0.runfiles"}
agent="$runfiles/$1"
desktop="$runfiles/$2"
manpage="$runfiles/$3"
shift 3

catalogs=()
while [[ $1 != -- ]]; do
    catalogs+=("$runfiles/$1")
    shift
done
shift

prefix=/usr
destdir=${DESTDIR:-}
bindir=
mandir=
translations_dir=/usr/share/lxqt/translations/polkit-agent-flake
autostart_dir=

usage() {
    printf '%s\n' 'Usage: bazel run //:install -- [--prefix DIR] [--destdir DIR] [--bindir DIR]' \
        '                               [--mandir DIR] [--translations-dir DIR] [--autostart-dir DIR]'
}

while (( $# )); do
    case $1 in
        --help|-h) usage; exit 0 ;;
        --prefix|--destdir|--bindir|--mandir|--translations-dir|--autostart-dir)
            if (( $# < 2 )) || [[ -z $2 || $2 == --* ]]; then
                printf 'Missing directory for %s\n' "$1" >&2
                exit 2
            fi
            case $1 in
                --prefix) prefix=$2 ;;
                --destdir) destdir=$2 ;;
                --bindir) bindir=$2 ;;
                --mandir) mandir=$2 ;;
                --translations-dir) translations_dir=$2 ;;
                --autostart-dir) autostart_dir=$2 ;;
            esac
            shift 2
            ;;
        *) usage >&2; exit 2 ;;
    esac
done

bindir=${bindir:-"$prefix/bin"}
mandir=${mandir:-"$prefix/share/man"}
for directory in "$prefix" "$bindir" "$mandir" "$translations_dir"; do
    if [[ $directory != /* ]]; then
        printf 'Install directory must be absolute: %s\n' "$directory" >&2
        exit 2
    fi
done
if [[ -n $autostart_dir && $autostart_dir != /* ]]; then
    printf 'Install directory must be absolute: %s\n' "$autostart_dir" >&2
    exit 2
fi

if [[ -n $destdir && $destdir != /* ]]; then
    destdir="${BUILD_WORKSPACE_DIRECTORY:-$PWD}/$destdir"
fi

mkdir -p "$destdir$bindir" "$destdir$mandir/man1" "$destdir$translations_dir"
install -m 755 "$agent" "$destdir$bindir/polkit-agent-flake"
install -m 644 "$manpage" "$destdir$mandir/man1/polkit-agent-flake.1"
install -m 644 "${catalogs[@]}" "$destdir$translations_dir/"
if [[ -n $autostart_dir ]]; then
    install -Dm 644 "$desktop" "$destdir$autostart_dir/polkit-agent-flake.desktop"
fi
