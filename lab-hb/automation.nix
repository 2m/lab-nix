{
  config,
  lib,
  ...
}:
{
  lab.virtualHosts.n8n = {
    subdomain = "atm";
    name = "n8n";
    group = "Home";
    port = lib.toInt config.services.n8n.environment.N8N_PORT;
  };

  services.n8n = {
    enable = true;
    environment = {
      N8N_WEBHOOK_URL = "${config.lab.virtualHosts.n8n.url}/";
    };
  };

  nixpkgs.config.allowUnfreePredicate =
    pkg:
    builtins.elem (lib.getName pkg) [
      "n8n"
    ];
}
