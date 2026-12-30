#!/bin/sh
# Build llama-swap and install the exe to a stable location for NSSM.
# Usage: ./scripts/build.sh [--install-dir DIR] [--install-name NAME]
#        [--target GOOS/GOARCH] [--service NAME] [--restart-service]
#        [--no-install]
# Env: LLAMA_SWAP_INSTALL_DIR, LLAMA_SWAP_INSTALL_NAME, LLAMA_SWAP_TARGET,
#      LLAMA_SWAP_SERVICE, LLAMA_SWAP_RESTART_SERVICE=1, LLAMA_SWAP_KEEP_BACKUP=0
set -eu

cd "$(dirname "$0")/.."

INSTALL_DIR=${LLAMA_SWAP_INSTALL_DIR:-}
INSTALL_NAME=${LLAMA_SWAP_INSTALL_NAME:-llama-swap.exe}
TARGET=${LLAMA_SWAP_TARGET:-windows/amd64}
SERVICE=${LLAMA_SWAP_SERVICE:-llama-swap}
RESTART_SERVICE=${LLAMA_SWAP_RESTART_SERVICE:-0}
KEEP_BACKUP=${LLAMA_SWAP_KEEP_BACKUP:-1}
INSTALL=1

usage() {
    cat >&2 <<EOF
Usage: $0 [--install-dir DIR] [--install-name NAME] [--target GOOS/GOARCH]
          [--service NAME] [--restart-service] [--no-install]
Defaults: install dir ${INSTALL_DIR:-<auto>}, name $INSTALL_NAME,
          target $TARGET, service $SERVICE
EOF
    exit 2
}

while [ $# -gt 0 ]; do
    case "$1" in
        --install-dir) [ $# -ge 2 ] || usage; INSTALL_DIR=$2; shift 2 ;;
        --install-name) [ $# -ge 2 ] || usage; INSTALL_NAME=$2; shift 2 ;;
        --target) [ $# -ge 2 ] || usage; TARGET=$2; shift 2 ;;
        --service) [ $# -ge 2 ] || usage; SERVICE=$2; shift 2 ;;
        --restart-service) RESTART_SERVICE=1; shift ;;
        --no-install) INSTALL=0; shift ;;
        -h|--help) usage ;;
        *) echo "unknown argument: $1" >&2; usage ;;
    esac
done

case "$(uname -s)" in
    MINGW*|CYGWIN*) [ -n "$INSTALL_DIR" ] || INSTALL_DIR=/c/portapps/llama-swap ;;
    *) [ -n "$INSTALL_DIR" ] || INSTALL_DIR="$HOME/.local/bin" ;;
esac
[ -n "$INSTALL_DIR" ] || INSTALL_DIR=/c/portapps/llama-swap

GOOS=${TARGET%%/*}
GOARCH=${TARGET#*/}
[ "$GOOS" != "$TARGET" ] && [ -n "$GOARCH" ] || {
    echo "invalid --target $TARGET, expected GOOS/GOARCH" >&2; exit 1; }
EXE_SUFFIX=
[ "$GOOS" = windows ] && EXE_SUFFIX=.exe
case "$INSTALL_NAME" in
    *.exe) [ "$GOOS" = windows ] || { echo "--install-name $INSTALL_NAME but target is $GOOS" >&2; exit 1; } ;;
    *) [ "$GOOS" != windows ] || INSTALL_NAME=$INSTALL_NAME.exe ;;
esac

MISSING=
for TOOL in go node npm git tar; do
    command -v "$TOOL" >/dev/null 2>&1 || MISSING="$MISSING $TOOL"
done
[ -z "$MISSING" ] || { echo "missing required tools:$MISSING" >&2; exit 1; }
if [ "$RESTART_SERVICE" = 1 ] && ! command -v nssm >/dev/null 2>&1; then
    echo "--restart-service needs nssm on PATH" >&2; exit 1
fi

