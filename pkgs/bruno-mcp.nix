# Unpublished on npm and its lockfile lacks `resolved` URLs, so dependencies come from a fixed-output `npm ci`.
{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  nodejs,
  cacert,
}:
let
  version = "0.1.0";

  src = fetchFromGitHub {
    owner = "usebruno";
    repo = "bruno-mcp";
    tag = "v${version}";
    hash = "sha256-+hKmfKnI11kuOxqoKhSEw/tVa1gV0aLpl9rFc/cFsP0=";
  };

  nodeModules = stdenvNoCC.mkDerivation {
    pname = "bruno-mcp-node-modules";
    inherit version src;

    nativeBuildInputs = [ nodejs ];
    NIX_SSL_CERT_FILE = "${cacert}/etc/ssl/certs/ca-bundle.crt";

    outputHashMode = "recursive";
    outputHashAlgo = "sha256";
    outputHash = "sha256-vYVj+kPAdchkZBc/wlBj6VoDJSoT8Q9/tLIJokmVhCw=";

    dontFixup = true;

    buildPhase = ''
      runHook preBuild
      export HOME="$TMPDIR"
      npm ci --ignore-scripts --no-audit --no-fund --loglevel=error
      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall
      mkdir -p $out
      cp -r node_modules/. $out/
      runHook postInstall
    '';
  };
in
stdenvNoCC.mkDerivation {
  pname = "bruno-mcp";
  inherit version src;

  nativeBuildInputs = [ nodejs ];
  dontFixup = true;

  buildPhase = ''
    runHook preBuild
    export HOME="$TMPDIR"
    cp -r ${nodeModules} node_modules
    node node_modules/typescript/bin/tsc
    runHook postBuild
  '';

  doCheck = true;
  checkPhase = ''
    runHook preCheck
    export HOME="$TMPDIR"
    # --inherit-env (unused in modules/pi/mcp.nix) needs a login shell, which the build sandbox lacks.
    node --experimental-vm-modules node_modules/jest/bin/jest.js --ci \
      --testNamePattern '^(?!.*are given to requests with --inherit-env)'
    runHook postCheck
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p $out/lib/node_modules/@usebruno/mcp
    cp -r package.json dist node_modules $out/lib/node_modules/@usebruno/mcp/
    runHook postInstall
  '';

  meta = {
    description = "Official Bruno MCP server — pi access to Bruno API collections";
    homepage = "https://github.com/usebruno/bruno-mcp";
    license = lib.licenses.mit;
    platforms = [ "x86_64-linux" ];
    mainProgram = "bruno-mcp";
  };
}
