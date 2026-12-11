#!/usr/bin/env bash
# Run as root in the Rocky 8 build container.
set -euo pipefail

dnf -y distro-sync --refresh
dnf -y install gcc-toolset-14-gcc-c++ make m4 pkgconf-pkg-config \
    python3.12-pip git curl tar xz patch
# shellcheck source=/dev/null
source /opt/rh/gcc-toolset-14/enable
python3.12 -m pip install 'meson>=1.3' 'ninja>=1.10' patchelf

# Rocky 8 ships older versions than Bitwuzla requires. Build against the
# container's glibc and avoid tuning GMP for the particular CI runner's CPU.
cd "$(mktemp -d)"
curl -fsSLO --retry 3 https://ftp.gnu.org/gnu/gmp/gmp-6.3.0.tar.xz
curl -fsSLO --retry 3 https://www.mpfr.org/mpfr-4.2.2/mpfr-4.2.2.tar.xz
sha256sum -c <<'EOF'
a3c2b80201b89e68616f4ad30bc66aee4927c3ce50e33929ca819d5c43538898  gmp-6.3.0.tar.xz
b67ba0383ef7e8a8563734e2e889ef5ec3c3b898a01d00fa0a6869ad81c6ce01  mpfr-4.2.2.tar.xz
EOF
tar xf gmp-6.3.0.tar.xz
tar xf mpfr-4.2.2.tar.xz
(
    cd gmp-6.3.0
    ./configure --disable-static --enable-fat --enable-cxx
    make -j"$(nproc)"
    make install
)
(
    cd mpfr-4.2.2
    ./configure --disable-static --with-gmp=/usr/local
    make -j"$(nproc)"
    make install
)
echo /usr/local/lib > /etc/ld.so.conf.d/bitwuzla.conf
ldconfig
