{
  config,
  lib,
  self,
  ...
}:
let
  allServices =
    lib.attrValues config.lab.services
    ++ lib.attrValues self.nixosConfigurations.lab-rpi.config.lab.services;

  dashboardServices = lib.filter (s: s.name != null) allServices;

  groupedServices = lib.groupBy (s: s.group) dashboardServices;

  groupOrder = [
    "Media"
    "Reading"
    "Tools"
    "Home"
    "Monitoring"
    "Auth"
  ];

  orderedGroupNames =
    lib.filter (g: groupedServices ? ${g}) groupOrder
    ++ lib.sort (a: b: a < b) (
      lib.filter (g: !(builtins.elem g groupOrder)) (builtins.attrNames groupedServices)
    );

  mkLinks =
    service:
    [
      {
        title = service.name;
        url = service.url;
      }
    ]
    ++ map (extra: {
      inherit (extra) title;
      url = "${service.url}${extra.path}";
    }) service.extraLinks;

  bookmarkGroups = map (groupName: {
    title = groupName;
    links = lib.concatMap mkLinks (lib.sort (a: b: a.name < b.name) groupedServices.${groupName});
  }) orderedGroupNames;
in
{
  lab.services.dashboard = {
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
