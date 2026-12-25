{
  lib,
  stdenvNoCC,
  bun,
  darwin,
  fetchFromGitHub,
  fetchurl,
  fetchzip,
  makeBinaryWrapper,
  nodejs_24,
  writableTmpDirAsHomeHook,
}:

let
  electronVersion = "43.7.7";
  electronZip = fetchurl {
    url = "https://github.com/electron/electron/releases/download/v${electronVersion}/electron-v${electronVersion}-darwin-arm64.zip";
    hash = "sha256-kyfYulvJ4nnRovfakCNTAcZaLoDrStO8VhDSjUgzQPk=";
  };

  # electron-builder would otherwise download this to turn icon.png into an icns
  iconsToolset = fetchzip {
    url = "https://github.com/electron-userland/electron-builder-binaries/releases/download/icons%401.1.0/icons-bundle.tar.gz";
    hash = "sha256-igYQpXgbKXWIgL4ox3ind8orCRQ0+3P0Lrdkriqs1os=";
  };
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "onlook";
  version = "2.0.2";

  src = fetchFromGitHub {
    owner = "onlook-dev";
    repo = "onlook";
    tag = "v${finalAttrs.version}";
    hash = "sha256-DtdVur5MUPjqkJJDEGoZWjEglfUO+Ok9FBaUzTnYY7Y=";
  };

  node_modules = stdenvNoCC.mkDerivation {
    pname = "${finalAttrs.pname}-node_modules";
    inherit (finalAttrs) version src;

    nativeBuildInputs = [
      bun
      writableTmpDirAsHomeHook
    ];

    impureEnvVars = lib.fetchers.proxyImpureEnvVars;
    dontConfigure = true;
    dontFixup = true;

    buildPhase = ''
      runHook preBuild

      export BUN_INSTALL_CACHE_DIR=$(mktemp -d)
      bun install --frozen-lockfile --ignore-scripts --no-progress --os=darwin --cpu=arm64

      # bun links these in a nondeterministic order, and only lifecycle scripts use them
      rm -rf node_modules/.bun/*/node_modules/.bin

      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall
      mkdir $out
      find . -type d -name node_modules -prune -exec cp -R --parents {} $out \;
      runHook postInstall
    '';

    outputHash = "sha256-LtJJjDZ93BfRIYMtHRQMf3qEzcCMMdC+4cAX1IPDi+E=";
    outputHashMode = "recursive";
  };

  nativeBuildInputs = [
    bun
    darwin.autoSignDarwinBinariesHook
    makeBinaryWrapper
    nodejs_24
    writableTmpDirAsHomeHook
  ];

  env = {
    STUDIO_TELEMETRY = "0";
    ELECTRON_BUILDER_ICONS_TOOLSET_DIR = iconsToolset;
  };

  configurePhase = ''
    runHook preConfigure

    cp -R $node_modules/. .
    mapfile -t nodeModules < <(find . -type d -name node_modules -prune)
    chmod -R u+w "''${nodeModules[@]}"
    patchShebangs "''${nodeModules[@]}"

    # electron-builder looks for the release zip by name in this directory
    mkdir apps/studio/electron-dist
    ln -s ${electronZip} apps/studio/electron-dist/${electronZip.name}

    runHook postConfigure
  '';

  buildPhase = ''
    runHook preBuild

    # electron-builder resolves its hooks relative to the working directory
    pushd apps/studio
    bun run build
    node_modules/.bin/electron-builder --mac --arm64 --dir --publish never \
      -c.electronDist=electron-dist \
      -c.mac.identity=null
    popd

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    app="$out/Applications/Onlook Source.app"
    mkdir -p "$out/Applications" $out/bin
    cp -R release/mac-arm64/*.app "$out/Applications"
    rm "$app/Contents/Resources/default_app.asar"
    makeWrapper "$app/Contents/MacOS/Onlook Source" $out/bin/onlook

    runHook postInstall
  '';

  # stripping breaks the bundled claude binary
  dontStrip = true;
  dontPatchShebangs = true;

  meta = {
    description = "Desktop app for designing on your own codebase with an AI agent";
    homepage = "https://github.com/onlook-dev/onlook";
    license = lib.licenses.asl20;
    mainProgram = "onlook";
    platforms = [ "aarch64-darwin" ];
  };
})
