{
  config,
  inputs,
  pkgs,
  ...
}:
{
  services.paseo = {
    enable = true;
    user = "sotiak";
    group = "users";
    dataDir = "${config.users.users.sotiak.home}/.paseo";
    inheritUserEnvironment = true;
    package = inputs.paseo.packages.${pkgs.stdenv.hostPlatform.system}.default.override {
      npmDepsHash = "sha256-SZV3WTKLb+JhxWNo/jWyx+2sipzfL93YbbqQSihd3Wo=";
    };
  };
}
