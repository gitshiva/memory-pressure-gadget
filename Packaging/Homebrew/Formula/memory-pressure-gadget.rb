class MemoryPressureGadget < Formula
  desc "Lightweight macOS CLI for checking live system memory pressure"
  homepage "https://github.com/gitshiva/memory-pressure-gadget"
  url "https://github.com/gitshiva/memory-pressure-gadget/archive/refs/tags/v0.1.0.tar.gz"
  sha256 "REPLACE_WITH_SOURCE_TARBALL_SHA256"
  license "MIT"

  depends_on :macos

  def install
    system "swift", "build", "--disable-sandbox", "-c", "release", "--product", "memory-pressure-gadget"
    bin.install ".build/release/memory-pressure-gadget"
  end

  test do
    output = shell_output("#{bin}/memory-pressure-gadget --json")
    assert_match "pressurePercentage", output
    assert_match "level", output
  end
end
