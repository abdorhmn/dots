{ stdenv, fetchFromGitLab, meson, ninja, pkg-config, gtk3, lib }:
stdenv.mkDerivation {
  pname = "gtklock-runshell-module";
  version = "4.0.0";
  src = fetchFromGitLab {
    owner = "wef";
    repo = "gtklock-runshell-module";
    rev = "4.0.0";
    hash = "sha256-aVB8e+kk/jNxIJsHdeNxvNqqrV9ThcO9nHtj/gJ6/is=";
  };
  nativeBuildInputs = [ meson ninja pkg-config ];
  buildInputs = [ gtk3 ];
}
