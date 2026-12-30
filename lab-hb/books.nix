{ config, ... }:
{
  lab.virtualHosts = {
    calibre = {
      subdomain = "books";
      name = "Calibre";
      group = "Reading";
      port = config.services.calibre-web.listen.port;
      oauth2Proxy = true;
    };
    calibre-basic = {
      subdomain = "books-basic";
      name = "Calibre (Basic)";
      group = "Reading";
      port = config.services.calibre-web.listen.port;
      stripAuthHeader = true;
    };
  };

  services = {
    calibre-web = {
      enable = true;
      options = {
        enableBookUploading = true;
        calibreLibrary = "/var/lib/calibre-library";
        reverseProxyAuth = {
          enable = true;
          header = "X-User";
        };
      };
    };
  };
}
