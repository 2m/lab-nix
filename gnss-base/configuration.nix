{
  config,
  matthew-hardware,
  modulesPath,
  ...
}:
let
  device = "bcm2837-rpi-3-b-plus";
in
{
  imports = [
    (modulesPath + "/profiles/perlless.nix")
    matthew-hardware.nixosModules."${device}"
    ../nixos
  ];

  hardware."${device}" = {
    enable = true;
    image.repart.enable = true;
  };

  # Required by newer nixpkgs repart.nix (matthew-hardware does not set it yet)
  image.repart.enable = true;

  age.secrets.rtkbase_position.file = ../secrets/rtkbase_position.age;

  services.rtkbase = {
    enable = true;
    port = 80;
    webAuthentication = false;
    tcpHostAddr = "127.0.0.1";
    tcpPort = 5015;
    comPort = "ttyGNSS";
    comPortSettings = "115200:8:n:1";
    receiver = "U-blox_ZED-F9P";
    receiverFormat = "ubx";
    positionFile = config.age.secrets.rtkbase_position.path;

    localNtripCaster = {
      enable = true;
      user = "gps";
      password = "gps";
      port = 2101;
      mountPoint = "BASE1";
    };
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

  system.stateVersion = "25.11";
}
