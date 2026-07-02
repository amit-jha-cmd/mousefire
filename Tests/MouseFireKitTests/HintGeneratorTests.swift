import XCTest
@testable import MouseFireKit

final class HintGeneratorTests: XCTestCase {
    private let alphabet: [Character] = ["a", "s", "d", "f"]

    func testZeroCount() {
        XCTAssertEqual(HintGenerator.labels(count: 0, alphabet: alphabet), [])
    }

    func testSingleLabelIsLengthOne() {
        let labels = HintGenerator.labels(count: 1, alphabet: alphabet)
        XCTAssertEqual(labels.count, 1)
        XCTAssertEqual(labels[0].count, 1)
        XCTAssertFalse(labels[0].isEmpty)
    }

    func testCountEqualToAlphabetIsAllSingleChars() {
        let labels = HintGenerator.labels(count: 4, alphabet: alphabet)
        XCTAssertEqual(labels.count, 4)
        XCTAssertTrue(labels.allSatisfy { $0.count == 1 })
        XCTAssertEqual(Set(labels), Set(["a", "s", "d", "f"]))
    }

    func testLabelsAreUnique() {
        let labels = HintGenerator.labels(count: 50, alphabet: alphabet)
        XCTAssertEqual(labels.count, 50)
        XCTAssertEqual(Set(labels).count, 50)
    }

    func testLabelsArePrefixFree() {
        // No label may be a prefix of another, or typing could never disambiguate.
        let labels = HintGenerator.labels(count: 40, alphabet: alphabet)
        for a in labels {
            for b in labels where a != b {
                XCTAssertFalse(b.hasPrefix(a), "\(a) is a prefix of \(b)")
            }
        }
    }

    func testLabelsUseOnlyAlphabet() {
        let allowed = Set(alphabet)
        let labels = HintGenerator.labels(count: 30, alphabet: alphabet)
        for label in labels {
            XCTAssertTrue(label.allSatisfy { allowed.contains($0) })
        }
    }

    func testLengthsAreBounded() {
        // Max prefix-free set over a 4-char alphabet is 4^len: ≤16 fit in 2 chars,
        // ≤64 fit in 3. The generator should hit those optima.
        XCTAssertTrue(HintGenerator.labels(count: 16, alphabet: alphabet).allSatisfy { $0.count <= 2 })
        XCTAssertTrue(HintGenerator.labels(count: 64, alphabet: alphabet).allSatisfy { $0.count <= 3 })
    }

    func testLargerAlphabetStaysUniqueAndPrefixFree() {
        let alphabet: [Character] = Array("asdfghjklqweruiop") // 17 chars, like HintKeymap
        let labels = HintGenerator.labels(count: 200, alphabet: alphabet)
        XCTAssertEqual(labels.count, 200)
        XCTAssertEqual(Set(labels).count, 200)
        for a in labels {
            for b in labels where a != b {
                XCTAssertFalse(b.hasPrefix(a), "\(a) is a prefix of \(b)")
            }
        }
        // 17 + 17² = 306 ≥ 200, so every label fits in two characters.
        XCTAssertTrue(labels.allSatisfy { $0.count <= 2 })
    }
}
