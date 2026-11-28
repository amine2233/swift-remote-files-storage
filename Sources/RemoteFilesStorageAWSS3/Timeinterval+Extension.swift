import Foundation
#if os(Linux)
import Glibc
#endif

extension TimeInterval {
    var seconds: Int64 {
        Int64(roundd())
    }

    var milliseconds: Int64 {
        Int64(self * 1_000)
    }

    private func roundd() -> Double {
#if os(Linux)
        return Glibc.round(self)
#endif
        return Foundation.round(self)
    }
}
