{
  lib,
  buildGoModule,
  fetchFromGitHub,
}:

buildGoModule (finalAttrs: {
  pname = "lazyhelm";
  version = "0.3.0";

  src = fetchFromGitHub {
    owner = "alessandropitocchi";
    repo = "lazyhelm";
    tag = "v${finalAttrs.version}";
    hash = "sha256-wdw+PLKHA9AeTLOUv0vxXPuFwiq3BL98Gl5w5aaneAU=";
  };

  vendorHash = "sha256-w2Gy+5sYy4hA8S9gGqqWvuX0Y9u5xzOrS5j9lvk0n8c=";

  subPackages = [ "cmd/lazyhelm" ];

  env.CGO_ENABLED = 0;

  ldflags = [
    "-s"
    "-w"
    "-X main.version=${finalAttrs.version}"
  ];

  meta = {
    description = "Terminal UI for browsing and managing Helm charts";
    homepage = "https://github.com/alessandropitocchi/lazyhelm";
    license = lib.licenses.asl20;
    mainProgram = "lazyhelm";
  };
})
