{ lib, ... }:

let
  inherit (import ../../shared/agents.nix) paths;
  # agent-skills-nix uses builtins.match, which anchors matches to the full relative path.
  regexOf = names: "(${lib.concatStringsSep "|" names})";
  fromInput = input: names: {
    inherit input;
    subdir = "skills";
    filter.nameRegex = regexOf names;
  };
in
{
  programs.agent-skills = {
    enable = true;
    targets = {
      opencode.enable = true;
      codex.enable = true;
      antigravity = {
        enable = true;
        dest = "$HOME/${paths.antigravity.skills}";
      };
    };

    sources = {
      ego-lite = fromInput "ego-lite" [ "ego-browser" ];
      anthropic-skills = fromInput "anthropic-skills" [ "skill-creator" ];
      security-audit-skill = fromInput "security-audit-skill" [ "security-audit" ];
      asd-ste100.input = "asd-ste100-skill";
      asd-ste100-indonesian-skill = fromInput "asd-ste100-indonesian-skill" [
        "asd-ste100-indonesian"
      ];
    };

    skills.enableAll = true;
  };
}
