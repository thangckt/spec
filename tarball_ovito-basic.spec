### From Ovito 3.17.2, Ovito stop sharing source code, therefore must download prebuilt binary


Name:           ovito-basic
Version:        3.18.0
Release:        1%{?dist}
Summary:        OVITO - Open Visualization Tool (GUI)

License:        MIT
URL:            https://gitlab.com/stuko/ovito
Source0:        https://www.ovito.org/download/master/ovito-basic-%{version}-x86_64.tar.xz
Source1:        https://www.ovito.org/_astro/ovito_logo_256.BAk4uGrH.png


%global debug_package %{nil}
%global _build_id_links none

AutoReqProv: no

%description
OVITO is a scientific data visualization and analysis software for atomistic, molecular and other particle-based simulations.

%prep
%setup -q -n ovito-basic-%{version}-x86_64

%build
# Nothing to build - this is a binary package

%install
### Copy all extracted files to /usr/libexec/ovito
mkdir -p %{buildroot}%{_libexecdir}/ovito
cp -rp * %{buildroot}%{_libexecdir}/ovito/

### Symlink to main executable
mkdir -p %{buildroot}%{_bindir}
ln -sf %{_libexecdir}/ovito/bin/ovito %{buildroot}%{_bindir}/ovito

### Create desktop file
cat > ovito.desktop << 'EOF'
[Desktop Entry]
Name=OVITO Basic
GenericName=Scientific Visualization Tool
# Exec=env QT_QPA_PLATFORM=xcb ovito
Exec=env ovito
Icon=ovito
Type=Application
Terminal=false
Categories=Science;Education;Graphics;
EOF
install -Dpm644 ovito.desktop %{buildroot}%{_datadir}/applications/ovito.desktop

### Install icon
install -Dpm644 %{SOURCE1} %{buildroot}%{_datadir}/icons/hicolor/scalable/apps/ovito.png

%files
%{_bindir}/ovito
%{_libexecdir}/ovito/
%{_datadir}/applications/ovito.desktop
%{_datadir}/icons/hicolor/scalable/apps/ovito.png

%changelog
%autochangelog