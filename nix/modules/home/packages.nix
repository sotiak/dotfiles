{
  config,
  inputs,
  pkgs,
  ...
}:
{
  home = {
    packages =
      (with pkgs; [
        # Shell tools
        bat
        curl
        fzf
        jq
        pure-prompt
        ripgrep
        tree
        unzip
        wget
        helix

        # Development
        ghalint
        gh
        ghq
        git
        actionlint
        betterleaks
        devenv
        pinact
        tig

        # Languages
        clang
        go
        nodejs_24
        pnpm
        rustup
        uv
        zig

        # GPG / SOPS support
        age
        sops

        # Misc
        ast-grep
        ffmpeg
      ])
      # Pi's official flake also builds for Intel macOS, unlike llm-agents.nix.
      ++ [ inputs.pi.packages.${pkgs.stdenv.hostPlatform.system}.default ];

    sessionVariables = {
      LC_MESSAGES = "en_US.UTF-8";

      LESSHISTFILE = "${config.xdg.stateHome}/less/history";
    };

    sessionPath = [
      "${config.home.homeDirectory}/.local/bin"
    ];
  };
}
