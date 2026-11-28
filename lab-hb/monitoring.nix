{ ... }:
{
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
      endpoints = [
        {
          name = "Cloudflare";
          group = "dns";
          url = "1.1.1.1";
          interval = "1m";
          dns = {
            query-name = "2m.lt";
            query-type = "A";
          };
          conditions = [
            "[CONNECTED] == true"
            "[DNS_RCODE] == NOERROR"
          ];
          alerts = [
            {
              type = "custom";
              description = "DNS lookup failed on Cloudflare";
            }
          ];
        }
        {
          name = "Fastlink #1";
          group = "dns";
          url = "78.158.14.50";
          interval = "1m";
          dns = {
            query-name = "2m.lt";
            query-type = "A";
          };
          conditions = [
            "[CONNECTED] == true"
            "[DNS_RCODE] == NOERROR"
          ];
          alerts = [
            {
              type = "custom";
              description = "DNS lookup failed on Fastlink #1";
            }
          ];
        }
        {
          name = "Fastlink #2";
          group = "dns";
          url = "78.158.0.5";
          interval = "1m";
          dns = {
            query-name = "2m.lt";
            query-type = "A";
          };
          conditions = [
            "[CONNECTED] == true"
            "[DNS_RCODE] == NOERROR"
          ];
          alerts = [
            {
              type = "custom";
              description = "DNS lookup failed on Fastlink #2";
            }
          ];
        }
        {
          name = "store.steampowered.com ICMP";
          group = "akamai";
          url = "icmp://23.197.162.109";
          interval = "1m";
          conditions = [
            "[CONNECTED] == true"
          ];
          alerts = [
            {
              type = "custom";
              description = "Connection failed for store.steampowered.com ICMP";
            }
          ];
        }
        {
          name = "store.steampowered.com TCP";
          group = "akamai";
          url = "tcp://23.197.162.109:443";
          interval = "1m";
          conditions = [
            "[CONNECTED] == true"
          ];
          alerts = [
            {
              type = "custom";
              description = "Connection failed for store.steampowered.com TCP";
            }
          ];
        }
        {
          name = "the-button.com ICMP";
          group = "iv";
          url = "icmp://194.135.87.149";
          interval = "1m";
          conditions = [
            "[CONNECTED] == true"
          ];
          alerts = [
            {
              type = "custom";
              description = "Connection failed for the-button.com ICMP";
            }
          ];
        }
        {
          name = "the-button.com TCP";
          group = "iv";
          url = "tcp://194.135.87.149:443";
          interval = "1m";
          conditions = [
            "[CONNECTED] == true"
          ];
          alerts = [
            {
              type = "custom";
              description = "Connection failed for the-button.com TCP";
            }
          ];
        }
      ];
    };
  };
}
