public enum AccessPaths {
    /// Drops a trailing "/" except for the root path itself.
    static func standardized(_ path: String) -> String {
        var result = path
        while result.count > 1 && result.hasSuffix("/") {
            result.removeLast()
        }
        return result
    }

    /// True when `path` is inside `granted`: the same path, the root grant, or a child of it.
    public static func covers(granted: String, path: String) -> Bool {
        let grant = standardized(granted)
        let target = standardized(path)
        if target == grant || grant == "/" { return true }
        return target.hasPrefix(grant + "/")
    }

    /// The longest grant that covers `path`, or nil when none does.
    public static func bestGrant(for path: String, in grants: [String]) -> String? {
        var best: String?
        for grant in grants where covers(granted: grant, path: path) {
            if let current = best {
                if standardized(grant).count > standardized(current).count { best = grant }
            } else {
                best = grant
            }
        }
        return best
    }
}
