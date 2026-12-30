{ config, ... }:
{
  lab.virtualHosts.nogon = {
    subdomain = "hist";
    name = "Nogon";
    group = "Reading";
    port = config.services.nogon.port;
  };

  services.nogon = {
    enable = true;
    port = 4433;
    settings = {
      server = {
        address = "127.0.0.1:4433";
        base_url = "${config.lab.virtualHosts.nogon.url}/";
      };
    };
  };
}
