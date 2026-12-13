"""Discover the distribution's Qt 6, LXQt and Polkit SDKs using pkg-config."""

_PACKAGES = [
    "Qt6DBus >= 6.8",
    "Qt6Quick >= 6.8",
    "Qt6QuickControls2 >= 6.8",
    "Qt6Widgets >= 6.8",
    "lxqt >= 2.1",
    "polkit-qt6-agent-1",
    "polkit-qt6-core-1",
    "polkit-agent-1",
]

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

    flags = _pkg_config(ctx, pkg_config, ["--cflags"] + _PACKAGES).split(" ")
    linkopts = ["-Wl,--as-needed"] if ctx.os.name.startswith("linux") else []
    linkopts += _pkg_config(ctx, pkg_config, ["--libs"] + _PACKAGES).split(" ")
    qt_version = _pkg_config(ctx, pkg_config, ["--modversion", "Qt6Core"])
    lxqt_version = _pkg_config(ctx, pkg_config, ["--modversion", "lxqt"])

    system_includes = []
    repo_includes = []
    for flag in flags:
        if not flag.startswith("-I"):
            continue
        directory = flag[2:]
        if "/mkspecs/" in directory or directory in ["/usr/include", "/usr/local/include"] or not ctx.path(directory).exists:
            continue
        if directory.startswith("/usr/include/") or directory.startswith("/usr/local/include/"):
            system_includes.append(directory)
        else:
            link = "include/{}".format(len(repo_includes))
            ctx.symlink(directory, link)
            repo_includes.append(link)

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

    ctx.file("BUILD.bazel", """
load({library_rule}, "system_cc_library")

package(default_visibility = ["//visibility:public"])
exports_files({tools})

system_cc_library(
    name = "sdk",
    hdrs = glob({header_globs}, allow_empty = True),
    system_includes = {system_includes},
    repo_includes = {repo_includes},
    defines = {defines},
    linkopts = {linkopts},
)
""".format(
        library_rule = repr(str(ctx.attr._library_rule)),
        tools = repr(tools),
        header_globs = repr([directory + "/**" for directory in repo_includes]),
        system_includes = repr(system_includes),
        repo_includes = repr(repo_includes),
        defines = repr([flag[2:] for flag in flags if flag.startswith("-D")] + [
            'POLKIT_AGENT_FLAKE_VERSION="{}"'.format(ctx.attr.agent_version),
            'LXQT_VERSION="{}"'.format(lxqt_version),
            'POLKIT_BUILD_QT_VERSION="{}"'.format(qt_version),
        ]),
        linkopts = repr([flag for flag in linkopts if flag]),
    ))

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
