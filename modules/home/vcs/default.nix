{
  config,
  host,
  lib,
  pkgs,
  ...
}:
let
  githubUser = "samuelyuma";
in
{
  programs.git = {
    enable = true;

    package =
      if host.profile == "darwin" then pkgs.git.override { osxkeychainSupport = false; } else pkgs.git;

    settings = {
      user = {
        name = githubUser;
        email = "samuelyuma.117@gmail.com";
      };

      alias = {
        co = "checkout";
        ci = "commit";
        st = "status";
        lg = "log --oneline --graph --decorate";
      };

      init.defaultBranch = "main";
      pull.rebase = true;
      push.autoSetupRemote = true;
      fetch.prune = true;
      rebase.autoStash = true;
      credential.helper =
        if host.githubGitCredentials then
          "store --file ${config.home.homeDirectory}/.git-credentials"
        else
          "cache --timeout=86400";
    };
  };

  sops = lib.mkIf host.githubGitCredentials {
    secrets."github/personal_access_token" = { };
    templates."git-credentials" = {
      path = "${config.home.homeDirectory}/.git-credentials";
      mode = "0400";
      content = "https://${githubUser}:${
        config.sops.placeholder."github/personal_access_token"
      }@github.com";
    };
  };
}
