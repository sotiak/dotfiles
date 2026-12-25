{ pkgs, ... }: {
  projectRootFile = "flake.nix";

  programs.nixfmt.enable = true;
  programs.stylua = {
    enable = true;
    includes = [ "config/wezterm/*.lua" ];
    settings = {
      indent_type = "Spaces";
      indent_width = 2;
    };
  };

  settings.formatter.oxfmt = {
    command = pkgs.oxfmt;
    includes = [
      "*.md"
      "*.yml"
      "*.json"
      "*.ts"
    ];
  };
}
