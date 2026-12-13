{ lib, vars, ... }:
lib.mkIf vars.is.workstation {
  programs.pi-coding-agent = {
    enable = true;
  };
}
