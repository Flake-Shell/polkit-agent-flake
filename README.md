# polkit-agent-flake
`polkit-agent-flake` is the polkit helper for Flake Shell, this is a fork of `lxqt-policykit`.

## Installing
### Compiling sources

Build with Bazel 9 or Bazelisk, a C++20 compiler, pkg-config, and Python 3.
Install the development packages for Qt 6.8 or newer (including Qt Declarative
and Linguist Tools), Qt6Xdg (libqtxdg), and polkit-qt6. Bazel discovers those
libraries through pkg-config and links the LXQt sources used by the agent
from `lib/liblxqt` into the executable as a private static library. For a
custom SDK prefix, pass
`--repo_env=PKG_CONFIG_PATH=/path/to/lib/pkgconfig`.

```sh
bazel build -c opt //:polkit-agent-flake
bazel build //:qmllint
bazel run -c opt //:install -- --destdir /tmp/polkit-agent-stage
```

The installer places the executable and man page under `/usr` and the compiled catalogs
under `/usr/share/lxqt/translations/polkit-agent-flake`. Use `--prefix` to
change the executable and man-page prefix, or `--help` to list the individual
path overrides. Set `DESTDIR` or pass `--destdir` to stage all files.

Run `bazel run //:update-translations` to refresh the source translation catalogs.

### Distribution packages

On Debian, put Bazel 9 on `PATH`, then run the following from the checkout root.
The `.deb` is written to the parent directory.

```sh
sudo apt-get build-dep ./
dpkg-buildpackage -us -uc -b
```

On Arch Linux, run `makepkg` from the `arch` directory. The recipe builds the
local checkout and writes the package to that directory.

```sh
cd arch
makepkg --syncdeps --cleanbuild
```

On FreeBSD 15 (amd64), install the build dependencies from the `latest`
package repository, then run the build from the checkout root. The package
uses the version in `arch/PKGBUILD` and is written to `dist/`.

```sh
# Install build dependencies as root
pkg install bazel9 bash pkgconf python3 libqt6xdg polkit polkit-qt-1-qt6 qt6-base qt6-declarative qt6-tools qt6-wayland

./build-freebsd

# Install the generated package as root
pkg add dist/polkit-agent-flake-*-freebsd15-amd64.pkg
```

## Usage

Add this command to your graphical session's startup script after the
display and D-Bus environment are available.

```sh
polkit-agent-flake &
```

The package can be installed alongside `lxqt-policykit`. Start one PolicyKit
authentication agent in each graphical session.

### Copying
This project is licensed under GNU LESSER GENERAL PUBLIC LICENSE Version 2.1.
You may find a copy of the license [here](./COPYING).
