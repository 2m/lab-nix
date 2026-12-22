{ config, lib, ... }:
let
  port = config.services.searx.port;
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

    services = {
      searx = {
        enable = true;
        domain = "search.lab.2m.lt";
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
              engine = "xpath";
              shortcut = "ebs";
              categories = [ "books" ];
              search_url = "https://www.ethicalbooksearch.com/uk/search?query={query}";
              # Placeholder selectors: ethicalbooksearch.com is behind Anubis PoW,
              # so update these after inspecting a rendered results page in a browser.
              results_xpath = "//div[contains(@class, 'result')]";
              url_xpath = ".//a/@href";
              title_xpath = ".//a";
              content_xpath = ".//p";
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
