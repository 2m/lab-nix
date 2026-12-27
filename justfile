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

update-pkg flake pkg=flake *args:
    nix flake update --flake ./flakes/{{ flake }}
    nix run nixpkgs#nix-update -- --flake --file flakes/{{ flake }} {{ args }} {{ pkg }}

update-pkgs *args:
    just update-pkg watcharr watcharr -s ui {{ args }}
    just update-pkg rtkbase rtklib --use-github-releases {{ args }}
    just update-pkg rtkbase rtkbase {{ args }}
    just update-pkg galmon galmon --version=branch {{ args }}
    just update-pkg lazyhelm lazyhelm {{ args }}
    just update-pkg nothing-less nothing-less {{ args }}
    just update-pkg intel-gpu-exporter intel-gpu-exporter {{ args }}

run-gnss-base-vm args:
    nix run .#gnss-base-vm -- {{ args }}

onboard-gnss-base-vm:
    ssh-keygen -R "[localhost]:2222"
    just fetch-system-key localhost gnss-base 2222
    just rekey rtkbase_position; just rekey nix_ci_token
    git cia "onboard gnss-base"

fmt:
    nix fmt

fmt-check:
    nix fmt -- --ci
