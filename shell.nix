{ pkgs ? import <nixpkgs> {
    config = {
      allowUnfree = true;
      android_sdk.accept_license = true;
    };
  },
}:
let
  androidSdk = (pkgs.androidenv.composeAndroidPackages {
    buildToolsVersions = [ "35.0.0" ];
    platformVersions = [ "36" ];
    includeNDK = false;
    includeEmulator = false;
    includeSystemImages = false;
    includeSources = false;
  }).androidsdk;

  dotnetSdk = pkgs.dotnet-sdk_10;
in
pkgs.mkShell {
  buildInputs = with pkgs; [
    dotnetSdk
    androidSdk
    jdk17
    gnumake
    patchelf

    # .NET native dependencies
    icu
    openssl
    zlib
  ];

  env = {
    ANDROID_SDK_ROOT = "${androidSdk}/libexec/android-sdk";
    ANDROID_HOME = "${androidSdk}/libexec/android-sdk";
    JAVA_HOME = "${pkgs.jdk17}";
  };

  shellHook = ''
    DOTNET_LOCAL="$PWD/.dotnet"

    # Mutable .NET SDK copy — workload install needs write access
    if [ ! -f "$DOTNET_LOCAL/.setup-done" ]; then
      echo "Setting up local .NET SDK..."
      rm -rf "$DOTNET_LOCAL"
      cp -rL "${dotnetSdk}/share/dotnet" "$DOTNET_LOCAL"
      chmod -R u+w "$DOTNET_LOCAL"
      touch "$DOTNET_LOCAL/.setup-done"
    fi

    export DOTNET_ROOT="$DOTNET_LOCAL"
    export PATH="$DOTNET_LOCAL:$PATH"

    if ! "$DOTNET_LOCAL/dotnet" workload list 2>/dev/null | grep -q "android"; then
      echo "Updating workload manifests..."
      "$DOTNET_LOCAL/dotnet" workload update
      echo "Installing Android workload..."
      "$DOTNET_LOCAL/dotnet" workload install android
    fi

    # NixOS: patch ELF interpreters in workload binaries
    _patch_elf() {
      local dir="$1"
      [ ! -d "$dir" ] || [ -f "$dir/.nixos-patched" ] && return
      echo "Patching workload binaries in $dir..."
      find "$dir" -path "*/tools/Linux/*" -type f -executable | while read -r f; do
        if head -c4 "$f" | grep -qP '\x7fELF' 2>/dev/null; then
          if [ "$(patchelf --print-interpreter "$f" 2>/dev/null)" = "/lib64/ld-linux-x86-64.so.2" ]; then
            patchelf --set-interpreter "${pkgs.stdenv.cc.libc}/lib/ld-linux-x86-64.so.2" "$f" 2>/dev/null
          fi
        fi
      done
      touch "$dir/.nixos-patched"
    }
    _patch_elf "$DOTNET_LOCAL/packs"
    _patch_elf "$HOME/.dotnet/packs"

    echo ""
    echo "GalaxyBudsClient Android Development Environment"
    echo "  - dotnet ${dotnetSdk.version}"
    echo "  - android-sdk (API 36, build-tools 35.0.0)"
    echo "  - jdk ${pkgs.jdk17.version}"
    echo ""
    echo "Build:"
    echo "  make build-android        # release APK"
    echo "  make build-android-debug  # debug APK"
    echo ""
  '';
}
