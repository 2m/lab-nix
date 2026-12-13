{
  config,
  vars,
  ...
}:
{
  services.caddy = {
    enable = true;
    virtualHosts."https://${vars.fqdn}".extraConfig = ''
      header Content-Type text/html
      respond "
        <h3>Welcome to the 2m rpi lab</h3>
      "
      ${vars.tlsConfig}
    '';
  };

  age.secrets.cloudflare_token.file = ../secrets/cloudflare_token.age;

  security.acme = {
    acceptTerms = true;
    defaults.email = vars.email;

    certs."${vars.fqdn}" = {
      group = config.services.caddy.group;

      domain = "${vars.fqdn}";
      extraDomainNames = [
        "*.${vars.fqdn}"
      ];
      dnsProvider = "cloudflare";
      dnsResolver = "1.1.1.1:53";
      environmentFile = config.age.secrets.cloudflare_token.path;
    };
  };
}
