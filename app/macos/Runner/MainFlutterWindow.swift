import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    // Open at the Mac design size (1280×800), centered; never smaller than
    // a size where the sidebar and the call still fit.
    let screenFrame = NSScreen.main?.visibleFrame ?? self.frame
    let width = min(1280, screenFrame.width)
    let height = min(800, screenFrame.height)
    let windowFrame = NSRect(
      x: screenFrame.midX - width / 2,
      y: screenFrame.midY - height / 2,
      width: width,
      height: height
    )
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)
    self.contentMinSize = NSSize(width: 720, height: 560)

    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()
    self.title = "المدير"
  }
}
