#!/bin/bash

#####ANCHOR Info
# This script to update the versions of .spec files in the current directory.
# GoldenDict-ng is overwritten by Fedora's repository, where it uses version 2026 alway ahead of the latest release.

#####ANCHOR Parameters
### Helper functions
fetch_gitlab_version() {
    # There are 2 types of GitLab repositories:
    # 1. https://gitlab.com/username/repo -> use tags: (/api/v4/projects/:id/repository/tags)
    # 2. https://gitlab.com/namespace/project -> use releases (/api/v4/projects/:id/releases)

    # Extract base domain and project path
    local base_url project_path
    base_url=$(echo "$repo_url" | sed -E 's|^(https://[^/]+).*|\1|')
    project_path=$(echo "$repo_url" | sed -E 's|https://[^/]+/||; s|/-/.*||')
    local project_path_encoded
    project_path_encoded=$(echo "$project_path" | sed 's|/|%2F|g')
    local base_api_url="${base_url}/api/v4/projects/${project_path_encoded}"

    local new_version=""
    local tmp_versions=$(mktemp)

    # Try releases API first
    curl -s "${base_api_url}/releases?per_page=100" |
        grep -oP '"tag_name":"v?\K[0-9]+(\.[0-9]+)*' >>"$tmp_versions"

    # Then try tags if releases empty or missing
    curl -s "${base_api_url}/repository/tags?per_page=100" |
        grep -oP '"name":"v?\K[0-9]+(\.[0-9]+)*' >>"$tmp_versions"

    new_version=$(sort -V "$tmp_versions" | tail -n1)
    rm -f "$tmp_versions"

    if [[ -z "$new_version" ]]; then
        echo "Failed to get version for $repo_url" >&2
        return 1
    fi

    echo "$new_version"
}

function fetch_github_version() {
    local repo_url="$1"
    local new_version
    ### ([^"]*[0-9][^"]*) captures the entire tag string after /tag/, ensuring it terminates with a digit-based version number.
    # [^"]*: Matches anything (any prefix like release/, v, build-) up until it hits a digit.
    # [0-9][^"]*: Ensures it finds the version number and grabs the rest of the string until the closing quote.
    new_version=$(curl -sL "${repo_url}/releases/latest" |
        sed -nE 's|.*href="[^"]*/tag/([^"]*[0-9][^"]*)".*|\1|p' |
        head -n1 |
        sed -E 's/^[^0-9]*//')

    if [[ -z "$new_version" ]]; then
        echo "Failed to get version for $repo_url" >&2
        exit 1
    fi
    echo "$new_version"
}

fetch_zotero_version() {
    # '-D -': prints headers to stdout.'
    local url="https://www.zotero.org/download/client/dl?channel=release&platform=linux-x86_64"
    local final_url new_version

    # Fetch only headers (-I), follow redirects (-L), and extract the last Location header
    final_url=$(curl -Ls -o /dev/null -D - "$url" | grep -i '^location:' | tail -n1 | awk '{print $2}' | tr -d '\r')

    new_version=$(echo "$final_url" | sed -nE 's|.*/release/([0-9.]+)/.*|\1|p')
    if [[ -z "$new_version" ]]; then
        echo "Failed to extract Zotero version from redirect" >&2
        return 1
    fi
    echo "$new_version"
}

