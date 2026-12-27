class Lickable < Formula
  desc "Apple-native SwiftUI design, AST audit, and environment discovery CLI"
  homepage "https://github.com/peterfriese/Lickable"
  version "1.0.0"
  license "Apache-2.0"

  url "https://github.com/peterfriese/Lickable/releases/download/v#{version}/lickable-#{version}-macos-universal.tar.gz"
  sha256 "REPLACE_WITH_RELEASE_SHA256"

  depends_on :macos

  def install
    bin.install "lickable"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/lickable --version")
    assert_match "SELF-TEST PASSED", shell_output("#{bin}/lickable detect --self-test")
  end
end
