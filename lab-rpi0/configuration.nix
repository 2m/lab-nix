{
  config,
  inputs,
  ...
}:
let
  device = "bcm2835-rpi-zero-w";
in
{
  imports = [
    inputs.matthew-hardware.nixosModules."${device}"
  ];

  hardware."${device}" = {
    enable = true;
    image.repart.enable = true;
  };

  image.repart.partitions."20-esp".contents = {
    "/kernel.img".source = "${config.hardware."${device}".platformFirmware}/u-boot.bin";
  };

  networking.hostName = "lab-rpi0";

  # Avoid pulling in bcachefs-tools (whose rust-bindgen/compiler-rt fails on armv6l-linux cross)
  system.tools.nixos-generate-config.enable = false;

  services.rtkbase = {
    enable = true;
    port = 80;
    tcpHostAddr = "127.0.0.1";
    tcpPort = 5015;
    comPort = "ttyACM0";
    comPortSettings = "115200:8:n:1";
    receiverFormat = "ubx";
  };

  services.galmon = {
    enable = true;
    # Read raw UBX stream from RTKBase's str2str_tcp so both services can share
    # a single GNSS receiver without serial port contention.
    tcpSource = "${config.services.rtkbase.tcpHostAddr}:${toString config.services.rtkbase.tcpPort}";
    constellations = [
      "gps"
      "galileo"
      "glonass"
    ];
  };

  # Cross compile from x86_64-linux -> armv6l-linux
  nixpkgs.buildPlatform.system = "x86_64-linux";
  nixpkgs.hostPlatform.system = "armv6l-linux";

  system.stateVersion = "25.11";
}
