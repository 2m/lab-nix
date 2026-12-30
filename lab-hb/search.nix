{
  config,
  lib,
  pkgs,
  ...
}:
let
  port = config.services.searx.port;

  # Generic offline SearXNG engine that returns a direct clickable link to a
  # site's search URL without making HTTP requests (useful for sites behind
  # Anubis or other JS anti-bot checks).
  urlLinkEngine = pkgs.writeText "url_link.py" ''
    from urllib.parse import quote_plus
    from searx.result_types import EngineResults

    engine_type = "offline"
    categories = ["general"]
    disabled = False
    timeout = 2.0

    search_url = ""
    title_template = 'Search for "{query}"'
    description = ""


    def search(query, params):
        res = EngineResults()
        if not search_url:
            return res
        url = search_url.format(query=quote_plus(query))
        res.add(
            res.types.MainResult(
                url=url,
                title=title_template.format(query=query),
                content=description,
            )
        )
        return res
  '';
in
{
  options = {
    services.searx.port = lib.mkOption {
      type = lib.types.int;
      description = "Port of the SearcXNG service";
      default = 5588;
    };
  };

  config = {
    age.secrets.searx = {
      file = ../secrets/searx.age;
      owner = "searx";
      group = "searx";
    };

    lab.virtualHosts.searx = {
      subdomain = "search";
      name = "SearXNG";
      group = "Tools";
      inherit port;
    };

    services = {
      searx = {
        enable = true;
        package = pkgs.searxng.overrideAttrs (old: {
          postInstall = (old.postInstall or "") + ''
            cp ${urlLinkEngine} $out/${pkgs.searxng.pythonModule.sitePackages}/searx/engines/url_link.py
          '';
        });
        domain = config.lab.virtualHosts.searx.fqdn;
        settings = {
          server.port = port;
          server.secret_key = "$SEARX_SECRET_KEY";
          engines = [
            {
              name = "brave";
              disabled = true;
            }
            {
              name = "ethical book search";
              engine = "url_link";
              shortcut = "ebs";
              categories = [ "books" ];
              search_url = "https://www.ethicalbooksearch.com/uk/search?query={query}";
              title_template = ''Search Ethical Book Search for "{query}"'';
              description = "Open Ethical Book Search directly in your browser.";
              disabled = false;
            }
          ];
        };
        environmentFile = config.age.secrets.searx.path;
      };
    };

    # Nix attribute sets are always serialized in alphabetical key order,
    # whereas SearXNG renders UI tabs in the exact order they appear under
    # `categories_as_tabs` in settings.yml. Append the ordered YAML block
    # after NixOS generates /run/searx/settings.yml to preserve tab order.
    systemd.services.searx-init.script = lib.mkAfter ''
      cat >> /run/searx/settings.yml <<'EOF'
      categories_as_tabs:
        general: {}
        images: {}
        videos: {}
        news: {}
        map: {}
        music: {}
        it: {}
        science: {}
        files: {}
        social media: {}
        books: {}
      EOF
    '';
  };
}
