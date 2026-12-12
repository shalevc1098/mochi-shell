{
  lib,
  stdenvNoCC,
  makeWrapper,
  quickshell,
  matugen,
  material-symbols,
  freefont_ttf,
  wf-recorder,
  gpu-screen-recorder,
  wlsunset,
  cava,
  slurp,
  util-linux,
  procps,
  fd,
  songrec,
  wtype,
  pipewire,
  python3,
  tesseract,
  libsecret,
  # languages the screen tools can read (tesseract codes); each adds a few MB, all of them ~1 GB
  ocrLanguages ? [ "eng" ],
}:

let
  ocr = tesseract.override { enableLanguages = ocrLanguages; };
in

stdenvNoCC.mkDerivation {
  pname = "mochi-shell";
  version = "0.1.0";

  src = ../shell;

  nativeBuildInputs = [ makeWrapper ];

  dontBuild = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/share/mochi-shell $out/bin
    cp -r . $out/share/mochi-shell

    # fontconfig as the system has it plus mochi's rule for symbols its font lacks
    # (assets/fonts/fonts.conf), unless something else already set it or there's no system setup
    fontconf='[ -n "''${FONTCONFIG_FILE-}" ] || [ ! -e /etc/fonts/fonts.conf ] || export FONTCONFIG_FILE='"$out"'/share/mochi-shell/assets/fonts/fonts.conf'

    # `mochi` runs the shell; `mochi ipc call <target> <fn>` talks to the running one.
    makeWrapper ${lib.getExe' quickshell "qs"} $out/bin/mochi \
      --set QS_CONFIG_PATH $out/share/mochi-shell \
      --run "$fontconf" \
      --prefix PATH : ${lib.makeBinPath [ matugen ]} \
      --suffix PATH : ${lib.makeBinPath [ wf-recorder gpu-screen-recorder wlsunset cava slurp util-linux procps fd songrec wtype pipewire python3 ocr libsecret ]}

    # `mochi-greeter` is the login screen (greeter.qml) for greetd; nix/greeter-module.nix runs it
    makeWrapper ${lib.getExe' quickshell "qs"} $out/bin/mochi-greeter \
      --add-flags "-p $out/share/mochi-shell/greeter.qml" \
      --run "$fontconf" \
      --suffix PATH : ${lib.makeBinPath [ util-linux procps ]}

    runHook postInstall
  '';

  # FreeSans: symbols Google Sans Flex lacks (assets/fonts/fonts.conf); GPL, so it comes from here
  # rather than with mochi's own fonts
  passthru.fonts = [ material-symbols freefont_ttf ];

  meta = {
    description = "A soft, bouncy Material 3 desktop shell for Hyprland, Niri and Sway";
    mainProgram = "mochi";
    license = lib.licenses.mit;
    homepage = "https://github.com/shalevc1098/mochi-shell";
    platforms = lib.platforms.linux;
  };
}