fetch_ovito_version() {
    local pages=(
        "https://www.ovito.org/"
        "https://www.ovito.org/download_history/"
    )
    local url html version

    for url in "${pages[@]}"; do
        html=$(curl -fsSL --connect-timeout 5 --max-time 15 "$url") || continue

        version=$(awk '
            !found && match($0, /OVITO[^0-9<]{0,40}[0-9]+\.[0-9]+\.[0-9]+/) {
                s = substr($0, RSTART, RLENGTH)
                if (match(s, /[0-9]+\.[0-9]+\.[0-9]+/)) {
                    print substr(s, RSTART, RLENGTH)
                    found = 1
                }
            }
        ' <<<"$html" 2>/dev/null)

        if [[ -n "$version" ]]; then
            printf '%s\n' "$version"
            return 0
        fi
    done

    return 0
}

function update_spec_version() {
    local spec_file="$1"
    local new_version="$2"
    local store_file="$3"

    current_version=$(grep -E '^Version:' "$spec_file" | awk '{print $2}')
    ### Compare versions using sort -V (version sort)
    ### sort -V handles hyphens and dots (e.g., 26.5.4-Release.ea1a9803)
    if [[ "$new_version" != "$current_version" ]] && [[ "$(printf "%s\n%s" "$current_version" "$new_version" | sort -V | tail -n1)" == "$new_version" ]]; then
        sed -i "s/^Version:[[:space:]]\+$current_version/Version:        $new_version/" "$spec_file"
        tee -a "$store_file" <<<"$spec_file" >/dev/null
    else
        new_version=""
    fi
    printf "%-15s %-15s %s\n" "$current_version" "$new_version" "$spec_file"
}

### initialize store file
store_file="_new_versions.txt"
tee $store_file <<<"" >/dev/null

#####SECTION: From GitHub
printf "%-15s %-15s %s\n" "Old_ver" "New_ver" "File"
printf "%-15s %-15s %s\n" "---------" "---------" "---------"

#####ANCHOR electerm
repo_url="https://github.com/electerm/electerm"
spec_files="tarball_electerm.spec"
new_version=$(fetch_github_version "$repo_url")
update_spec_version "$spec_files" "$new_version" "$store_file"

#####ANCHOR desktop-plus
### old name: github-desktop-plus
repo_url="https://github.com/DesktopPlus/desktop-plus"
spec_files="rpm_desktop-plus.spec"
new_version=$(fetch_github_version "$repo_url")
update_spec_version "$spec_files" "$new_version" "$store_file"

#####ANCHOR OnlyOffice
repo_url="https://github.com/ONLYOFFICE/DesktopEditors"
spec_files="rpm_onlyoffice.spec"
new_version=$(fetch_github_version "$repo_url")
update_spec_version "$spec_files" "$new_version" "$store_file"

#####ANCHOR goldendict-ng
repo_url="https://github.com/xiaoyifang/goldendict-ng"
spec_files="build_goldendict-ng.spec"
new_version=$(fetch_github_version "$repo_url")
update_spec_version "$spec_files" "$new_version" "$store_file"

#####ANCHOR rssguard
repo_url="https://github.com/martinrotter/rssguard"
spec_files="build_rssguard.spec"
new_version=$(fetch_github_version "$repo_url")
update_spec_version "$spec_files" "$new_version" "$store_file"

#####ANCHOR modules
repo_url="https://github.com/envmodules/modules"
spec_files="build_modules.spec"
new_version=$(fetch_github_version "$repo_url")
update_spec_version "$spec_files" "$new_version" "$store_file"

#####ANCHOR FreeFileSync
repo_url="https://github.com/hkneptune/FreeFileSync"
spec_files="runfile_freefilesync.spec"
new_version=$(fetch_github_version "$repo_url")
update_spec_version "$spec_files" "$new_version" "$store_file"

#####ANCHOR Evolution
repo_url="https://gitlab.gnome.org/GNOME/evolution"
spec_files="build_evolution_unify.spec"
new_version=$(fetch_gitlab_version "$repo_url")
update_spec_version "$spec_files" "$new_version" "$store_file"

#####ANCHOR Zotero
spec_files="tarball_zotero.spec"
new_version=$(fetch_zotero_version)
update_spec_version "$spec_files" "$new_version" "$store_file"

#####ANCHOR Ovito
spec_files="tarball_ovito-basic.spec"
new_version=$(fetch_ovito_version)
update_spec_version "$spec_files" "$new_version" "$store_file"

#####ANCHOR photosplice
repo_url="https://github.com/eolix/PhotoSplice"
spec_files="tarball_photosplice.spec"
new_version=$(fetch_github_version "$repo_url")
update_spec_version "$spec_files" "$new_version" "$store_file"

#####ANCHOR solidcraft
repo_url="https://github.com/tangency-labs/solidcraft"
spec_files="tarball_solidcraft.spec"
new_version=$(fetch_github_version "$repo_url")
update_spec_version "$spec_files" "$new_version" "$store_file"

#####ANCHOR flectar-mail
repo_url="https://github.com/flectar/mail"
spec_files="rpm_flectar-mail.spec"
new_version=$(fetch_github_version "$repo_url")
update_spec_version "$spec_files" "$new_version" "$store_file"

#####!SECTION

#################################################################
#####SECTION: Retired

#####ANCHOR helium
# repo_url="https://github.com/imputnet/helium-linux"
# spec_files="tarball_helium.spec"
# new_version=$(fetch_github_version "$repo_url")
# update_spec_version "$spec_files" "$new_version" "$store_file"

#####ANCHOR Ovito
# repo_url="https://gitlab.com/stuko/ovito"
# spec_files="build_ovito.spec"
# new_version=$(fetch_gitlab_version "$repo_url")
# update_spec_version "$spec_files" "$new_version" "$store_file"

#####ANCHOR zed
# repo_url="https://github.com/zed-industries/zed"
# spec_files="tarball_zed.spec"
# new_version=$(fetch_github_version "$repo_url")
# update_spec_version "$spec_files" "$new_version" "$store_file"

#####ANCHOR servo
# repo_url="https://github.com/servo/servo"
# spec_files="tarball_servo.spec"
# new_version=$(fetch_github_version "$repo_url")
# update_spec_version "$spec_files" "$new_version" "$store_file"

#####ANCHOR vscodium
# repo_url="https://github.com/VSCodium/vscodium"
# spec_files="tarball_codium.spec"
# new_version=$(fetch_github_version "$repo_url")
# update_spec_version "$spec_files" "$new_version" "$store_file"

#####ANCHOR tailscale
# repo_url="https://github.com/tailscale/tailscale"
# spec_files="build_tailscale.spec"
# new_version=$(fetch_github_version "$repo_url")
# update_spec_version "$spec_files" "$new_version" "$store_file"

#####ANCHOR freerdp
# repo_url="https://github.com/freerdp/freerdp"
# spec_files="build_freerdp.spec"
# new_version=$(fetch_github_version "$repo_url")
# update_spec_version "$spec_files" "$new_version" "$store_file"

#####ANCHOR Remmina
# repo_url="https://gitlab.com/Remmina/Remmina"
# spec_files="build_remmina.spec"
# new_version=$(fetch_gitlab_version "$repo_url")
# update_spec_version "$spec_files" "$new_version" "$store_file"

#####ANCHOR gitbutler
# repo_url="https://github.com/gitbutlerapp/gitbutler"
# spec_files="build_gitbutler.spec"
# new_version=$(fetch_github_version "$repo_url")
# update_spec_version "$spec_files" "$new_version" "$store_file"

#####ANCHOR pdf4qt
# repo_url="https://github.com/JakubMelka/PDF4QT"
# spec_files="pdf4qt.spec"
# new_version=$(fetch_github_version "$repo_url")
# update_spec_version "$spec_files" "$new_version" "$store_file"

#####ANCHOR Mailspring
### Not support EWS yet
# repo_url="https://github.com/Foundry376/Mailspring"
# spec_files="rpm_mailspring.spec"
# new_version=$(fetch_github_version "$repo_url")
# update_spec_version "$spec_files" "$new_version" "$store_file"

#####ANCHOR rustdesk
# repo_url="https://github.com/rustdesk/rustdesk"
# spec_files="rpm_rustdesk.spec"
# new_version=$(fetch_github_version "$repo_url")
# update_spec_version "$spec_files" "$new_version" "$store_file"

#####ANCHOR rustconn
# repo_url="https://github.com/totoshko88/RustConn"
# spec_files="rpm_rustconn.spec"
# new_version=$(fetch_github_version "$repo_url")
# update_spec_version "$spec_files" "$new_version" "$store_file"

#####ANCHOR Evolution components
# repo_url="https://gitlab.gnome.org/GNOME/evolution-data-server"
# spec_files="build_evolution1-data-server.spec"
# new_version=$(fetch_gitlab_version "$repo_url")
# update_spec_version "$spec_files" "$new_version" "$store_file"

# repo_url="https://gitlab.gnome.org/GNOME/evolution"
# spec_files="build_evolution2.spec"
# new_version=$(fetch_gitlab_version "$repo_url")
# update_spec_version "$spec_files" "$new_version" "$store_file"

# repo_url="https://gitlab.gnome.org/GNOME/evolution-ews"
# spec_files="build_evolution3-ews.spec"
# new_version=$(fetch_gitlab_version "$repo_url")
# update_spec_version "$spec_files" "$new_version" "$store_file"

#####ANCHOR goldendict
# repo_url="https://github.com/goldendict/goldendict"
# spec_files="build_goldendict.spec"
# new_version=$(fetch_github_version "$repo_url")
# update_spec_version "$spec_files" "$new_version" "$store_file"

#####ANCHOR rgitui
# repo_url="https://github.com/noahbclarkson/rgitui"
# spec_files="tarball_rgitui.spec"
# new_version=$(fetch_github_version "$repo_url")
# update_spec_version "$spec_files" "$new_version" "$store_file"

#####ANCHOR Aerion
# repo_url="https://github.com/hkdb/aerion"
# spec_files="build_aerion.spec"
# new_version=$(fetch_github_version "$repo_url")
# update_spec_version "$spec_files" "$new_version" "$store_file"

echo -e "------------ Update Done !------------"
