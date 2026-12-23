# Install grhsim

set -euo pipefail

export DEBIAN_FRONTEND=noninteractive

# Pin grhsim version to provide a stable docker image release
GRHSIM_VERSION="v0.3.0"
WORKDIR="$(mktemp -d)"
INSTALLDIR="/usr/local/share/grhsim"

function cleanup {
    rm -rf -- "${WORKDIR}"
}
trap cleanup EXIT

echo "Installing deps for grhsim..."
apt-get update
apt-get install -y \
    git \
    ca-certificates \
    build-essential \
    cmake \
    ninja-build \
    pkg-config \
    python3 \
    python3-venv \
    python3-pip \
    python3-dev \
    zlib1g-dev \
    libhwloc-dev

# Use the pinned LLVM toolchain installed by setup-tools.sh.
if ! command -v clang >/dev/null 2>&1 || ! command -v clang++ >/dev/null 2>&1; then
    echo "clang and clang++ are required to build GRHSIM; run setup-tools.sh first to install the pinned LLVM release." >&2
    exit 1
fi

echo "Cloning grhsim ${GRHSIM_VERSION}..."
git clone https://github.com/Wolf-Tungsten/grhsim "${WORKDIR}"
cd "${WORKDIR}"
git checkout "${GRHSIM_VERSION}"

echo "Compiling grhsim ${GRHSIM_VERSION}..."
# Build in the final location because the virtual environment uses absolute paths.
rm -rf "${INSTALLDIR}"
install -d -m 0755 /usr/local/share /usr/local/bin
mv "${WORKDIR}" "${INSTALLDIR}"
chmod 0755 "${INSTALLDIR}"
cd "${INSTALLDIR}"
PIP_NO_CACHE_DIR=1 ./install.sh

echo "Trimming grhsim ${GRHSIM_VERSION}..."
# Keep the source layout expected by the launchers, without sources or build artifacts.
install -d -m 0755 "${WORKDIR}"
cp -a --parents \
    bin docs example skills LICENSE README.md Makefile \
    python-wheel/pyproject.toml python-wheel/README.md \
    build/wolvrix/libwolvrix-libfst.a \
    wolvrix/external/libfst/src/fstapi.h \
    wolvrix/docs/ingest/firrtl-effects.md \
    "${WORKDIR}"
mv build/venv "${WORKDIR}/build/venv"
cd "${WORKDIR}"
rm -rf "${INSTALLDIR}"
mv "${WORKDIR}" "${INSTALLDIR}"
cd "${INSTALLDIR}"

echo "Installing grhsim ${GRHSIM_VERSION}..."
ln -sf "${INSTALLDIR}/bin/grhsim" /usr/local/bin/grhsim
ln -sf "${INSTALLDIR}/bin/grhsim-coverage" /usr/local/bin/grhsim-coverage
# Check that the Python bindings load after removing the native build tree.
build/venv/bin/python -I -c 'import wolvrix; wolvrix.Session().close()'
grhsim --version
grhsim --cflags
grhsim --ldflags
grhsim --skill-path
grhsim-coverage --help
