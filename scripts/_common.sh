#!/bin/bash

#=================================================
# COMMON VARIABLES
#=================================================

go_version="1.21"

#=================================================
# PERSONAL HELPERS
#=================================================

# Install the web2mail binary from GitHub releases
install_web2mail_binary() {
    local install_dir=$1
    local app=$2

    local arch
    arch=$(dpkg --print-architecture)

    case "$arch" in
        amd64) release_arch="linux_amd64" ;;
        arm64) release_arch="linux_arm64" ;;
        armhf) release_arch="linux_armv7" ;;
        *) ynh_die "Unsupported architecture: $arch" ;;
    esac

    local version="1.0.0"
    local repo="faisyl/web2mail"
    local binary_url="https://github.com/$repo/releases/download/v$version/web2mail_${version}_${release_arch}.tar.gz"

    ynh_script_progression --message="Downloading $app binary for $arch..." --weight=2

    local tmp_dir
    tmp_dir=$(mktemp -d)

    curl --silent --location "$binary_url" | tar --extract --gzip --directory="$tmp_dir"

    mv "$tmp_dir/web2mail" "$install_dir/bin/$app"
    rm -rf "$tmp_dir"

    chown "$app:$app" "$install_dir/bin/$app"
    chmod 755 "$install_dir/bin/$app"
}

# Download application source (dummy for compatibility)
download_app_source() {
    :
}

#=================================================
# FUTURE OFFICIAL HELPERS
#=================================================
