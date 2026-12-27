{ pkgs, lib, ... }:
let
  src = pkgs.fetchFromGitHub {
    owner = "sbondCo";
    repo = "Watcharr";
    rev = "v4.6.1";
    hash = "sha256-uctjSGhSKBb8HjcAU59ABvOiF+qh7aO7+/j1LBphFqw=";
  };

  ui = pkgs.buildNpmPackage {
    pname = "watcharr-ui";
    version = "4.2.1";
    inherit src;
    nodejs = pkgs.nodejs_24;
    npmDepsHash = "sha256-9NFUwRygdpQG9tf4qNfyKPAN1/MroToHEOVyzzUA6Vw=";
    installPhase = ''
      runHook preInstall
      mkdir -p $out
      cp -r build $out/
      runHook postInstall
    '';
  };
in
pkgs.buildGoModule {
  pname = "watcharr";
  version = "4.6.1";
  inherit src;
  modRoot = "server";
  subPackages = [ "." ];
  vendorHash = "sha256-CN1OFyCG+x8ET1bczFp3o9Z4w3cZdcikOLZ57IljEfI=";
  env.CGO_ENABLED = 1;
  env.CGO_CFLAGS = "-D_LARGEFILE64_SOURCE";
  nativeBuildInputs = [ pkgs.pkg-config ];
  buildInputs = [ pkgs.sqlite ];
  preBuild = ''
    mkdir -p ui
    cp -r ${ui}/build/. ui/
  '';
  postInstall = ''
    mkdir -p "$out/ui"
    cp -r ${ui}/build/. "$out/ui/"
  '';
  passthru = { inherit ui; };
  meta = with lib; {
    description = "Self-hostable watched list (movies, TV, anime, games)";
    homepage = "https://watcharr.app";
    license = licenses.mit;
    platforms = platforms.linux;
    mainProgram = "Watcharr";
  };
}
