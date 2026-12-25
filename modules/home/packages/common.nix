{
  pkgs,
  lib,
  ...
}:

{
  home.packages = with pkgs; [
    # Version control
    gh
    git-filter-repo
    git-lfs

    # Shell tools
    shellcheck
    zinit

    # Files and text
    bat
    eza
    fd
    ripgrep
    tree

    # Terminal and AI tools
    antigravity-cli
    codex
    lazydocker
    lazygit
    lazysql
    opencode
    pi-coding-agent

    # Development utilities
    agent-browser
    dotenv-cli
    repomix
    tree-sitter

    # Language and development tooling
    (lib.lowPrio corepack)
    nodejs
    uv

    # Containers and migrations
    docker
    docker-buildx
    docker-compose
    go-migrate

    # Python tooling
    ruff
  ];
}
