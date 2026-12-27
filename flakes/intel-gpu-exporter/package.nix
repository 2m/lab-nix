{
  lib,
  buildGoModule,
  fetchFromGitHub,
}:

buildGoModule rec {
  pname = "intel-gpu-exporter";
  version = "0.7.4";

  src = fetchFromGitHub {
    owner = "clambin";
    repo = "intel-gpu-exporter";
    rev = "v${version}";
    sha256 = "sha256-kDuqs0C2MbSBt5EFL8OoBM5CLCr6jbskDOJcZTgoGfs=";
  };

  vendorHash = "sha256-N1F8NwF6ZZCZbr6NahXjk5MCeg8J1lRpnkyJIpt2ay8=";

  patchPhase = ''
    patch -p0 < ${./intel-gpu-exporter-1.patch}
  '';

  meta = with lib; {
    description = "Exports GPU statistics for Intel Quick Sync Video GPUs";
    homepage = "https://github.com/clambin/intel-gpu-exporter";
    license = licenses.mit;
    platforms = platforms.linux;
    mainProgram = "intel-gpu-exporter";
    maintainers = [ ];
  };
}
