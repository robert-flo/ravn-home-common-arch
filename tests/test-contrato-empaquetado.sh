#!/usr/bin/env bash

# Contrato offline del empaquetado de ravn-home-common.
#
# La fuente es un repo privado: el archive del tag da 404 sin credenciales, así
# que el paquete se construye desde el tarball vendoreado (comentario del
# PKGBUILD). Este test mide el sha real del tarball y lo compara contra el
# sha fijado en el PKGBUILD y en el .SRCINFO: si alguien toca cualquiera de
# los tres sin los otros, la suite muere antes del run.

set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly SCRIPT_DIR
PACKAGE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
readonly PACKAGE_DIR

die() {
  printf 'FAIL: %s\n' "$1" >&2
  exit 1
}

readonly PKGBUILD="$PACKAGE_DIR/PKGBUILD"
readonly SRCINFO="$PACKAGE_DIR/.SRCINFO"
readonly TARBALL_NAME="ravn-home-common-0.1.1.tar.gz"

test_tarball_is_declared_source() {
  grep -qF 'source=("${pkgname}-${pkgver}.tar.gz")' "$PKGBUILD" || \
    die "el PKGBUILD no declara el tarball vendoreado como única fuente"
}

test_measured_tarball_sha_matches() {
  [[ -f "$PACKAGE_DIR/$TARBALL_NAME" ]] || die "no está el tarball vendoreado"
  local measured pinned srcinfo
  measured="$(sha256sum "$PACKAGE_DIR/$TARBALL_NAME" | awk '{print $1}')"
  pinned="$(grep -oE "[0-9a-f]{64}" "$PKGBUILD" | head -n 1)"
  [[ -n $pinned ]] || die "el PKGBUILD no tiene un sha256 de 64 hex"
  [[ $measured == "$pinned" ]] || die "el sha medido del tarball ($measured) difiere del fijado en el PKGBUILD ($pinned)"
  srcinfo="$(awk '/^\tsha256sums = /{print $3; exit}' "$SRCINFO")"
  [[ $srcinfo == "$pinned" ]] || die "el .SRCINFO ($srcinfo) no coincide con el sha del PKGBUILD ($pinned)"
}

test_pkgver_matches_tarball() {
  local pkgver
  pkgver="$(awk -F= '/^pkgver=/{print $2; exit}' "$PKGBUILD")"
  [[ $pkgver == 0.1.1 ]] || die "el pkgver ($pkgver) no coincide con el tarball vendoreado 0.1.1"
}

test_srcinfo_name_matches_tarball() {
  grep -qF "source = $TARBALL_NAME" "$SRCINFO" || die "el .SRCINFO no declara el tarball vendoreado"
  if grep -qF 'archive/refs/tags' "$SRCINFO"; then
    die "el .SRCINFO fetcha el archive del tag de una fuente privada"
  fi
}

main() {
  test_tarball_is_declared_source
  test_measured_tarball_sha_matches
  test_pkgver_matches_tarball
  test_srcinfo_name_matches_tarball
  printf 'PASS: contrato de empaquetado\n'
}

main "$@"
