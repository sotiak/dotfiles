{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  opencodeTelemetry = pkgs.callPackage ./opencode-telemetry.nix { };
  llmAgents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
in
{
  imports = [
    ../../modules/home/default.nix
    ../../modules/home/opencode.nix
  ];

  home = {
    username = "sotiak";
    homeDirectory = "/home/sotiak";
    stateVersion = "26.05";

    # win32yank.exe for the Neovim clipboard integration
    sessionPath = [ "/mnt/c/tools/bin" ];

    sessionVariables = {
      SOPS_AGE_KEY_FILE = "${config.home.homeDirectory}/.config/sops/age/keys.txt";
    };
  };

  sops.age.keyFile = "${config.home.homeDirectory}/.config/sops/age/keys.txt";

  services.gpg-agent.enableSshSupport = lib.mkForce false;

  xdg.configFile = {
    "git/wsl.gitconfig".text = ''
      [credential]
        helper = /mnt/c/Program\\ Files/Git/mingw64/bin/git-credential-manager.exe

      [gpg]
        program = /mnt/c/Program Files/GnuPG/bin/gpg.exe
    '';
    "zsh/wsl.zsh".source = ../../../config/zsh/wsl.zsh;
  };

  programs.chromium.enable = true;

  programs.agent-skills = {
    sources = {
      modern-web-guidance = {
        input = "modern-web-guidance";
        subdir = "skills/modern-web-guidance";
      };
      agent-browser = {
        path = "${llmAgents.agent-browser}/share/agent-browser";
        subdir = "skills";
      };
    };

    skills.enable = lib.mkAfter [
      "modern-web-guidance"
      "agent-browser"
    ];

    targets = {
      opencode = { };
    };
  };

  home.packages = with pkgs; [
    llmAgents.dsh
    llmAgents.agent-browser
    llmAgents.gemini-cli
    llmAgents.skills
    (callPackage ../../packages/mo { })
    opencodeTelemetry
    usbutils
  ];

  systemd.user.services = {
    opencode-telemetry = {
      Unit = {
        Description = "Export OpenCode usage stats to VictoriaMetrics";
      };

      Service = {
        Type = "oneshot";
        ExecStart = "${opencodeTelemetry}/bin/opencode-telemetry";
      };
    };

    dsh-web = {
      Unit = {
        Description = "DeepSeek Harness Web server";
      };

      Service = {
        ExecStart = "${llmAgents.dsh}/bin/dsh web --host 127.0.0.1 --port 3080 --no-open";
        Restart = "on-failure";
      };

      Install = {
        WantedBy = [ "default.target" ];
      };
    };
  };

  systemd.user.timers.opencode-telemetry = {
    Unit = {
      Description = "Collect OpenCode usage stats every minute";
    };

    Timer = {
      OnCalendar = "*:0/1";
      AccuracySec = "10s";
    };

    Install = {
      WantedBy = [ "timers.target" ];
    };
  };

}
