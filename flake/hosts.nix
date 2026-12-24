let
  username = "yumx";
  darwinHome = "/Users/${username}";
  linuxHome = "/home/${username}";
in
{
  darwin = {
    name = "darwin";
    profile = "darwin";
    class = "darwin";
    role = "workstation";
    maxAgentThreads = 8;
    inherit username;
    homeDirectory = darwinHome;
    dotfilesDirectory = "${darwinHome}/nix-config";
    system = "aarch64-darwin";
    githubGitCredentials = true;
  };

  linux = {
    name = "linux";
    profile = "linux";
    class = "home";
    role = "vps";
    maxAgentThreads = 2;
    inherit username;
    homeDirectory = linuxHome;
    dotfilesDirectory = "${linuxHome}/nix-config";
    system = "x86_64-linux";
    githubGitCredentials = true;
  };
}
