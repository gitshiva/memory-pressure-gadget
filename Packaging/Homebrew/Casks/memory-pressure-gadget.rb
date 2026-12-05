cask "memory-pressure-gadget" do
  version "0.1.0"
  sha256 "c8a2cabc1040724fe80311e36ea6a35b9b9b077612b30f13903222d3d42ccf26"

  url "https://github.com/gitshiva/memory-pressure-gadget/releases/download/v#{version}/MemoryPressureGadget-#{version}-macos.zip"
  name "Memory Pressure Gadget"
  desc "Menu bar gadget displaying live system memory pressure"
  homepage "https://github.com/gitshiva/memory-pressure-gadget"

  depends_on macos: :tahoe

  app "MemoryPressureGadget.app"
  binary "#{appdir}/MemoryPressureGadget.app/Contents/MacOS/memory-pressure-gadget"

  uninstall quit: "com.gitshiva.memory-pressure-gadget"

  zap trash: [
    "~/Library/Preferences/com.gitshiva.memory-pressure-gadget.plist",
    "~/Library/Preferences/MemoryPressureGadget.plist",
  ]
end
