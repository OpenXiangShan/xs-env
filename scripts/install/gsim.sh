# Install gsim

set -euo pipefail

source "$(dirname "$(realpath "${BASH_SOURCE[0]}")")/utils.sh"

export DEBIAN_FRONTEND=noninteractive

# Pin gsim version to provide a stable docker image release
GSIM_VERSION="master-2026-12-23-721428c"
WORKDIR="$(mktemp -d)"
INSTALLDIR="/usr/local/share/gsim"

function cleanup {
    rm -rf ${WORKDIR}
}
trap cleanup EXIT

echo "Installing deps for gsim..."
apt-get update
apt-get install -y \
    libgmp-dev \
    zlib1g-dev

echo "Cloning gsim ${GSIM_VERSION}..."
clone_tool OpenXiangShan/gsim "${WORKDIR}"
cd "${WORKDIR}"
git checkout ${GSIM_VERSION}

echo "Compiling gsim ${GSIM_VERSION}..."
make build-gsim -j$(nproc)

echo "Installing gsim ${GSIM_VERSION}..."
rm -rf "${INSTALLDIR}"
install -d -m 0755 "${INSTALLDIR}/bin" /usr/local/bin
install -m 0755 build/gsim/gsim "${INSTALLDIR}/bin/gsim"
ln -sf "${INSTALLDIR}/bin/gsim" /usr/local/bin/gsim
gsim --version
