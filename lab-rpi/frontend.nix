{ ... }:
{
  lab.services.home = {
    subdomain = null;
    extraConfig = ''
      header Content-Type text/html
      respond "
        <h3>Welcome to the 2m rpi lab</h3>
      "
    '';
  };
}
