cask "memory-pressure-gadget" do
  version "0.1.0"
  sha256 "REPLACE_WITH_RELEASE_ZIP_SHA256"

  url "https://github.com/gitshiva/memory-pressure-gadget/releases/download/v#{version}/MemoryPressureGadget-#{version}-macos.zip"
  name "Memory Pressure Gadget"
  desc "macOS menu bar gadget displaying live system memory pressure"
  homepage "https://github.com/gitshiva/memory-pressure-gadget"

  depends_on macos: ">= :tahoe"

  app "MemoryPressureGadget.app"
  binary "#{appdir}/MemoryPressureGadget.app/Contents/MacOS/memory-pressure-gadget"

  uninstall quit: "com.gitshiva.memory-pressure-gadget"

  zap trash: [
    "~/Library/Preferences/com.gitshiva.memory-pressure-gadget.plist",
    "~/Library/Preferences/MemoryPressureGadget.plist",
  ]
end
