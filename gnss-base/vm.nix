{
  gnss-base,
  hostPkgs,
}:
let
  vmModule =
    {
      config,
      lib,
      pkgs,
      vars,
      ...
    }:
    {
      virtualisation.vmVariant = {
        virtualisation = {
          host.pkgs = hostPkgs;
          qemu.forceAccel = true;
          memorySize = vars.memorySize;
          cores = 2;
          diskSize = 10240;
          writableStoreUseTmpfs = false;
          graphics = false;
          forwardPorts = [
            {
              from = "host";
              host.port = 8080;
              guest.port = 80;
            }
            {
              from = "host";
              host.port = 2222;
              guest.port = 22;
            }
          ];
        };

        # Disable Pi 3 hardware/repart/tailscale settings for local VM testing
        hardware.bcm2837-rpi-3-b-plus.enable = lib.mkForce false;
        image.repart.enable = lib.mkForce false;
        services.tailscale.enable = lib.mkForce false;

        # Re-enable /swapfile (qemu-vm.nix clears swapDevices with mkVMOverride, priority 10)
        swapDevices = lib.mkOverride 9 [
          {
            device = "/swapfile";
            size = 4 * 1024;
          }
        ];

        # Mount the dummy ESP disk at /boot so `nh os switch -H gnss-base` finds
        # /dev/disk/by-label/ESP already mounted for systemd-boot and local-fs.target.
        virtualisation.fileSystems."/boot" = {
          device = "/dev/disk/by-label/ESP";
          fsType = "vfat";
        };

        # Work around macOS case-insensitive APFS store (~nix~case~hack~1 on ncurses/share/terminfo/l)
        boot.initrd.systemd.contents."/etc/terminfo/l/linux".enable = lib.mkForce false;

        # Repair ncurses into the VM's case-sensitive ext4 overlay so building
        # real NixOS initrds (e.g. `nh os switch -H gnss-base`) inside the VM works.
        systemd.services.repair-ncurses = {
          description = "Repair case-hacked macOS ncurses store path into VM ext4 overlay";
          wantedBy = [ "multi-user.target" ];
          after = [
            "network-online.target"
            "nix-daemon.socket"
          ];
          wants = [ "network-online.target" ];
          unitConfig = {
            ConditionPathExists = "!${pkgs.ncurses}/share/terminfo/l/linux";
          };
          serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = true;
            ExecStart = "${config.nix.package}/bin/nix-store --repair-path ${pkgs.ncurses}";
          };
        };

        # Direct root shell on the QEMU serial console
        services.getty.autologinUser = "root";

        # Bridge a remote raw UBX TCP stream (read-only) to /dev/ttyACM0 when
        # gnss.tcp_source=HOST:PORT is passed on the kernel command line.
        systemd.services.gnss-tcp-bridge = {
          description = "Bridge remote TCP GNSS stream (read-only) to /dev/ttyACM0";
          wantedBy = [ "multi-user.target" ];
          after = [ "network-online.target" ];
          wants = [ "network-online.target" ];
          before = [ "str2str_tcp.service" ];
          unitConfig = {
            ConditionKernelCommandLine = "gnss.tcp_source";
          };
          serviceConfig = {
            Type = "simple";
            ExecStartPre = "${pkgs.coreutils}/bin/rm -f /dev/ttyACM0";
            Restart = "always";
            RestartSec = 2;
          };
          script = ''
            source=""
            for arg in $(cat /proc/cmdline); do
              case "$arg" in
                gnss.tcp_source=*)
                  source="''${arg#gnss.tcp_source=}"
                  ;;
              esac
            done

            if [ -z "$source" ]; then
              echo "gnss.tcp_source is empty; exiting"
              exit 0
            fi

            echo "Bridging read-only TCP GNSS stream from $source to /dev/ttyACM0"
            exec ${pkgs.socat}/bin/socat -d -U \
              "PTY,link=/dev/ttyACM0,raw,echo=0,group=dialout,mode=0660" \
              "TCP:''${source},keepalive"
          '';
        };

        systemd.services.str2str_tcp = {
          after = [ "gnss-tcp-bridge.service" ];
          wants = [ "gnss-tcp-bridge.service" ];
        };
      };
    };

  vmSystem = gnss-base.extendModules {
    modules = [ vmModule ];
  };
  vm = vmSystem.config.system.build.vm;
in
hostPkgs.writeShellApplication {
  name = "gnss-base-vm";
  runtimeInputs = [
    hostPkgs.coreutils
    hostPkgs.dosfstools
    hostPkgs.gptfdisk
  ];
  text = ''
    gnss_source="''${GNSS_TCP_SOURCE:-}"
    fresh=0
    qemu_args=()

    while [ "$#" -gt 0 ]; do
      case "$1" in
        --gnss-source)
          gnss_source="$2"
          shift 2
          ;;
        --fresh)
          fresh=1
          shift
          ;;
        -h|--help)
          cat <<'EOF'
    Usage: gnss-base-vm [options] [-- <extra qemu args>]

    Options:
      --gnss-source HOST:PORT  Remote raw UBX TCP stream to bridge to /dev/ttyACM0
                               (also configurable via GNSS_TCP_SOURCE)
      --fresh                  Delete cached VM disk image before booting
    EOF
          exit 0
          ;;
        --)
          shift
          qemu_args+=("$@")
          break
          ;;
        *)
          qemu_args+=("$1")
          shift
          ;;
      esac
    done

    cache_dir="''${XDG_CACHE_HOME:-$HOME/.cache}/gnss-base-vm"
    mkdir -p "$cache_dir"
    export NIX_DISK_IMAGE="''${NIX_DISK_IMAGE:-$cache_dir/gnss-base.qcow2}"
    esp_image="''${NIX_DISK_IMAGE%.qcow2}-esp.raw"

    if [ "$fresh" -eq 1 ]; then
      rm -f "$NIX_DISK_IMAGE" "$esp_image"
    fi

    if [ ! -e "$esp_image" ]; then
      truncate -s 256M "$esp_image"
      sgdisk --clear --new=1:2048:-2048 --typecode=1:EF00 --change-name=1:ESP "$esp_image" >/dev/null
      mkfs.vfat -F 32 -n ESP --offset=2048 "$esp_image" 260096 >/dev/null
    fi

    if [ -n "$gnss_source" ]; then
      export QEMU_KERNEL_PARAMS="gnss.tcp_source=''${gnss_source}''${QEMU_KERNEL_PARAMS:+ $QEMU_KERNEL_PARAMS}"
      gnss_status="''${gnss_source} -> /dev/ttyACM0 (read-only)"
    else
      gnss_status="disabled (pass --gnss-source HOST:PORT to enable)"
    fi

    cat <<EOF
    Starting gnss-base VM (macOS HVF)...
      RTKBase Web UI:  http://localhost:8080
      SSH:             ssh -p 2222 root@localhost
      GNSS TCP source: ''${gnss_status}
      Disk image:      ''${NIX_DISK_IMAGE} (pass --fresh to reset)
      Exit QEMU:       Ctrl-A X
    EOF

    exec ${vm}/bin/run-gnss-base-vm \
      -drive "file=$esp_image,format=raw,if=virtio" \
      "''${qemu_args[@]}"
  '';
}
