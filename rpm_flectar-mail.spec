
%global subversion beta.2

Name:           flectar-mail
<<<<<<< Updated upstream
Version:        0.1.0-beta.2
=======
Version:        0.1.0
>>>>>>> Stashed changes
Release:        1%{?dist}
Summary:        Built from the ground up for speed

License:        GNU-v3
URL:            https://github.com/flectar/mail
Source0:        %{url}/releases/download/v%{version}-%{subversion}/flectar-mail-%{version}-%{subversion}-linux-x64.rpm
#ource0:        %{url}/releases/download/v%{version}/flectar-mail-%{version}-linux-x64.rpm



%define debug_package %{nil}
%define __strip /bin/true

%description
Flectar Mail is a lightweight, native home for your email, calendars, and contacts.

%prep
# Nothing to build

%build
# Nothing to build

%install
rm -rf %{buildroot}
mkdir -p %{buildroot}
rpm2cpio %{SOURCE0} | cpio -idmv -D %{buildroot}

### rename
# mv "%{buildroot}%{_datadir}/applications/Turbo Reader.desktop" "%{buildroot}%{_datadir}/applications/flectar-mail.desktop"

%files
%{_bindir}/flectar-mail
%{_libdir}/flectar-mail/libpdfium.so
%{_datadir}/applications/com.flectar.mail.desktop
%{_datadir}/icons/hicolor/*/apps/com.flectar.mail.png
%{_datadir}/icons/hicolor/*/apps/com.flectar.mail.svg
%{_datadir}/doc
%{_datadir}/licenses
%{_datadir}/metainfo

%changelog
%autochangelog
