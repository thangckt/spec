Name:           ardia
Version:        0.2.52
Release:        1%{?dist}
Summary:        An open-source Chromium browser

License:        GPLv3
URL:            https://github.com/ardia-browser/ardia
Source0:        %{url}/releases/download/v%{version}/Ardia-%{version}-linux-x64.tar.xz

BuildRequires:  desktop-file-utils libglibutil-devel
Requires:       vulkan-loader

# Disable debuginfo packaging and stripping for pre-compiled binaries
%global debug_package %{nil}
%global __strip /bin/true

%description
An open-source Chromium browser with a collapsible sidebar, split views and built-in uBlock Origin.

%prep
%autosetup -n ardia

%build
# Pre-compiled binary distribution.

%install
### Copy all extracted files to /usr/libexec/ardia
mkdir -p %{buildroot}%{_libexecdir}/ardia
cp -rp * %{buildroot}%{_libexecdir}/ardia/

### Create symlink for main executable (wrapper existed)
mkdir -p %{buildroot}%{_bindir}
ln -sf %{_libexecdir}/ardia/lib/ardia %{buildroot}%{_bindir}/ardia

### Create desktop file (replace the existing one in the tarball)
### Must name 'org.chromium.Chromium.desktop' to avoid duplicate running apps
rm -f *.desktop
cat > org.chromium.Chromium.desktop <<'EOF'
[Desktop Entry]
Name=Ardia
GenericName=Web Browser
Exec=ardia %U
StartupWMClass=org.chromium.Chromium
Terminal=false
Icon=ardia
Type=Application
Categories=Network;WebBrowser;
MimeType=application/pdf;application/rdf+xml;application/rss+xml;application/xhtml+xml;application/xhtml_xml;application/xml;image/gif;image/jpeg;image/png;image/webp;text/html;text/xml;x-scheme-handler/http;x-scheme-handler/https;
Actions=new-window;new-private-window;

[Desktop Action new-window]
Name=New Window
Exec=ardia %U

[Desktop Action new-private-window]
Name=New Incognito Window
Exec=ardia --incognito %U
EOF

desktop-file-validate org.chromium.Chromium.desktop
install -Dpm644 org.chromium.Chromium.desktop %{buildroot}%{_datadir}/applications/org.chromium.Chromium.desktop

### Copy icon
install -Dpm644 share/icons/hicolor/256x256/apps/ardia.png %{buildroot}%{_datadir}/icons/hicolor/256x256/apps/ardia.png

%files
%{_bindir}/ardia
%{_libexecdir}/ardia/
%{_datadir}/applications/org.chromium.Chromium.desktop
%{_datadir}/icons/hicolor/256x256/apps/ardia.png

%post
%{_bindir}/update-desktop-database &> /dev/null || :

%changelog
%autochangelog
