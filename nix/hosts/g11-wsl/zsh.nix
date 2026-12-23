{ link, ... }:
{
  # win32yank.exe for the clipboard integration
  home.sessionPath = [ "/mnt/c/tools/bin" ];

  xdg.configFile."zsh/wsl.zsh".source = link "zsh/wsl.zsh";
}
