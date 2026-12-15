{
  lib,
  stdenv,
  bashInteractive,
  fetchPnpmDeps,
  makeWrapper,
  nodejs_24,
  pkgsStatic,
  pnpm_11,
  pnpmConfigHook,
  versionCheckHook,
  writableTmpDirAsHomeHook,
  src,
  revision,
}:

let
  pname = "dsh";
  version = (lib.importJSON "${src}/package.json").version;

  pnpmDeps = fetchPnpmDeps {
    inherit pname version src;
    pnpm = pnpm_11;
    fetcherVersion = 5;
    hash = "sha256-tliq8kBO31sHHfCLY9jHks7Lv4Vy0F7xw6pjBJPQfEU=";
    prePnpmInstall = ''
      export pnpm_config_manage_package_manager_versions=false
      export pnpm_config_minimum_release_age=0
    '';
  };

  muslGcc = "${pkgsStatic.stdenv.cc}/bin/${pkgsStatic.stdenv.cc.targetPrefix}gcc";
in
stdenv.mkDerivation (finalAttrs: {
  inherit
    pname
    version
    src
    pnpmDeps
    ;

  strictDeps = true;

  nativeBuildInputs = [
    nodejs_24
    pnpm_11
    pnpmConfigHook
    makeWrapper
    writableTmpDirAsHomeHook
  ];

  postPatch = ''
    substituteInPlace packages/terminal/terminal-bash/src/config.ts \
      --replace-fail "export const DEFAULT_BASH_SHELL = '/bin/bash'" \
      "export const DEFAULT_BASH_SHELL = '${lib.getExe bashInteractive}'"

    # nixpkgs' Node is toolchain-built, which node-addon-require-builtin's
    # prebuilt addon does not recognize. Prefer the internals exposed by
    # --expose-internals, falling back to the addon. HMR and the inspector
    # worker need the same flag propagation.
    substituteInPlace packages/boot/app-boot/src/profile-resolution/resolver.ts \
      --replace-fail "addon.requireBuiltin(" "requireInternal(" \
      --replace-fail \
        "  const addon = require('node-addon-require-builtin') as { requireBuiltin(moduleId: string): unknown }" \
        "  // --expose-internals reaches the same internals as the native addon, whose
      // prebuilt binary only accepts an allowlist of upstream Node builds.
      const requireInternal = (moduleId: string): unknown => {
        if (process.execArgv.includes('--expose-internals')) {
          try {
            return require(moduleId)
          } catch (_error) {
            // An internal the runtime keeps private falls through to the addon.
          }
        }
        return (require('node-addon-require-builtin') as { requireBuiltin(moduleId: string): unknown }).requireBuiltin(moduleId)
      }"

    substituteInPlace packages/boot/hmr/src/package-manifest.ts \
      --replace-fail \
      "  const realm = requireInternal('internal/bootstrap/realm') as { internalBinding(id: 'modules'): PackageBinding }" \
      "  // bootstrap/realm stays private under --expose-internals, but test/binding exposes the same binding.
      const realm = requireInternal(process.execArgv.includes('--expose-internals')
        ? 'internal/test/binding' : 'internal/bootstrap/realm') as { internalBinding(id: 'modules'): PackageBinding }"

    substituteInPlace packages/experimental/inspector/src/host/bridge/controller.ts \
      --replace-fail \
      "    execArgv: []," \
      "    execArgv: process.execArgv.includes('--expose-internals') ? ['--expose-internals'] : [],"

    # Absolute CSS virtual module IDs make the client bundles depend on the
    # build directory. Use repository-relative IDs so Nix builds are
    # reproducible.
    substituteInPlace packages/client/tsdown.client.ts \
      --replace-fail \
      "return (source.endsWith(INLINE_CSS_QUERY) ? INLINE_CSS_VIRTUAL_PREFIX : CSS_VIRTUAL_PREFIX) + resolved + CSS_VIRTUAL_SUFFIX" \
      "return (source.endsWith(INLINE_CSS_QUERY) ? INLINE_CSS_VIRTUAL_PREFIX : CSS_VIRTUAL_PREFIX) + relative(REPOSITORY_ROOT, resolved) + CSS_VIRTUAL_SUFFIX" \
      --replace-fail \
      "const file = virtualId.slice((inline ? INLINE_CSS_VIRTUAL_PREFIX : CSS_VIRTUAL_PREFIX).length, -CSS_VIRTUAL_SUFFIX.length)" \
      "const file = resolvePath(REPOSITORY_ROOT, virtualId.slice((inline ? INLINE_CSS_VIRTUAL_PREFIX : CSS_VIRTUAL_PREFIX).length, -CSS_VIRTUAL_SUFFIX.length))" \
      --replace-fail \
      "return CSS_VIRTUAL_PREFIX + abs + CSS_VIRTUAL_SUFFIX" \
      "return CSS_VIRTUAL_PREFIX + relative(REPOSITORY_ROOT, abs) + CSS_VIRTUAL_SUFFIX" \
      --replace-fail \
      "const fileId = virtualId.slice(CSS_VIRTUAL_PREFIX.length, -CSS_VIRTUAL_SUFFIX.length)" \
      "const fileId = resolvePath(REPOSITORY_ROOT, virtualId.slice(CSS_VIRTUAL_PREFIX.length, -CSS_VIRTUAL_SUFFIX.length))" \
      --replace-fail \
      "return INLINE_CSS_VIRTUAL_PREFIX + abs + CSS_VIRTUAL_SUFFIX" \
      "return INLINE_CSS_VIRTUAL_PREFIX + relative(REPOSITORY_ROOT, abs) + CSS_VIRTUAL_SUFFIX" \
      --replace-fail \
      "const fileId = virtualId.slice(INLINE_CSS_VIRTUAL_PREFIX.length, -CSS_VIRTUAL_SUFFIX.length)" \
      "const fileId = resolvePath(REPOSITORY_ROOT, virtualId.slice(INLINE_CSS_VIRTUAL_PREFIX.length, -CSS_VIRTUAL_SUFFIX.length))" \
      --replace-fail \
      "return GLOBAL_CSS_VIRTUAL_PREFIX + abs + CSS_VIRTUAL_SUFFIX" \
      "return GLOBAL_CSS_VIRTUAL_PREFIX + relative(REPOSITORY_ROOT, abs) + CSS_VIRTUAL_SUFFIX" \
      --replace-fail \
      "const fileId = virtualId.slice(GLOBAL_CSS_VIRTUAL_PREFIX.length, -CSS_VIRTUAL_SUFFIX.length)" \
      "const fileId = resolvePath(REPOSITORY_ROOT, virtualId.slice(GLOBAL_CSS_VIRTUAL_PREFIX.length, -CSS_VIRTUAL_SUFFIX.length))" \
      --replace-fail \
      "return prefix === undefined ? id : id.slice(prefix.length, -CSS_VIRTUAL_SUFFIX.length)" \
      "return prefix === undefined ? id : resolvePath(REPOSITORY_ROOT, id.slice(prefix.length, -CSS_VIRTUAL_SUFFIX.length))"
  '';

  env = {
    DSH_CLIENT_COMMIT_HASH = revision;
    DSH_GATE_CONCURRENCY = "1";
    # Keep the build on the pure-JavaScript compiler: the optional native
    # compiler binaries are FHS executables that the Nix sandbox cannot run.
    DSH_TYPESCRIPT_COMPILER = "typescript6";
    pnpm_config_manage_package_manager_versions = "false";
    pnpm_config_minimum_release_age = "0";
    pnpm_config_pm_on_fail = "ignore";
    pnpm_config_side_effects_cache = "false";
    pnpm_config_trust_lockfile = "true";
    pnpm_config_update_notifier = "false";
    pnpm_config_verify_deps_before_run = "false";
  };

  preBuild = ''
    # The root build:native-system step builds only the host-libc Node-API
    # addon. The deployed platform package also needs the static Landlock
    # launcher and the musl flock addon, so build the complete host target.
    mkdir -p "$NIX_BUILD_TOP/musl-gcc-bin"
    ln -s ${muslGcc} "$NIX_BUILD_TOP/musl-gcc-bin/musl-gcc"
    export PATH="$NIX_BUILD_TOP/musl-gcc-bin:$PATH"

    pnpm exec tsx native/system/scripts/build.ts
  '';

  buildPhase = ''
    runHook preBuild

    pnpm run build:artifacts

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    runtimeDir="$out/lib/dsh"
    mkdir -p "$runtimeDir"

    # pnpm 11.22+ injects workspace packages into the deploy tree. Without
    # this, the deployed runtime keeps links back into the build directory.
    pnpm config set --location=project inject-workspace-packages true

    pnpm_config_offline=true \
    pnpm_config_ignore_scripts=true \
      pnpm --filter dsh-python-runtime-closure deploy \
        --prod \
        --config.allow-unused-patches=true \
        --config.node-linker=hoisted \
        --config.link-workspace-packages=true \
        --config.hoist-workspace-packages=false \
        "$runtimeDir"

    ${lib.getExe nodejs_24} \
      "$runtimeDir/node_modules/@deepseek-ai/dsh-subprocess-local/scripts/ensure-spawn-helper.mjs"

    mkdir -p "$out/bin"
    makeWrapper ${lib.getExe nodejs_24} "$out/bin/dsh" \
      --argv0 dsh \
      --add-flags "--expose-internals" \
      --add-flags "$runtimeDir/node_modules/@deepseek-ai/dsh/lib/bin.js" \
      --prefix PATH : ${
        lib.makeBinPath [
          nodejs_24
          pnpm_11
        ]
      }

    runHook postInstall
  '';

  doInstallCheck = true;
  nativeInstallCheckInputs = [ versionCheckHook ];
  versionCheckProgramArg = "--version";

  meta = {
    description = "DeepSeek Harness from the Shiguredo fork";
    homepage = "https://github.com/shiguredo/deepseek-harness";
    license = lib.licenses.mit;
    mainProgram = "dsh";
    platforms = [ "x86_64-linux" ];
  };
})
