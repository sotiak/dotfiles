{
  lib,
  stdenv,
  bashInteractive,
  fetchFromGitHub,
  fetchPnpmDeps,
  makeWrapper,
  nodejs_24,
  pkgsStatic,
  pnpm_11,
  pnpmConfigHook,
  versionCheckHook,
  writableTmpDirAsHomeHook,
}:

let
  pname = "dsh";
  version = "0.3.0-rc.2";
  revision = "a686108f3112a8d6156d2bfc9f24d56c4c7793ac";

  src = fetchFromGitHub {
    owner = "shiguredo";
    repo = "deepseek-harness";
    rev = revision;
    hash = "sha256-/TQatVgK0MsbQoY/Hh7N19REmQ2C0mXYAE1EDtYXZJY=";
  };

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
