class MemoryPressureGadget < Formula
  desc "Lightweight CLI for checking live system memory pressure"
  homepage "https://github.com/gitshiva/memory-pressure-gadget"
  url "https://github.com/gitshiva/memory-pressure-gadget/archive/refs/tags/v0.1.0.tar.gz"
  sha256 "9fcdbe4fef475b4688fb6bcabf78a9eb5e0295f04e79d45f4c70c4e791cec55d"
  license "MIT"

  depends_on macos: :tahoe

  def install
    system "swift", "build", *std_swift_args, "--product", "memory-pressure-gadget"
    bin.install ".build/release/memory-pressure-gadget"
  end

  test do
    output = shell_output("#{bin}/memory-pressure-gadget --json")
    assert_match "pressurePercentage", output
    assert_match "level", output
  end
end
