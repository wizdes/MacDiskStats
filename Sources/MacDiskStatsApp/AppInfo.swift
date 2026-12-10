import Foundation

enum AppInfo {
    static var name: String {
        let info = Bundle.main.infoDictionary
        if let display = info?["CFBundleDisplayName"] as? String, !display.isEmpty { return display }
        if let short = info?["CFBundleName"] as? String, !short.isEmpty { return short }
        return "MacDiskStats"
    }
}
