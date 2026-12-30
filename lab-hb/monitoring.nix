{ config, ... }:
let
  mkDnsEndpoint =
    {
      name,
      ip,
      queryName ? "2m.lt",
      queryType ? "A",
      interval ? "1m",
    }:
    {
      inherit name interval;
      group = "dns";
      url = ip;
      dns = {
        query-name = queryName;
        query-type = queryType;
      };
      conditions = [
        "[CONNECTED] == true"
        "[DNS_RCODE] == NOERROR"
      ];
      alerts = [
        {
          type = "custom";
          description = "DNS lookup failed on ${name}";
        }
      ];
    };

  mkConnectionEndpoint =
    {
      name,
      group,
      url,
      interval ? "1m",
      conditions ? [
        "[CONNECTED] == true"
      ],
    }:
    {
      inherit
        name
        group
        url
        interval
        conditions
        ;
      alerts = [
        {
          type = "custom";
          description = "Connection failed for ${name}";
        }
      ];
    };

  mkIcmpEndpoint =
    {
      name,
      group,
      ip,
      interval ? "1m",
      ...
    }:
    mkConnectionEndpoint {
      name = "${name} ICMP";
      inherit group interval;
      url = "icmp://${ip}";
    };

  mkTcpEndpoint =
    {
      name,
      group,
      ip,
      port ? 443,
      interval ? "1m",
      ...
    }:
    mkConnectionEndpoint {
      name = "${name} TCP";
      inherit group interval;
      url = "tcp://${ip}:${toString port}";
    };

  mkHttpEndpoint =
    {
      name,
      group,
      scheme ? "https",
      path ? "",
      interval ? "1m",
      ...
    }:
    mkConnectionEndpoint {
      name = "${name} HTTP";
      inherit group interval;
      url = "${scheme}://${name}${path}";
      conditions = [
        "[STATUS] == any(200)"
      ];
    };

  dnsTargets = [
    {
      name = "Cloudflare";
      ip = "1.1.1.1";
    }
    {
      name = "Google";
      ip = "8.8.8.8";
    }
    {
      name = "dns4eu";
      ip = "86.54.11.1";
    }
    {
      name = "quad9";
      ip = "9.9.9.9";
    }
    {
      name = "Fastlink #1";
      ip = "78.158.14.50";
    }
    {
      name = "Fastlink #2";
      ip = "78.158.0.5";
    }
  ];

  connectionTargets = [
    {
      name = "store.steampowered.com";
      group = "akamai";
      ip = "23.197.162.109";
    }
    {
      name = "the-button.com";
      group = "iv";
      ip = "194.135.87.149";
    }
    {
      name = "icanhazip.com";
      group = "cloudflare";
      ip = "104.16.184.241";
    }
    {
      name = "google.lt";
      group = "google";
      ip = "142.251.98.94";
    }
  ];
in
{
  lab.virtualHosts.gatus = {
    subdomain = "status";
    name = "Gatus";
    group = "Monitoring";
    port = config.services.gatus.settings.web.port;
  };

  services.gatus = {
    enable = true;
    settings = {
      web = {
        address = "127.0.0.1";
        port = 8081;
      };
      storage = {
        type = "sqlite";
        path = "/var/lib/gatus/data.db";
      };
      metrics = true;
      alerting = {
        custom = {
          url = "https://hassio.kambarys.2m.lt/api/webhook/notification";
          method = "POST";
          headers = {
            "Content-Type" = "application/json";
          };
          body = builtins.toJSON {
            text = "[ALERT_TRIGGERED_OR_RESOLVED]: [ENDPOINT_NAME] - [ALERT_DESCRIPTION]";
          };
          default-alert = {
            failure-threshold = 3;
            success-threshold = 2;
            send-on-resolved = true;
          };
        };
      };
      endpoints =
        map mkDnsEndpoint dnsTargets
        ++ builtins.concatMap (target: [
          (mkIcmpEndpoint target)
          (mkTcpEndpoint target)
          (mkHttpEndpoint target)
        ]) connectionTargets;
    };
  };
}
