{ ... }:
{
  programs.mise = {
    enable = true;
    enableZshIntegration = true;
    globalConfig.settings.all_compile = false;
    globalConfig.tools = {
      bun = "latest";
      deno = "latest";
    };
  };
}
