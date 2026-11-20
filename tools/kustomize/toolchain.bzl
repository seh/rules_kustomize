visibility("public")

KustomizeInfo = provider(
    doc = 'Details pertaining to the toolchain for the "kustomize" tool.',
    fields = {
        "tool": 'The "kustomize" tool to invoke',
    },
)

def _toolchain_attrs(binary_cfg):
    return {
        "binary": attr.label(
            mandatory = True,
            allow_single_file = True,
            executable = True,
            cfg = binary_cfg,
            doc = 'The "kustomize" tool to invoke',
        ),
    }

def _toolchain_impl(ctx):
    tool = ctx.executable.binary
    runfiles = ctx.attr.binary[DefaultInfo].default_runfiles.files
    if runfiles and runfiles.to_list() != [tool]:
        fail('The "kustomize" tool {} must be a single file that needs no runfiles.'.format(ctx.attr.binary.label))
    toolchain_info = platform_common.ToolchainInfo(
        kustomizeinfo = KustomizeInfo(
            tool = tool,
        ),
    )
    return [toolchain_info]

kustomize_toolchain = rule(
    implementation = _toolchain_impl,
    doc = 'Defines a toolchain for the "kustomize" tool.',
    attrs = _toolchain_attrs("exec"),
)

_kustomize_runtime_toolchain = rule(
    implementation = _toolchain_impl,
    doc = 'Defines a runtime toolchain for the "kustomize" tool.',
    attrs = _toolchain_attrs("target"),
)

def _kustomize_toolchains_impl(name, visibility, binary, constraint_values):
    runtime_name = name + "_runtime"
    kustomize_toolchain(
        name = name,
        binary = binary,
        visibility = visibility,
    )
    _kustomize_runtime_toolchain(
        name = runtime_name,
        binary = binary,
        visibility = visibility,
    )
    native.toolchain(
        name = name + "_toolchain",
        exec_compatible_with = constraint_values,
        toolchain = ":" + name,
        toolchain_type = Label("//tools/kustomize:toolchain_type"),
        visibility = visibility,
    )
    native.toolchain(
        name = runtime_name + "_toolchain",
        target_compatible_with = constraint_values,
        toolchain = ":" + runtime_name,
        toolchain_type = Label("//tools/kustomize:runtime_toolchain_type"),
        visibility = visibility,
    )
    native.toolchain(
        name = runtime_name + "_declaration_toolchain",
        target_compatible_with = constraint_values,
        toolchain = Label("//tools/kustomize:runtime_declaration"),
        toolchain_type = Label("//tools/kustomize:runtime_declaration_toolchain_type"),
        visibility = visibility,
    )

kustomize_toolchains = macro(
    implementation = _kustomize_toolchains_impl,
    doc = """Declares a toolchain of each type for a "kustomize" tool.

The rules' build actions use the toolchain of the
"//tools/kustomize:toolchain_type" type, and the "//tools/kustomize"
target uses the toolchain of the
"//tools/kustomize:runtime_toolchain_type" type.

Register every toolchain that this macro declares by passing the
"register_toolchains" function a pattern for the calling package, such
as "//tools:all". Toolchains that the root module registers take
precedence over the tools that this ruleset downloads. Toolchains that
another module registers take that precedence only if the root module's
"MODULE.bazel" file lists that module before this ruleset.

The "name" argument is the name of the "kustomize_toolchain" target. The
other targets' names start with this name.
""",
    attrs = {
        "binary": attr.label(
            mandatory = True,
            configurable = False,
            doc = 'The "kustomize" tool to invoke. It must be a single file that needs no runfiles.',
        ),
        "constraint_values": attr.label_list(
            configurable = False,
            doc = "The constraint values of the platforms on which Bazel may use this tool. Leave this empty only for a tool that Bazel can build from source for every platform.",
        ),
    },
)
