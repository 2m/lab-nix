current_hostname := `hostname -s`

switch host system args="":
    ssh root@{{ host }} -t 'nixos-rebuild switch --show-trace --flake /etc/nixos#{{ system }} {{ args }}'

repl host system:
    ssh root@{{ host }} -t 'nixos-rebuild repl --flake /etc/nixos#{{ system }}'

build package:
    nix-build -E 'with import <nixpkgs> {}; callPackage ./{{ package }}.nix {}'

push host system args="":
    git push {{ system }} --force
    just switch {{ host }} {{ system }} {{ args }}

wip host system args="":
    git ciaa
    just push {{ host }} {{ system }} {{ args }}

cleanup host:
    ssh root@{{ host }} -t 'nix-collect-garbage -d'

encrypt secret:
    cd secrets; env EDITOR=hx agenix -e {{ secret }}.age

rekey:
    cd secrets; agenix -r

darwin-rebuild system=current_hostname:
    nh darwin switch . -H {{ system }}

update:
    nix flake update
