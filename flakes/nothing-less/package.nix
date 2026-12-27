{
  lib,
  python3Packages,
  fetchFromGitHub,
}:

python3Packages.buildPythonApplication (finalAttrs: {
  pname = "nothing-less";
  version = "2.2.0";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "mpryor";
    repo = "nothing-less";
    tag = finalAttrs.version;
    hash = "sha256-NkOqP6g6vMGgtHO09jyxE7sk3gbGWjnP5UK8qP25HRw=";
  };

  build-system = with python3Packages; [
    poetry-core
  ];

  dependencies = with python3Packages; [
    packaging
    pyperclip
    textual
  ];

  pythonImportsCheck = [ "nless" ];

  meta = {
    description = "TUI pager with advanced support for tabular data, inferring/swapping delimiters, and real-time event parsing";
    homepage = "https://github.com/mpryor/nothing-less";
    changelog = "https://github.com/mpryor/nothing-less/releases/tag/${finalAttrs.version}";
    license = lib.licenses.mit;
    mainProgram = "nless";
  };
})
