{
  description = "A place to try the shell without installing anything: Umbriel without a screen, and a camera";
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  # The version of build/recipes/umbriel.
  inputs.umbriel.url = "github:noctalia-dev/umbriel/1a37972e1cef7e174cfb6ac561b09521b0f55502";
  outputs = { nixpkgs, umbriel, ... }:
    let pkgs = nixpkgs.legacyPackages.x86_64-linux;
    in {
      devShells.x86_64-linux.default = pkgs.mkShell {
        packages = with pkgs; [
          quickshell umbriel.packages.x86_64-linux.default grim wlrctl wl-clipboard wtype kitty jq cmake ninja gcc pkg-config wayland libinput udev
          qt6.qtbase qt6.qtdeclarative qt6.qtsvg qt6.qtwayland qt6.qtmultimedia qt6.qt5compat qt6.qtshadertools
          kdePackages.networkmanager-qt (python3.withPackages (p: [ p.pygobject3 p.dbus-python p.pillow p.pyqt6 ]))
          papirus-icon-theme source-serif ibm-plex dbus pipewire wireplumber
        ];
        QT_PLUGIN_PATH = "${pkgs.qt6.qtbase}/lib/qt-6/plugins:${pkgs.qt6.qtsvg}/lib/qt-6/plugins:${pkgs.qt6.qtwayland}/lib/qt-6/plugins";
        LD_LIBRARY_PATH = "${pkgs.libxkbcommon}/lib"; # for the page of shortcuts, which asks it for the names of keys
        TZDIR = "${pkgs.tzdata}/share/zoneinfo";
        XKB_CONFIG_ROOT = "${pkgs.xkeyboard_config}/share/X11/xkb";
        XDG_DATA_DIRS = "${pkgs.papirus-icon-theme}/share:${pkgs.kitty}/share:${pkgs.source-serif}/share:${pkgs.ibm-plex}/share";
      };
    };
}
