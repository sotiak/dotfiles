{ ... }:
{
  xdg.configFile."git/wsl.gitconfig".text = ''
    [credential]
      helper = /mnt/c/Program\\ Files/Git/mingw64/bin/git-credential-manager.exe

    [gpg]
      program = /mnt/c/Program Files/GnuPG/bin/gpg.exe
  '';
}
