import Foundation

/// Plans are downloaded from a public GitHub repo, so the app treats them as untrusted input.
/// If that repo (or the account) were ever taken over, a bad plan must not be able to:
/// - write outside the plan cache, or fetch from another repo (file names are checked),
/// - exhaust memory with a huge file (size limits),
/// - open another app or run a Shortcut through a link (only https links open, see `SafeLink`).
enum PlanGuard {
    /// Remote plans must come from this host. Redirects to anywhere else are refused.
    static let host = "raw.githubusercontent.com"
    static let maxIndexBytes = 64 * 1024
    static let maxPlanBytes = 4 * 1024 * 1024      // the largest plan is ~0.5 MB today
    static let maxGoals = 40
    static let maxTopicsPerGoal = 400

    enum Failure: LocalizedError {
        case badName(String), tooLarge(String), wrongHost, invalid(String)
        var errorDescription: String? {
            switch self {
            case .badName(let n): return "Refused plan file name \(n)"
            case .tooLarge(let n): return "Plan file \(n) is too large"
            case .wrongHost: return "Plan download left \(PlanGuard.host)"
            case .invalid(let why): return "Plan rejected: \(why)"
            }
        }
    }

    /// Plain file names only: lowercase letters, digits and dashes, ending in .json. No folders, no "..".
    static func isSafeFileName(_ name: String) -> Bool {
        name.range(of: #"^[a-z0-9][a-z0-9-]{0,63}\.json$"#, options: .regularExpression) != nil
    }

    static func checkName(_ name: String) throws {
        guard isSafeFileName(name) else { throw Failure.badName(name) }
    }

    static func checkSize(_ data: Data, name: String) throws {
        let limit = name == "index.json" ? maxIndexBytes : maxPlanBytes
        guard data.count <= limit else { throw Failure.tooLarge(name) }
    }

    /// Structure checks after decoding: the index and the plans must agree and stay within limits.
    static func check(index: PlanIndex, plans: [GoalPlan]) throws {
        guard !index.goals.isEmpty, index.goals.count <= maxGoals else { throw Failure.invalid("goal count") }
        guard Set(index.goals.map(\.id)).count == index.goals.count else { throw Failure.invalid("duplicate goal id") }
        for (ref, plan) in zip(index.goals, plans) {
            try checkName(ref.file)
            guard plan.id == ref.id else { throw Failure.invalid("\(ref.file) holds \(plan.id), not \(ref.id)") }
            guard plan.allTopics.count <= maxTopicsPerGoal else { throw Failure.invalid("too many topics in \(plan.id)") }
        }
    }
}

/// Links from plans open in the browser only when they are https with a real host.
/// Anything else (tel:, sms:, shortcuts:, other apps' schemes, http) is shown as plain text.
enum SafeLink {
    static func url(_ string: String?) -> URL? {
        guard let s = string?.trimmingCharacters(in: .whitespaces), s.count <= 2048,
              let url = URL(string: s), url.scheme?.lowercased() == "https",
              let host = url.host, !host.isEmpty, url.user == nil, url.password == nil else { return nil }
        return url
    }

    /// The site a link opens, shown under its title so you can see where it goes.
    static func site(_ url: URL) -> String {
        let h = url.host ?? ""
        return h.hasPrefix("www.") ? String(h.dropFirst(4)) : h
    }
}
