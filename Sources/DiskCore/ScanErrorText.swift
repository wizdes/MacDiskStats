import Foundation

extension Scanner.ScanError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .cannotOpen(let path, let code):
            let name = (path as NSString).lastPathComponent
            if code == EPERM || code == EACCES {
                return "macOS didn't allow the app to read “\(name)”."
            }
            return "Can't open “\(name)”: \(String(cString: strerror(code)))."
        case .cancelled:
            return "The scan was stopped."
        case .storageLimit:
            return "This disk has more files than the app can hold in memory."
        }
    }
}
