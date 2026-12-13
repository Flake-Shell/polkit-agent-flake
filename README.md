# FlakeShell Polkit Agent
`polkit-agent-flake` is the polkit helper for Flake Shell, this is a fork of `lxqt-policykit`.

## Installing
### Compiling sources

Runtime dependencies are polkit-qt6, Qt Quick (including Qt Quick Controls and Layouts),
and [liblxqt](https://github.com/lxqt/liblxqt).
Additional build dependencies are CMake and optionally Git to pull latest VCS
checkouts.

Code configuration is handled by CMake. CMake variable `CMAKE_INSTALL_PREFIX`
has to be set to `/usr` on most operating systems.

To build run `make`, to install `make install` which accepts variable `DESTDIR`
as usual.

### Copying
This project is licensed under GNU LESSER GENERAL PUBLIC LICENSE Version 2.1.
You may find a copy of the license [here](./COPYING).
