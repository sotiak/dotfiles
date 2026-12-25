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
  autoPatchelfHook,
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
    autoPatchelfHook
    writableTmpDirAsHomeHook
  ];

  buildInputs = [ stdenv.cc.cc.lib ];

  # Only the tsrs compiler binary needs patching; the runtime's native
  # addons are built with Nix's toolchain and already have valid RPATHs.
  dontAutoPatchelf = true;

  patches = [
    ./patches/expose-internals-loader.patch
    ./patches/client-bundle-determinism.patch
  ];

  postPatch = ''
    substituteInPlace packages/terminal/terminal-bash/src/config.ts \
      --replace-fail "export const DEFAULT_BASH_SHELL = '/bin/bash'" \
      "export const DEFAULT_BASH_SHELL = '${lib.getExe bashInteractive}'"
  '';

  env = {
    DSH_CLIENT_COMMIT_HASH = revision;
    DSH_GATE_CONCURRENCY = "1";
    # The tsrs binary ships with the FHS loader path; preBuild patches it with
    # autoPatchelf so it runs inside the Nix sandbox.
    DSH_TYPESCRIPT_COMPILER = "tsrs";
    pnpm_config_manage_package_manager_versions = "false";
    pnpm_config_minimum_release_age = "0";
    pnpm_config_pm_on_fail = "ignore";
    pnpm_config_side_effects_cache = "false";
    pnpm_config_trust_lockfile = "true";
    pnpm_config_update_notifier = "false";
    pnpm_config_verify_deps_before_run = "false";
  };

  preBuild = ''
    tsrsBinary=$(find node_modules -path '*/@tsrs/linux-x64-gnu/tsrs' -type f -print -quit)
    if [ -z "$tsrsBinary" ]; then
      echo "dsh: the tsrs Linux x64 binary is missing from node_modules" >&2
      exit 1
    fi
    autoPatchelf --no-recurse "$(dirname "$tsrsBinary")"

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
