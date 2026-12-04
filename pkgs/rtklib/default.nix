{
  lib,
  stdenv,
  fetchFromGitHub,
}:

stdenv.mkDerivation rec {
  pname = "rtklib";
  version = "2.5.0";

  src = fetchFromGitHub {
    owner = "rtklibexplorer";
    repo = "RTKLIB";
    rev = "v${version}";
    hash = "sha256-j00VEQvxOiAc3EQX3x2b3RxYkbtvCZ17ugnW6b6ChWU=";
  };

  enableParallelBuilding = true;

  buildPhase = ''
    runHook preBuild

    for app in str2str rtkrcv convbin; do
      make -C app/consapp/$app/gcc -j$NIX_BUILD_CORES CC="$CC"
    done

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p $out/bin
    for app in str2str rtkrcv convbin; do
      install -Dm755 app/consapp/$app/gcc/$app $out/bin/$app
    done

    runHook postInstall
  '';

  meta = {
    description = "Open Source Program Package for GNSS Positioning (rtklibexplorer demo5 fork)";
    homepage = "https://github.com/rtklibexplorer/RTKLIB";
    license = lib.licenses.bsd2;
    platforms = lib.platforms.linux;
    mainProgram = "str2str";
  };
}
