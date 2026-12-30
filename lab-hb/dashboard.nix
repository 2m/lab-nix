{
  config,
  lib,
  ...
}:
let
  dashboardHosts = lib.filter (vh: vh.name != null) (lib.attrValues config.lab.virtualHosts);

  groupedHosts = lib.groupBy (vh: vh.group) dashboardHosts;

  groupOrder = [
    "Media"
    "Reading"
    "Tools"
    "Home"
    "Monitoring"
    "Auth"
  ];

  orderedGroupNames =
    lib.filter (g: groupedHosts ? ${g}) groupOrder
    ++ lib.sort (a: b: a < b) (
      lib.filter (g: !(builtins.elem g groupOrder)) (builtins.attrNames groupedHosts)
    );

  mkLinks =
    vh:
    [
      {
        title = vh.name;
        url = vh.url;
      }
    ]
    ++ map (extra: {
      inherit (extra) title;
      url = "${vh.url}${extra.path}";
    }) vh.extraLinks;

  bookmarkGroups = map (groupName: {
    title = groupName;
    links = lib.concatMap mkLinks (lib.sort (a: b: a.name < b.name) groupedHosts.${groupName});
  }) orderedGroupNames;
in
{
  lab.virtualHosts.dashboard = {
    subdomain = null;
    port = config.services.glance.settings.server.port;
  };

  services.glance = {
    enable = true;
    settings = {
      pages = [
        {
          name = "2m Lab";
          columns = [
            {
              size = "full";
              widgets = [
                {
                  type = "bookmarks";
                  groups = bookmarkGroups;
                }
              ];
            }
          ];
        }
      ];
    };
  };
}
