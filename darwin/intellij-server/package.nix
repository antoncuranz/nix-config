# JetBrains' IntelliJ language server, not in nixpkgs. The .sit download is a plain zip.
# The launcher and the bundled JBR carry JetBrains' code signature, so nothing in the payload
# may change: no fixup phase.
{ lib, stdenvNoCC, fetchurl, unzip }:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "intellij-server";
  version = "271.2085.0";

  src = fetchurl {
    url = "https://download.jetbrains.com/language-server/intellij-server/${finalAttrs.version}/intellij-server-${finalAttrs.version}-aarch64.sit";
    hash = "sha256-C4AiYn8gzb5SUIr71dyzpuGK/BcPuE2PcNkq2HuBWng=";
  };

  nativeBuildInputs = [ unzip ];
  unpackCmd = "unzip -q $curSrc";

  dontConfigure = true;
  dontBuild = true;
  dontFixup = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/libexec/intellij-server $out/bin
    cp -R . $out/libexec/intellij-server/
    # The launcher finds lib/, jbr/ and product-info.json relative to its resolved path.
    ln -s $out/libexec/intellij-server/bin/intellij-server $out/bin/intellij-server

    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    /usr/bin/codesign --verify --strict $out/libexec/intellij-server/bin/intellij-server
  '';

  meta = {
    description = "IntelliJ language server (LSP) by JetBrains";
    homepage = "https://www.jetbrains.com/";
    license = lib.licenses.unfree;
    platforms = [ "aarch64-darwin" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode lib.sourceTypes.binaryBytecode ];
    mainProgram = "intellij-server";
  };
})
