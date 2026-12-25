{ agent-skills, ... }:

{
  home.stateVersion = "25.11";

  programs.claude-code.skills = agent-skills.lib.skills.ld-work;

  home.file = {
    ".bazelrc".source = ../../bazelrc;
    ".gitconfig-launchdarkly".source = ../../gitconfig-launchdarkly;
  };
}
