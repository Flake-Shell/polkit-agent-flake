"""Build actions for the agent's Qt meta-objects, QML and translations."""

load("@rules_cc//cc/common:cc_info.bzl", "CcInfo")

def _tool(name):
    return attr.label(
        default = "@system_deps//:tools/" + name,
        allow_single_file = True,
        cfg = "exec",
    )

def _moc_impl(ctx):
    headers = ctx.files.headers
    compilation = ctx.attr.sdk[CcInfo].compilation_context
    sources = []
    metadata = []
    for header in headers:
        source = ctx.actions.declare_file("moc_" + header.basename[:-2] + ".cpp")
        json = ctx.actions.declare_file(source.basename + ".json")
        args = ctx.actions.args().add("--output-json")
        args.add_all(compilation.system_includes, format_each = "-I%s")
        args.add(header.short_path, format = "-f%s")
        args.add("-o", source)
        args.add(header)
        ctx.actions.run(
            executable = ctx.file._moc,
            arguments = [args],
            inputs = depset(headers, transitive = [compilation.headers]),
            outputs = [source, json],
            mnemonic = "QtMoc",
        )
        sources.append(source)
        metadata.append(json)

    combined = ctx.actions.declare_file(ctx.label.name + ".json")
    ctx.actions.run(
        executable = ctx.file._moc,
        arguments = ["--collect-json", "-o", combined.path] + [file.path for file in metadata],
        inputs = metadata,
        outputs = [combined],
        mnemonic = "QtCollectMetatypes",
    )
    return [
        DefaultInfo(files = depset(sources)),
        OutputGroupInfo(metadata = depset([combined])),
    ]

qt_moc = rule(
    implementation = _moc_impl,
    attrs = {
        "headers": attr.label_list(allow_files = [".h"], mandatory = True),
        "sdk": attr.label(providers = [CcInfo], mandatory = True),
        "_moc": _tool("moc"),
    },
)

def _qml_module_impl(ctx):
    uri = ctx.attr.uri
    directory = uri.replace(".", "/")
    prefix = "/qt/qml/" + directory + "/"
    sources = []
    for file in ctx.files.qml_files:
        source = ctx.actions.declare_file(directory + "/" + file.basename)
        ctx.actions.symlink(output = source, target_file = file)
        sources.append(source)
    qmltypes = ctx.actions.declare_file(directory + "/" + ctx.label.name + ".qmltypes")
    registration = ctx.actions.declare_file(ctx.label.name + "_registrations.cpp")
    ctx.actions.run(
        executable = ctx.file._registrar,
        arguments = [
            "--generate-qmltypes=" + qmltypes.path,
            "--import-name=" + uri,
            "--major-version=1",
            "--minor-version=0",
            "-o",
            registration.path,
            ctx.file.metadata.path,
        ],
        inputs = [ctx.file.metadata],
        outputs = [registration, qmltypes],
        mnemonic = "QtRegisterQmlTypes",
    )

    qmldir = ctx.actions.declare_file(directory + "/qmldir")
    ctx.actions.write(qmldir, "\n".join([
        "module " + uri,
        "typeinfo " + qmltypes.basename,
        "prefer :" + prefix,
        "depends QtQuick",
    ] + [
        "{0} 1.0 {1}".format(file.basename[:-4], file.basename)
        for file in sources
    ]) + "\n")

    qrc = ctx.actions.declare_file(ctx.label.name + ".qrc")
    resource_inputs = [qmldir] + sources
    ctx.actions.write(qrc, "\n".join([
        '<RCC><qresource prefix="{}">'.format(prefix),
    ] + [
        '<file alias="{0}">{1}/{0}</file>'.format(file.basename, directory)
        for file in resource_inputs
    ] + ["</qresource></RCC>", ""]))

    resources = ctx.actions.declare_file(ctx.label.name + "_resources.cpp")
    ctx.actions.run(
        executable = ctx.file._rcc,
        arguments = ["--format-version", "1", "--name", ctx.label.name, "-o", resources.path, qrc.path],
        inputs = resource_inputs + ctx.files.qml_files + [qrc],
        outputs = [resources],
        mnemonic = "QtCompileResources",
    )

    qml_inputs = resource_inputs + ctx.files.qml_files + [qrc, qmltypes]
    compiled = []
    for file in sources:
        output = ctx.actions.declare_file(file.basename[:-4] + "_qml.cpp")
        ctx.actions.run(
            executable = ctx.file._cachegen,
            arguments = [
                "--resource",
                qrc.path,
                "--resource-path",
                prefix + file.basename,
                "-I",
                ctx.bin_dir.path,
                "-i",
                qmldir.path,
                "-o",
                output.path,
                file.path,
            ],
            inputs = qml_inputs,
            outputs = [output],
            mnemonic = "QtCompileQml",
        )
        compiled.append(output)

    loader = ctx.actions.declare_file(ctx.label.name + "_qmlcache_loader.cpp")
    ctx.actions.run(
        executable = ctx.file._cachegen,
        arguments = [
            "--resource-name",
            "qmlcache_" + ctx.label.name,
            "--resource",
            qrc.path,
            "-o",
            loader.path,
        ] + [prefix + file.basename for file in sources],
        inputs = qml_inputs,
        outputs = [loader],
        mnemonic = "QtQmlCacheLoader",
    )

    lint_report = ctx.actions.declare_file(ctx.label.name + "_lint.json")
    ctx.actions.run_shell(
        command = 'report="$1"; shift; "$@" || { status=$?; if [ -f "$report" ]; then cat "$report" >&2; fi; exit "$status"; }',
        arguments = [
            lint_report.path,
            ctx.file._qmllint.path,
            "--max-warnings",
            "0",
            "--json",
            lint_report.path,
            "--resource",
            qrc.path,
            "-I",
            ctx.bin_dir.path,
        ] + [file.path for file in sources],
        inputs = qml_inputs,
        tools = [ctx.file._qmllint],
        outputs = [lint_report],
        env = {"LC_ALL": "C.UTF-8"},
        mnemonic = "QtLintQml",
    )
    return [
        DefaultInfo(files = depset([registration, resources, loader] + compiled)),
        OutputGroupInfo(lint = depset([lint_report])),
    ]

qt_qml_module = rule(
    implementation = _qml_module_impl,
    attrs = {
        "metadata": attr.label(allow_single_file = [".json"], mandatory = True),
        "qml_files": attr.label_list(allow_files = [".qml"], mandatory = True),
        "uri": attr.string(mandatory = True),
        "_cachegen": _tool("qmlcachegen"),
        "_qmllint": _tool("qmllint"),
        "_rcc": _tool("rcc"),
        "_registrar": _tool("qmltyperegistrar"),
    },
)

def _translations_impl(ctx):
    catalogs = []
    for source in ctx.files.srcs:
        catalog = ctx.actions.declare_file("locale/" + source.basename[:-3] + ".qm")
        ctx.actions.run(
            executable = ctx.file._lrelease,
            arguments = ["-silent", source.path, "-qm", catalog.path],
            inputs = [source],
            outputs = [catalog],
            mnemonic = "QtCompileTranslation",
        )
        catalogs.append(catalog)
    return [DefaultInfo(files = depset(catalogs))]

qt_translations = rule(
    implementation = _translations_impl,
    attrs = {
        "srcs": attr.label_list(allow_files = [".ts"], mandatory = True),
        "_lrelease": _tool("lrelease"),
    },
)
