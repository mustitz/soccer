{ pkgs ? import <nixpkgs> {
    config.allowUnfree = true;
    config.android_sdk.accept_license = true;
  } }:

let
  ndkVersion = "28.1.13356709";

  androidSdk = pkgs.androidenv.composeAndroidPackages {
    platformToolsVersion = "37.0.1";
    buildToolsVersions = [ "36.0.0" ];
    platformVersions = [ "35" ];
    includeNDK = true;
    ndkVersions = [ ndkVersion ];
    includeEmulator = false;
  };
in

pkgs.mkShell {
  name = "soccer";
  hardeningDisable = [ "fortify" ];

  packages = with pkgs; [
    godot
    scons
    gcc
    gdb
    autoconf
    automake
    libtool
    pkg-config
    wayland
    wayland-scanner
    libx11
    libxcursor
    libxkbcommon
    libxext
    libxinerama
    libxrandr
    libxi
    libdecor
    libpulseaudio
    alsa-lib
    vulkan-loader
    fontconfig
    gettext
    jdk17
    android-tools
    androidSdk.androidsdk
  ];

  shellHook = ''
    export LD_LIBRARY_PATH="${pkgs.libx11}/lib:${pkgs.libxcursor}/lib:${pkgs.libxkbcommon}/lib:${pkgs.libxext}/lib:${pkgs.libxinerama}/lib:${pkgs.libxrandr}/lib:${pkgs.libxi}/lib:${pkgs.libdecor}/lib:${pkgs.wayland}/lib:${pkgs.vulkan-loader}/lib:${pkgs.fontconfig.lib}/lib:${pkgs.alsa-lib}/lib:${pkgs.libpulseaudio}/lib"
    export ANDROID_SDK_ROOT="${androidSdk.androidsdk}/libexec/android-sdk"
    export ANDROID_NDK_ROOT="${androidSdk.androidsdk}/libexec/android-sdk/ndk/${ndkVersion}"

    mkdir -p .private
    ln -sfn "$ANDROID_SDK_ROOT" .private/android-sdk
    ln -sfn "${pkgs.jdk17}" .private/jdk
  '';
}
