{
  lib,
  stdenv,
  fetchFromGitHub,
  pkg-config,
  protobuf,
  fmt,
  zstd,
  zlib,
  curl,
  ncurses,
  eigen,
  targets ? [
    "ubxtool"
    "septool"
    "rtcmtool"
    "navdump"
    "navcat"
    "navrecv"
    "navnexus"
    "navmerge"
    "navparse"
    "navdisplay"
    "tlecatch"
    "reporter"
    "sp3feed"
    "galmonmon"
    "rinreport"
    "rinjoin"
    "gndate"
  ],
}:

let
  rev = "9bd224369b45e440424980b769fe3feb2d654f33";
  shortRev = builtins.substring 0 7 rev;
in
stdenv.mkDerivation {
  pname = "galmon";
  version = "0-unstable-2026-08-04";

  src = fetchFromGitHub {
    owner = "berthubert";
    repo = "galmon";
    inherit rev;
    fetchSubmodules = true;
    hash = "sha256-3qvIHNjj/7HudvV9qVIgV6YNC3NAontSzflo27rS9OM=";
  };

  nativeBuildInputs = [
    pkg-config
    protobuf
  ];

  buildInputs = [
    protobuf
    fmt
    zstd
    zlib
    curl
    ncurses
    eigen
  ];

  enableParallelBuilding = true;

  postPatch = ''
    # Avoid running git during build
    cat > update-git-hash-if-necessary <<EOF
    #!/bin/sh
    printf '#define GIT_HASH "${shortRev}"\n' > githash.h
    printf '${shortRev}\n' > githash
    EOF
    chmod +x update-git-hash-if-necessary

    # Remove host /usr/local paths, bump C++ standard for modern abseil/protobuf,
    # and use pkg-config for protobuf/fmt/zstd
    substituteInPlace Makefile \
      --replace-fail "-std=gnu++17" "-std=gnu++20" \
      --replace-fail "-I/usr/local/opt/openssl/include/" "" \
      --replace-fail "-I/usr/local/include" "" \
      --replace-fail "-L/usr/local/lib" "" \
      --replace-fail "-L/usr/local/opt/openssl/lib/" "" \
      --replace-fail "-lprotobuf" "\$(shell \$(PKG_CONFIG) --libs protobuf)" \
      --replace-fail "-lfmt" "\$(shell \$(PKG_CONFIG) --libs fmt)" \
      --replace-fail "-lzstd" "\$(shell \$(PKG_CONFIG) --libs libzstd)"

    # Fix non-constexpr format string for fmt >= 10 with C++20
    substituteInPlace navrecv.cc \
      --replace-fail 'string format("{:<50}{:<5}{:<10}{:<10}{:<10}\n");' \
                     'constexpr auto format = "{:<50}{:<5}{:<10}{:<10}{:<10}\n";'
  '';

  preBuild = ''
    ./update-git-hash-if-necessary
    # Generate protobuf C++ sources before parallel make to avoid race between navmon.pb.h and navmon.pb.cc rules
    protoc --cpp_out=./ navmon.proto
    # Add Eigen include path for coverage.cc (#include <eigen3/Eigen/Dense>)
    export NIX_CFLAGS_COMPILE="$NIX_CFLAGS_COMPILE -I${eigen}/include"
  '';

  makeFlags = [
    "CXX=${stdenv.cc.targetPrefix}c++"
    "CC=${stdenv.cc.targetPrefix}cc"
    "PKG_CONFIG=${stdenv.cc.targetPrefix}pkg-config"
  ];

  buildFlags = targets;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/bin $out/share/galmon
    for bin in ${lib.concatStringsSep " " targets}; do
      install -Dm755 "./$bin" "$out/bin/$bin"
    done
    cp -a html "$out/share/galmon/"

    runHook postInstall
  '';

  meta = {
    description = "Open-source GNSS (Galileo/GPS/GLONASS/BeiDou) monitoring suite";
    homepage = "https://github.com/berthubert/galmon";
    license = lib.licenses.gpl3Only;
    platforms = lib.platforms.linux;
    mainProgram = "ubxtool";
  };
}
