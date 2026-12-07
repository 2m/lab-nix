{
  lib,
  config,
  pkgs,
  ...
}:
let
  codeSigningKeyFile = ../../../includes/id_ecdsa.pub;
  codeSigningKey = lib.removeSuffix "\n" (builtins.readFile codeSigningKeyFile);
in
{
  programs = {
    git = {
      enable = true;
      settings = {
        user.name = "Martynas Mickevičius";
        user.email = config.vars.email;

        init.defaultBranch = "main";

        tag.sort = "version:refname";
        diff = {
          algorithm = "histogram";
          colorMoved = "plain";
          mnemonicPrefix = true;
          renames = true;
        };

        push.autoSetupRemote = true;

        fetch = {
          prune = true;
          pruneTags = true;
          all = true;
        };

        merge.conflictstyle = "zdiff3";

        alias = {
          st = "status -sb";
          cia = "commit -a -m";
          ciaa = "commit -a --amend";
          co = "checkout";
          lol = "log --graph --decorate --pretty=oneline --abbrev-commit";
          lola = "lol --all";
          # rebase interactively all commits from the fork point of the given branch
          rbi = "!sh -c \"git rebase -i `git merge-base $1 HEAD`\" -";
          # same as rbi but also rebase on top of the given branch
          rbo = "!sh -c \"git rebase -i --onto $1 `git merge-base $1 HEAD`\" -";
          # shows branches ordered by latest worked at
          # https://gist.github.com/jroper/4c4415e853ef5696f7e4c135e20e4d17
          br = "for-each-ref --sort=committerdate refs/heads/ --format='%(HEAD) %(color:yellow)%(refname:short)%(color:reset) - %(color:red)%(objectname:short)%(color:reset) - %(contents:subject) - %(authorname) (%(color:green)%(committerdate:relative)%(color:reset))'";
        };

        gpg.ssh.allowedSignersFile = toString (
          pkgs.writeText "allowed_signers" ''
            ${config.vars.email} namespaces="git" ${codeSigningKey}
          ''
        );
      };

      signing = {
        format = "ssh";
        key = "${codeSigningKeyFile}";
        signByDefault = true;
      };

      ignores = [
        # intellij idea
        ".idea"
        ".idea_modules"
        ".settings"
        "*.iml"

        # scala
        ".boot"
        ".sbtboot"
        ".ivy"
        ".classpath"
        ".project"
        "target"
        ".target"
        ".sbt/cache"
        ".sbtserver"
        ".sbtserver.lock"
        "*.class"
        "*.sjsir"
        "hs_err_pid*"
        ".gradle"
        ".metals"
        ".bloop"
        "metals.sbt"
        ".bsp"
        "dist"
        ".js"

        # python
        "venv"

        # vscode
        ".vscode"

        # macos
        ".DS_Store"
      ];
    };
  };
}
