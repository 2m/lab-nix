{
  pkgs ? import <nixpkgs> { },
}:
import ./flakes/watcharr { inherit pkgs; }
