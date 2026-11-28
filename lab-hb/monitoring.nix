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
          name = "Cloudflare DNS";
          group = "cloudflare";
          url = "dns://1.1.1.1";
          interval = "1m";
          dns = {
            query-name = "store.steampowered.com";
            query-type = "A";
          };
          conditions = [
            "[CONNECTED] == true"
            "[DNS_RCODE] == NOERROR"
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
        }
        {
          name = "store.steampowered.com TCP";
          group = "akamai";
          url = "tcp://23.197.162.109:443";
          interval = "1m";
          conditions = [
            "[CONNECTED] == true"
          ];
        }
      ];
    };
  };
}
