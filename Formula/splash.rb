class SplashMacOSRequirement < Requirement
  fatal true
  satisfy(build_env: false) { OS.mac? && MacOS.full_version >= "26.4" }

  def message
    "Splash requires macOS 26.4 or newer."
  end
end

class Splash < Formula
  desc "Local inference engine for Apple silicon, built around the model"
  homepage "https://github.com/incoai/splash"
  url "https://github.com/incoai/splash/releases/download/1.9.3/splash-1.9.3-arm64-macos26.tar.gz"
  sha256 "d6af21edb269290b286c270b1e5f9e866561f49c56eb65f7e15e3ed6d1b19756"
  license "Apache-2.0"

  bottle do
    root_url "https://github.com/incoai/splash/releases/download/1.9.3"
    sha256 cellar: :any, arm64_tahoe: "536caa8eac206dc71e846448093123c28139ae8e4a4477378234205c4831ede9"
  end

  depends_on arch: :arm64
  depends_on macos: :tahoe
  depends_on SplashMacOSRequirement

  # llguidance's library has no room in its header for a longer name.
  preserve_rpath

  def install
    libexec.install Dir["*"]
    (bin/"splash").write <<~SH
      #!/bin/sh
      exec "#{opt_libexec}/python/bin/python3" -s -u "#{opt_libexec}/install/launcher.py" "$@"
    SH
    chmod 0755, bin/"splash"
    zsh_completion.install_symlink libexec/"install/completions/_splash"
    bash_completion.install_symlink libexec/"install/completions/splash.bash" => "splash"
    fish_completion.install_symlink libexec/"install/completions/splash.fish"
  end

  def caveats
    <<~CAVEAT
      Serve a model:
        splash serve --model unsloth/Qwen3.8-27B-GGUF:UD-Q4_K_M
    CAVEAT
  end

  service do
    run ["/bin/sh", "-c", <<~SH]
      set -eu
      SPLASH_MODEL=incoai/Qwen3.8-27B-Splash
      SPLASH_PORT=8000
      if [ -f "#{etc}/splash-service.conf" ]; then
        . "#{etc}/splash-service.conf"
      fi
      exec "#{opt_bin}/splash" serve --model "$SPLASH_MODEL" --port "$SPLASH_PORT" "$@"
    SH
    keep_alive true
    log_path var/"log/splash.log"
    error_log_path var/"log/splash.log"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/splash --version")
    assert_match "serve", shell_output("#{bin}/splash --help")
  end
end
