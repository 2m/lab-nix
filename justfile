current_hostname := `hostname -s`
age_identity := env_var_or_default("AGE_IDENTITY", env_var("HOME") + "/.config/age/key.txt")

push host port="22":
    git push ssh://root@{{ host }}:{{ port }}/etc/nixos HEAD:main --force

switch host system port="22" args="":
    ssh -p {{ port }} root@{{ host }} -t 'nh os switch --bypass-root-check --show-trace /etc/nixos -H {{ system }} {{ args }}'

repl host system:
    ssh root@{{ host }} -t 'nixos-rebuild repl --flake /etc/nixos#{{ system }}'

build package:
    nix-build -E 'with import <nixpkgs> {}; callPackage ./{{ package }}.nix {}'

nixos-rebuild host system port="22" args="":
    just push {{ host }} {{ port }}
    just switch {{ host }} {{ system }} {{ port }} {{ args }}

fetch-system-key host system port="22":
    ssh -p {{ port }} root@{{ host }} cat /etc/age/key.pub > secrets/keys/{{ system }}.pub

wip host system args="":
    git ciaa
    just push {{ host }} {{ system }} {{ args }}

cleanup host:
    ssh root@{{ host }} -t 'nix-collect-garbage -d'

encrypt secret:
    cd secrets; env EDITOR=hx agenix -i {{ age_identity }} -e {{ secret }}.age

rekey secret:
    cd secrets; env EDITOR=: agenix -i "{{ age_identity }}" -e {{ secret }}.age

rekey-all:
    cd secrets; agenix -i {{ age_identity }} -r

darwin-rebuild system=current_hostname:
    nh darwin switch . -H {{ system }}

update:
    nix flake update
