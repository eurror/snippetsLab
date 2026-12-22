import Testing

@testable import SnippetsLabKit

@MainActor
struct LatestTaskTests {
    @Test func coalescesIdenticalRequestsAndDiscardsSupersededResults() async {
        let work = LatestTask<Int>()
        var published: [Int] = []
        await withCheckedContinuation { done in
            work.run(for: 1) {
                work.run(for: 2) {
                    2
                } apply: { value in
                    published.append(value)
                    done.resume()
                }
                return 1
            } apply: {
                published.append($0)
            }
            work.run(for: 1) {
                1
            } apply: { value in
                published.append(value)
                done.resume()
            }
        }
        #expect(published == [2])
    }
}
