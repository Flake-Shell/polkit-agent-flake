"""Discover the distribution's Qt 6, LXQt and Polkit SDKs using pkg-config."""

_QT_MODULES = {
    "qt_core": "QtCore",
    "qt_dbus": "QtDBus",
    "qt_gui": "QtGui",
    "qt_qml": "QtQml",
    "qt_qml_integration": "QtQmlIntegration",
    "qt_quick": "QtQuick",
}

_QT_TOOLS = ["moc", "rcc", "qmlcachegen", "qmllint", "qmltyperegistrar", "lrelease", "lupdate"]

def _find_tool(ctx, name):
    path = ctx.path(name) if name.startswith("/") else ctx.which(name)
    if path and path.exists:
        return path
    fail("Could not find {}. See the build requirements in README.md.".format(name))

def _pkg_config(ctx, pkg_config, args):
    result = ctx.execute([pkg_config] + args)
    if result.return_code != 0:
        fail("pkg-config {} failed:\n{}".format(" ".join(args), result.stderr))
    return result.stdout.strip()

def _qt_directories(ctx, pkg_config):
    directories = [
        _pkg_config(ctx, pkg_config, ["--variable=" + variable, "Qt6Core"])
        for variable in ["libexecdir", "bindir"]
    ]
    qmake = ctx.which("qmake6") or ctx.which("qmake-qt6")
    for variable in ["QT_HOST_LIBEXECS", "QT_HOST_BINS"]:
        result = ctx.execute([qmake, "-query", variable]) if qmake else None
        if result and result.return_code == 0:
            directories.append(result.stdout.strip())
    return [directory for directory in directories if directory]

def _system_deps_impl(ctx):
    pkg_config = _find_tool(ctx, ctx.getenv("PKG_CONFIG") or "pkg-config")
    for name in ["PKG_CONFIG_PATH", "PKG_CONFIG_LIBDIR", "PKG_CONFIG_SYSROOT_DIR"]:
        ctx.getenv(name)

    tools = []
    directories = _qt_directories(ctx, pkg_config)
    for tool in _QT_TOOLS:
        paths = [ctx.path(directory + "/" + tool) for directory in directories]
        matches = [path for path in paths if path.exists]
        if not matches:
            fail("Could not find the Qt 6 tool {}. Install Qt's development and Linguist tools.".format(tool))
        ctx.symlink(matches[0], "tools/" + tool)
        tools.append("tools/" + tool)
    ctx.symlink(_find_tool(ctx, "python3"), "tools/python3")
    tools.append("tools/python3")

    qt_headers = _pkg_config(ctx, pkg_config, ["--variable=includedir", "Qt6Core"])
    qt_version = _pkg_config(ctx, pkg_config, ["--modversion", "Qt6Core"])
    ctx.symlink(qt_headers, "include/qt6")
    qt_module_dirs = [qt_headers + "/" + module for module in _QT_MODULES.values()]
    libraries = []
    for name, module in _QT_MODULES.items():
        module_headers = "include/qt6/" + module
        libraries.append(_library(
            ctx,
            pkg_config,
            name,
            ["Qt6" + module[2:] + " >= 6.8"],
            [module_headers],
            [module_headers],
            qt_module_dirs,
            ['POLKIT_BUILD_QT_VERSION="{}"'.format(qt_version)] if name == "qt_core" else [],
        ))

    lxqt_flags = _pkg_config(ctx, pkg_config, ["--cflags-only-I", "lxqt >= 2.1"])
    lxqt_header_paths = [
        flag[2:]
        for flag in lxqt_flags.split(" ")
        if flag.startswith("-I") and ctx.path(flag[2:] + "/LXQt").exists
    ]
    if not lxqt_header_paths:
        fail("pkg-config lxqt did not locate the LXQt headers")
    lxqt_headers = lxqt_header_paths[0]
    ctx.symlink(lxqt_headers, "include/lxqt")
    lxqt_version = _pkg_config(ctx, pkg_config, ["--modversion", "lxqt"])
    libraries.append(_library(
        ctx,
        pkg_config,
        "lxqt",
        ["lxqt >= 2.1"],
        ["include/lxqt/LXQt"],
        ["include/lxqt"],
        qt_module_dirs + [lxqt_headers, str(ctx.path(lxqt_headers).dirname)],
        [
            'POLKIT_AGENT_FLAKE_VERSION="{}"'.format(ctx.attr.agent_version),
            'LXQT_VERSION="{}"'.format(lxqt_version),
        ],
    ))

    polkit_headers = _pkg_config(ctx, pkg_config, ["--variable=includedir", "polkit-qt6-agent-1"])
    ctx.symlink(polkit_headers, "include/polkit-qt6")
    libraries.append(_library(
        ctx,
        pkg_config,
        "polkit_qt",
        ["polkit-qt6-agent-1", "polkit-qt6-core-1"],
        ["include/polkit-qt6"],
        ["include/polkit-qt6"],
        qt_module_dirs + [polkit_headers],
        [],
    ))

    ctx.file("BUILD.bazel", """
load({library_rule}, "system_cc_library")

package(default_visibility = ["//visibility:public"])
exports_files({tools})

{libraries}
""".format(
        library_rule = repr(str(ctx.attr._library_rule)),
        tools = repr(tools),
        libraries = "\n".join(libraries),
    ))

def _library(ctx, pkg_config, name, packages, headers, repo_includes, replaced_dirs, defines):
    flags = _pkg_config(ctx, pkg_config, ["--cflags"] + packages).split(" ")
    linkopts = ["-Wl,--as-needed"] if ctx.os.name.startswith("linux") else []
    linkopts += _pkg_config(ctx, pkg_config, ["--libs"] + packages).split(" ")

    repo_includes = ["include/qt6"] + repo_includes
    system_includes = []
    for flag in flags:
        if flag.startswith("-D"):
            defines.append(flag[2:])
        if not flag.startswith("-I"):
            continue
        directory = flag[2:]
        if directory in replaced_dirs or "/mkspecs/" in directory or not ctx.path(directory).exists:
            continue
        if directory.startswith("/usr/include/") or directory.startswith("/usr/local/include/"):
            system_includes.append(directory)
        elif directory not in ["/usr/include", "/usr/local/include"]:
            link = "include/{}/extra_{}".format(name, len(repo_includes))
            ctx.symlink(directory, link)
            repo_includes.append(link)
            headers.append(link)

    return """
system_cc_library(
    name = {name},
    hdrs = glob({headers}, allow_empty = True),
    system_includes = {system_includes},
    repo_includes = {repo_includes},
    defines = {defines},
    linkopts = {linkopts},
)
""".format(
        name = repr(name),
        headers = repr([path + "/**" for path in headers]),
        system_includes = repr(system_includes),
        repo_includes = repr(repo_includes),
        defines = repr(defines),
        linkopts = repr([flag for flag in linkopts if flag]),
    )

_system_repository = repository_rule(
    implementation = _system_deps_impl,
    attrs = {
        "agent_version": attr.string(mandatory = True),
        "_library_rule": attr.label(default = "//bazel:system_cc_library.bzl"),
    },
    local = True,
)

def _system_deps_extension(ctx):
    for module in ctx.modules:
        if module.name == "polkit-agent-flake":
            _system_repository(name = "system_deps", agent_version = str(module.version))
            return
    fail("The polkit-agent-flake module was not found.")

system_deps = module_extension(implementation = _system_deps_extension)
