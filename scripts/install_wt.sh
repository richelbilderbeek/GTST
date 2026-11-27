#!/bin/bash
#
# Builds and installs Wt 3.7.1, which is no longer packaged by Ubuntu.
#
# Usage, from the root of this repository:
#
#   ./scripts/install_wt.sh [install_folder]
#
# The default install folder is ~/wt3.
# Used by .github/workflows/check_build.yaml
#
set -e

wt_dir="${1:-${HOME}/wt3}"

# Use sudo only if the install folder cannot be written to
sudo_if_needed=""
mkdir -p "${wt_dir}" 2>/dev/null || true
if [ ! -w "${wt_dir}" ]; then
  sudo_if_needed="sudo"
fi

if [ -f "${wt_dir}/lib/libwt.so" ]; then
  echo "Wt is already installed in ${wt_dir}"
else
  wt_src=$(mktemp -d)
  git clone --depth 1 --branch 3.7.1 https://github.com/emweb/wt "${wt_src}"
  # Recent Boost versions do not include BOOST_FOREACH indirectly anymore
  sed -i '0,/^#include/s//#include <boost\/foreach.hpp>\n#include/' "${wt_src}/src/Wt/Render/CssParser.C"
  cmake -S "${wt_src}" -B "${wt_src}/build" \
    -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="${wt_dir}" \
    -DBUILD_EXAMPLES=OFF -DBUILD_TESTS=OFF -DENABLE_LIBWTTEST=OFF \
    -DENABLE_SQLITE=OFF -DENABLE_POSTGRES=OFF -DENABLE_FIREBIRD=OFF \
    -DENABLE_MYSQL=OFF -DENABLE_MSSQLSERVER=OFF -DENABLE_QT4=OFF -DENABLE_QT5=OFF \
    -DENABLE_PANGO=OFF -DENABLE_HARU=OFF -DENABLE_OPENGL=OFF -DENABLE_SSL=OFF \
    -DCONNECTOR_FCGI=OFF
  make -C "${wt_src}/build" -j"$(nproc)"
  ${sudo_if_needed} make -C "${wt_src}/build" install
fi

# Some code includes the Wt headers with a '.h' extension, e.g. '<Wt/WLabel.h>',
# which Wt 3 does not have. Add these as links
for folder in "${wt_dir}/include/Wt" "${wt_dir}"/include/Wt/*/
do
  for header in "${folder}"/W*
  do
    if [ -f "${header}" ] && [[ "$(basename "${header}")" != *.* ]] && [ ! -e "${header}.h" ]; then
      ${sudo_if_needed} ln -s "$(basename "${header}")" "${header}.h"
    fi
  done
done
echo "Wt is installed in ${wt_dir}"
