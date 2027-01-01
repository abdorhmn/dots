{
  description = "Headless Dual-Kawase wallpaper blurrer (EGL/GLES3)";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
    in {
      packages.${system}.default = pkgs.stdenv.mkDerivation {
        pname = "kawase-blur";
        version = "0.1.0";
        src = ./.;

        nativeBuildInputs = [ pkgs.pkg-config ];
        buildInputs = [ pkgs.libGL pkgs.mesa ];

        buildPhase = ''
          runHook preBuild
          $CC -O3 -std=c11 kawase_blur.c -o kawase-blur \
            $(pkg-config --cflags --libs egl glesv2) -lm
          runHook postBuild
        '';

        installPhase = ''
          runHook preInstall
          mkdir -p $out/bin
          cp kawase-blur $out/bin/kawase-blur
          runHook postInstall
        '';
      };
    };
}
