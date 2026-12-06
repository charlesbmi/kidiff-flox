{
  description = "KiDiff, a visual diff tool for KiCad designs";
  inputs.nixpkgs.url = "github:flox/nixpkgs/c555305170f8bdcc9d420912c04cdf3d6d61d08c";

  outputs = { nixpkgs, ... }: {
    packages = nixpkgs.lib.genAttrs [
      "aarch64-darwin"
      "aarch64-linux"
      "x86_64-linux"
    ] (system:
      let
        pkgs = import nixpkgs {
          inherit system;
          # Flox already distributes this exact KiCad binding for Apple Silicon.
          config.problems.handlers.kicad-base.broken = "ignore";
          config.problems.handlers.kicad.broken = "ignore";
        };
        python = pkgs.python314.withPackages (ps: [ ps.kicad ]);
      in {
        default = pkgs.stdenvNoCC.mkDerivation {
          pname = "kidiff";
          version = "2.6.0";
          src = pkgs.fetchurl {
            url = "https://raw.githubusercontent.com/INTI-CMNB/KiDiff/d77f103ca7c3580e28584eed209753818640d2b9/kicad-diff.py";
            hash = "sha256-1jpyADDLsPlXkxyQM0XlHVB4ytmTs+DWxgWF4ryXfvA=";
          };
          dontUnpack = true;
          nativeBuildInputs = [ pkgs.makeWrapper ];
          installPhase = ''
            runHook preInstall
            install -Dm644 "$src" "$out/libexec/kicad-diff.py"
            mkdir -p "$out/etc"
            cat > "$out/etc/type.xml" <<'XML'
            <typemap><type name="Roboto" family="Roboto" glyphs="${pkgs.roboto}/share/fonts/truetype/Roboto-Regular.ttf"/></typemap>
            XML
            makeWrapper ${python}/bin/python "$out/bin/kicad-diff.py" \
              --add-flags "$out/libexec/kicad-diff.py" \
              --prefix PATH : ${pkgs.lib.makeBinPath [
                pkgs.imagemagick
                pkgs.librsvg
                pkgs.poppler-utils
                pkgs.python314Packages.kiauto
              ]} \
              --prefix MAGICK_CONFIGURE_PATH : "$out/etc"
            runHook postInstall
          '';
          meta = {
            description = "Visual diff for KiCad PCBs and schematics";
            homepage = "https://github.com/INTI-CMNB/KiDiff";
            mainProgram = "kicad-diff.py";
            license = pkgs.lib.licenses.gpl2Only;
          };
        };
      });
  };
}
