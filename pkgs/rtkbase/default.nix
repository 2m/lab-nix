{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  makeWrapper,
  python3,
  bash,
  coreutils,
  gnused,
  gnugrep,
  gawk,
  findutils,
  procps,
  psmisc,
  socat,
  zip,
  unzip,
  dos2unix,
  systemd,
  gpsd,
  chrony,
  rtklib,
}:

let
  bootstrap-flask = python3.pkgs.buildPythonPackage rec {
    pname = "bootstrap-flask";
    version = "2.5.0";
    pyproject = true;

    src = python3.pkgs.fetchPypi {
      pname = "bootstrap_flask";
      inherit version;
      hash = "sha256-tuXqHOQGFvsonJ6F1L7t1D/qIEi0Ay9KvIOlgttJSXg=";
    };

    build-system = [ python3.pkgs.setuptools ];

    dependencies = with python3.pkgs; [
      flask
      wtforms
    ];

    doCheck = false;

    meta = {
      description = "Bootstrap 4 & 5 helper for Flask/Jinja2";
      homepage = "https://github.com/helloflask/bootstrap-flask";
      license = lib.licenses.mit;
    };
  };

  pystemdCross = python3.pkgs.pystemd.overridePythonAttrs (old: {
    postPatch = (old.postPatch or "") + ''
      substituteInPlace setup.py \
        --replace-fail '"pkg-config"' '__import__("os").environ.get("PKG_CONFIG", "pkg-config")'
    '';
  });

  pythonEnv = python3.withPackages (
    ps:
    (with ps; [
      bidict
      blinker
      certifi
      charset-normalizer
      click
      distro
      flask
      flask-login
      flask-socketio
      flask-wtf
      gevent
      greenlet
      gunicorn
      h11
      idna
      iso8601
      itsdangerous
      jinja2
      lxml
      markupsafe
      nmcli
      packaging
      pexpect
      psutil
      pyserial
      python-engineio
      python-socketio
      pyyaml
      requests
      setuptools
      simple-websocket
      urllib3
      werkzeug
      wsproto
      wtforms
      zope-event
      zope-interface
    ])
    ++ [
      bootstrap-flask
      pystemdCross
    ]
  );

  gpsdHeadless = gpsd.override { guiSupport = false; };

  runtimePath = lib.makeBinPath [
    bash
    coreutils
    gnused
    gnugrep
    gawk
    findutils
    procps
    psmisc
    socat
    zip
    unzip
    dos2unix
    systemd
    gpsdHeadless
    chrony
    rtklib
  ];
in
stdenvNoCC.mkDerivation rec {
  pname = "rtkbase";
  version = "2.7.1";

  src = fetchFromGitHub {
    owner = "Stefal";
    repo = "rtkbase";
    rev = "v${version}";
    hash = "sha256-gpHcYF/gVt5yWkJKC8f29l7LmG2+9lmbjsMrPPN+7Rc=";
  };

  nativeBuildInputs = [ makeWrapper ];

  installPhase = ''
    runHook preInstall

    mkdir -p $out/share/rtkbase $out/bin
    cp -R . $out/share/rtkbase

    # Keep scripts executable.
    chmod +x $out/share/rtkbase/*.sh || true
    chmod +x $out/share/rtkbase/tools/*.sh || true
    chmod +x $out/share/rtkbase/tools/*.py || true
    chmod +x $out/share/rtkbase/tools/raw2nmea/*.sh || true

    # Patch hard-coded /usr/local/bin RTKLIB paths.
    substituteInPlace $out/share/rtkbase/settings.conf.default \
      --replace-fail "cast=/usr/local/bin/str2str" "cast=str2str"

    substituteInPlace $out/share/rtkbase/web_app/server.py \
      --replace-fail 'path_to_rtklib = "/usr/local/bin"' 'path_to_rtklib = "${rtklib}/bin"' \
      --replace-fail \
        'answer = subprocess.run(["sudo", "-u", convbin_user, convpath, json_msg.get("filename"), rtk.logm.log_path, rinex_type], encoding="UTF-8", stderr=subprocess.PIPE, stdout=subprocess.PIPE, check=False)' \
        'conv_cmd = ["sudo", "-u", convbin_user, convpath, json_msg.get("filename"), rtk.logm.log_path, rinex_type] if os.geteuid() == 0 and convbin_user else [convpath, json_msg.get("filename"), rtk.logm.log_path, rinex_type]; answer = subprocess.run(conv_cmd, encoding="UTF-8", stderr=subprocess.PIPE, stdout=subprocess.PIPE, check=False)'

    # On NixOS /etc/systemd/system is immutable, so EnableUnitFiles/DisableUnitFiles
    # cannot mutate unit symlinks. Ignore errors there so Start/Stop still work.
    substituteInPlace $out/share/rtkbase/web_app/ServiceController.py \
      --replace-fail \
        "        self.manager.Manager.EnableUnitFiles(self.unit.Unit.Names, False, True)" \
        $'        try:\n            self.manager.Manager.EnableUnitFiles(self.unit.Unit.Names, False, True)\n        except Exception:\n            pass' \
      --replace-fail \
        "        self.manager.Manager.DisableUnitFiles(self.unit.Unit.Names, False)" \
        $'        try:\n            self.manager.Manager.DisableUnitFiles(self.unit.Unit.Names, False)\n        except Exception:\n            pass'

    # Start the web apps from a mutable RTKBase state tree.
    makeWrapper ${pythonEnv}/bin/python $out/bin/rtkbase-web \
      --add-flags "web_app/server.py" \
      --prefix PATH : "${runtimePath}" \
      --set PYTHONUNBUFFERED 1

    makeWrapper ${pythonEnv}/bin/python $out/bin/rtkbase-gnss-web-proxy \
      --add-flags "web_app/gnss_rproxy_server.py" \
      --prefix PATH : "${runtimePath}" \
      --set PYTHONUNBUFFERED 1

    makeWrapper $out/share/rtkbase/run_cast.sh $out/bin/rtkbase-run-cast \
      --prefix PATH : "${runtimePath}"

    makeWrapper $out/share/rtkbase/archive_and_clean.sh $out/bin/rtkbase-archive-and-clean \
      --prefix PATH : "${runtimePath}"

    runHook postInstall
  '';

  meta = {
    description = "GNSS RTK base station web frontend and service scripts";
    homepage = "https://github.com/Stefal/rtkbase";
    license = lib.licenses.agpl3Only;
    platforms = lib.platforms.linux;
    mainProgram = "rtkbase-web";
  };
}
