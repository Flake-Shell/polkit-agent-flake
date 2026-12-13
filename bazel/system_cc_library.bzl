"""C++ build inputs supplied by the host distribution."""

load("@rules_cc//cc/common:cc_common.bzl", "cc_common")
load("@rules_cc//cc/common:cc_info.bzl", "CcInfo")

def _system_cc_library_impl(ctx):
    return [CcInfo(
        compilation_context = cc_common.create_compilation_context(
            headers = depset(ctx.files.hdrs),
            direct_public_headers = ctx.files.hdrs,
            system_includes = depset([
                ctx.label.workspace_root + "/" + directory
                for directory in ctx.attr.repo_includes
            ] + ctx.attr.system_includes),
            defines = depset(ctx.attr.defines),
        ),
        linking_context = cc_common.create_linking_context(
            linker_inputs = depset([cc_common.create_linker_input(
                owner = ctx.label,
                user_link_flags = depset(ctx.attr.linkopts),
            )]),
        ),
    )]

system_cc_library = rule(
    implementation = _system_cc_library_impl,
    attrs = {
        "defines": attr.string_list(),
        "hdrs": attr.label_list(allow_files = True),
        "linkopts": attr.string_list(),
        "repo_includes": attr.string_list(),
        "system_includes": attr.string_list(),
    },
    provides = [CcInfo],
)
