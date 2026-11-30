import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController

    // 让 Flutter 标签栏延伸到原生窗口按钮所在的标题区。
    self.styleMask.insert(.fullSizeContentView)
    self.titleVisibility = .hidden
    self.titlebarAppearsTransparent = true
    self.isMovableByWindowBackground = true
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()

    // 等窗口完成加载后再设置尺寸，避免启动时被默认窗口尺寸覆盖。
    DispatchQueue.main.async { [weak self] in
      guard let self, let screen = self.screen ?? NSScreen.main else { return }
      self.setFrame(screen.visibleFrame, display: true)
    }
  }
}
