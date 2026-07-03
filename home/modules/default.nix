{ pkgs, config, lib, stateVersion, user, ... }:
let
in 
with lib; 
{ 
  imports = [ ./desktop ./dev_tools ./shells ]; 
  # Home manager user settings
  home = {
    sessionPath = [
      "$HOME/.cargo/bin"
      "$HOME/.npm-global/bin"
    ];
    username = "${user}";
    homeDirectory = "/home/${user}";
    stateVersion = "${stateVersion}";
  };
  # Allow unfree packages
  nixpkgs.config = {
    allowUnfree = true;
    allowUnfreePredicate = _: true;
  };
  programs.chromium = {
    enable = false;
    package = pkgs.brave;
    commandLineArgs = [
      "--ozone-platform=wayland"
      "--enable-features=UseOzonePlatform"
      "--ozone-platform-hint=wayland"
    ];
    extensions = [
      { id = "cjpalhdlnbpafiamejdnhcphjbkeiagm"; }
      { id = "eimadpbcbfnmbkopoojfekhnkhdbieeh"; }
      { id = "ghmbeldphafepmbegfdlkpapadhbakde"; }
    ];
  };
}
