#!/usr/bin/env bash
set -euo pipefail

: "${version:?missing build version}"
arch=$(dpkg --print-architecture)
flutter_arch=$arch
if [[ $arch == amd64 ]]; then flutter_arch=x64; fi
bundle=".dart_tool/pili/linux/build/linux/$flutter_arch/release/bundle"
test -x "$bundle/pilinarafuture"
output="$PWD/dist/release/PiliNaraFuture_linux_${version}_$arch"
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
mkdir -p dist/release
tar -czf "$output.tar.gz" -C "$bundle" .

root="$stage/package"
desktop=io.github.wenxig.pilinarafuture.desktop
mkdir -p "$root/opt/PiliNaraFuture" "$root/usr/bin"
cp -a "$bundle/." "$root/opt/PiliNaraFuture/"
install -Dm644 "assets/linux/$desktop" "$root/usr/share/applications/$desktop"
install -Dm644 assets/images/logo/logo.png "$root/usr/share/icons/hicolor/512x512/apps/pilinarafuture.png"
cp -r assets/linux/DEBIAN "$root/"
chmod 755 "$root/DEBIAN/"{postinst,prerm,postrm}
# Both dpkg and rpm sort ~next.N before the corresponding stable version.
package_version=${RELEASE_VERSION/-/\~}
sed -i -e "s/version_need_change/$package_version/" -e "s/^Architecture:.*/Architecture: $arch/" \
  -e "s/size_need_change/$(du -sk "$root/opt" | cut -f1)/" "$root/DEBIAN/control"
dpkg-deb --build --root-owner-group "$root" "$output.deb"

rm -r "$root/DEBIAN"
ln -s /opt/PiliNaraFuture/pilinarafuture "$root/usr/bin/pilinarafuture"
cat > "$stage/app.spec" <<SPEC
Name: pilinarafuture
Version: $package_version
Release: 1
Summary: PiliNaraFuture desktop client
License: GPL-3.0
%description
Third-party Bilibili client built with Flutter.
%install
mkdir -p "%{buildroot}"
cp -a "$root/." "%{buildroot}/"
%files
/opt/PiliNaraFuture
/usr/bin/pilinarafuture
/usr/share/applications/$desktop
/usr/share/icons/hicolor/512x512/apps/pilinarafuture.png
SPEC
rpmbuild -bb --define "_topdir $stage/rpm" --define 'debug_package %{nil}' "$stage/app.spec"
cp "$stage"/rpm/RPMS/*/pilinarafuture-*.rpm "$output.rpm"

# AppRun resolves the Flutter bundle relative to the mounted image.
rm "$root/usr/bin/pilinarafuture"
ln -s opt/PiliNaraFuture/pilinarafuture "$root/AppRun"
cp "assets/linux/$desktop" "$root/$desktop"
cp assets/images/logo/logo.png "$root/pilinarafuture.png"
machine=$(uname -m)
curl -fLsS --retry 3 -o "$stage/appimagetool" \
  "https://github.com/AppImage/appimagetool/releases/download/continuous/appimagetool-$machine.AppImage"
chmod +x "$stage/appimagetool"
ARCH="$machine" "$stage/appimagetool" --appimage-extract-and-run "$root" "$output.AppImage"