if [ "$INSTALL" = 1 ]; then
    mkdir -p "$INSTALL_DIR"
    TMP_BUILD="$INSTALL_DIR/.${INSTALL_NAME}.tmp.$$"
    DEST="$INSTALL_DIR/$INSTALL_NAME"
else
    mkdir -p build
    TMP_BUILD="build/.llama-swap-${GOOS}-${GOARCH}${EXE_SUFFIX}.tmp.$$"
    DEST="build/llama-swap-${GOOS}-${GOARCH}${EXE_SUFFIX}"
fi
cleanup() { [ -f "$TMP_BUILD" ] && rm -f "$TMP_BUILD" || true; }
trap cleanup EXIT INT TERM HUP

GIT_VERSION=$(git describe --abbrev=6 --tags 2>/dev/null || echo devel)
GIT_HASH=$(git rev-parse --short HEAD 2>/dev/null || echo unknown)
[ -n "$(git status --porcelain 2>/dev/null)" ] && GIT_HASH="$GIT_HASH+"
BUILD_DATE=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
LDFLAGS="-X main.commit=$GIT_HASH -X main.version=$GIT_VERSION -X main.date=$BUILD_DATE"

echo "==> UI"
if [ ! -f ui/node_modules/.stamp ] || [ ui/package.json -nt ui/node_modules/.stamp ] \
   || [ ui/package-lock.json -nt ui/node_modules/.stamp ]; then
    (cd ui && npm ci)
    touch ui/node_modules/.stamp
fi
(cd ui && npm run build)

echo "==> embed_src"
SRC_DIR=internal/mcptools/sourcecode/_src
rm -rf "$SRC_DIR"
mkdir -p "$SRC_DIR"
if [ -e .git ]; then
    git ls-files -z --cached --others --exclude-standard -- '*.go' 'ui/*.ts' 'ui/*.svelte' \
        ':(exclude)*_test.go' ':(exclude)*.test.ts'
else
    find . -name node_modules -prune -o -path "./$SRC_DIR" -prune -o -type f \
        \( \( -name '*.go' ! -name '*_test.go' \) -o \( -path './ui/*' \
        \( \( -name '*.ts' ! -name '*.test.ts' \) -o -name '*.svelte' \) \) \) -print0
fi | tar -cf - --null -T - | tar -xf - -C "$SRC_DIR"

echo "==> go build $GOOS/$GOARCH"
CGO_ENABLED=0 GOOS=$GOOS GOARCH=$GOARCH \
    go build -tags embed_ui,embed_src -ldflags="$LDFLAGS" -o "$TMP_BUILD" .

if [ "$INSTALL" = 1 ]; then
    if [ "$RESTART_SERVICE" = 1 ]; then
        echo "==> stopping NSSM service $SERVICE"
        nssm stop "$SERVICE" || true
    fi
    if [ -f "$DEST" ] && [ "$KEEP_BACKUP" != 0 ]; then
        BACKUP="$DEST.bak-$(date +%Y%m%d-%H%M%S)"
        echo "==> backing up $DEST to $BACKUP"
        mv "$DEST" "$BACKUP"
    fi
    mv "$TMP_BUILD" "$DEST"
    trap - EXIT INT TERM HUP
    if [ "$RESTART_SERVICE" = 1 ]; then
        echo "==> starting NSSM service $SERVICE"
        nssm start "$SERVICE"
    fi
    echo "installed: $DEST"
    "$DEST" -version || true
    if [ "$GOOS" = windows ] && [ "$DEST" != "build/llama-swap-${GOOS}-${GOARCH}${EXE_SUFFIX}" ]; then
        cp "$DEST" "build/llama-swap-${GOOS}-${GOARCH}${EXE_SUFFIX}" 2>/dev/null \
            || echo "warning: build/ copy skipped (running exe locked?)" >&2
    fi
else
    mv "$TMP_BUILD" "$DEST"
    trap - EXIT INT TERM HUP
    echo "built: $DEST"
    "$DEST" -version || true
fi
