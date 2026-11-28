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
