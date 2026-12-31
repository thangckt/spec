### REF: https://www.zotero.org/support/dev/client_coding/building_the_desktop_app
### building Zotero from source (dependences: nodejs, npm) is quite complex and may still have issues -> Use the official binary (Recommended)
### Note on changing download URL in Zotero 8:
# Zetero 7: https://download.zotero.org/client/release/7.0.32/Zotero-7.0.32_linux-x86_64.tar.bz2
# Zotero 8: https://download.zotero.org/client/release/8.0/Zotero-8.0_linux-x86_64.tar.xz

Name:           zotero
Version:        11.0.1
Release:        1%{?dist}
Summary:        Zotero Reference Manager

License:        AGPL-3.0-only
URL:            https://www.zotero.org/
Source0:        https://download.zotero.org/client/release/%{version}/Zotero-%{version}_linux-x86_64.tar.xz

%global debug_package %{nil}
%global _build_id_links none

AutoReqProv: no

%description
Zotero is a free, easy-to-use tool to help you collect, organize, cite, and share research. This package contains the official Zotero binary.

%prep
%setup -q -n Zotero_linux-x86_64

%build
# Nothing to build - this is a binary package

%install
### Disable the RPATH QA check (avoid using: chrpath, patchelf)
export QA_RPATHS=$((0x0001|0x0002))

### Install whole zotero package under /usr/libexec/zotero
mkdir -p %{buildroot}%{_libexecdir}/zotero
cp -rp * %{buildroot}%{_libexecdir}/zotero/

### Wrapper script for main executable in /usr/bin/zotero
mkdir -p %{buildroot}%{_bindir}
cat > %{buildroot}%{_bindir}/zotero << 'EOF'
#!/bin/bash
export LD_LIBRARY_PATH=/usr/libexec/zotero:$LD_LIBRARY_PATH
exec /usr/libexec/zotero/zotero "$@"
EOF
chmod +x %{buildroot}%{_bindir}/zotero

### Create desktop file
cat > zotero.desktop << 'EOF'
[Desktop Entry]
Name=Zotero
Comment=Zotero Reference Manager
Exec=zotero
Icon=zotero
Type=Application
Categories=Office;Education;Science;
EOF
install -Dpm644 zotero.desktop %{buildroot}%{_datadir}/applications/zotero.desktop

### Install icon
install -Dpm644 icons/icon128.png %{buildroot}%{_datadir}/icons/hicolor/128x128/apps/zotero.png

%files
%{_bindir}/zotero
%{_libexecdir}/zotero/
%{_datadir}/applications/zotero.desktop
%{_datadir}/icons/hicolor/128x128/apps/zotero.png

%changelog
%autochangelog