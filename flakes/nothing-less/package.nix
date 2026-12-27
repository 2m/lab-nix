{
  lib,
  rustPlatform,
  fetchFromGitHub,
  sqlite,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "nothing-less";
  version = "2.2.0";

  src = fetchFromGitHub {
    owner = "mpryor";
    repo = "nothing-less";
    tag = finalAttrs.version;
    hash = "sha256-NkOqP6g6vMGgtHO09jyxE7sk3gbGWjnP5UK8qP25HRw=";
  };

  cargoHash = "sha256-sc8vJtnRGhQQqgkeQiUP4Q/w5TtP08VWoAQ5byz5hPc=";

  checkInputs = [ sqlite ];

  meta = {
    description = "TUI pager with advanced support for tabular data, inferring/swapping delimiters, and real-time event parsing";
    homepage = "https://github.com/mpryor/nothing-less";
    changelog = "https://github.com/mpryor/nothing-less/releases/tag/${finalAttrs.version}";
    license = lib.licenses.mit;
    mainProgram = "nless";
  };
})
