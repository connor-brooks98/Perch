import Foundation
import Testing
@testable import Perch

@MainActor
struct PerchTests {
    @Test(arguments: [
        ("birdfeeder.local:8080", "http://birdfeeder.local:8080"),
        ("192.168.1.20:8080/", "http://192.168.1.20:8080"),
        (" pi.example.ts.net ", "https://pi.example.ts.net"),
        ("https://birds.example.com/", "https://birds.example.com"),
    ])
    func acceptsAddressesAsPeopleTypeThem(text: String, expected: String) throws {
        #expect(try PerchServer.address(from: text).absoluteString == expected)
    }

    @Test(arguments: ["", "   ", "ftp://birds.example.com"])
    func rejectsAddressesItCannotUse(text: String) {
        #expect(throws: PerchError.self) { try PerchServer.address(from: text) }
    }

    @Test func encodesEachChangeTheWayTheServerExpects() throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        func json(_ change: VisitChange) throws -> String {
            String(decoding: try encoder.encode(change), as: UTF8.self)
        }
        #expect(try json(.favorite(true)) == #"{"favorite":true}"#)
        #expect(try json(.species(Species(commonName: "Blue Jay", scientific: nil))) == #"{"correction":"Blue Jay","excluded":false}"#)
        #expect(try json(.notABird) == #"{"excluded":true}"#)
        #expect(try json(.restore) == #"{"correction":null,"excluded":false}"#)
    }

    @Test func everyScreenSeesTheNewestCopyOfAVisit() throws {
        let server = PerchServer(address: try #require(URL(string: "http://pi.local")), username: "", password: "")
        let journal = Journal(server: server)
        let old = try sampleVisit(favorite: false)
        let new = try sampleVisit(favorite: true)
        journal.remember([old])
        journal.remember([new])
        #expect(journal.latest(old) == new)
        #expect(journal.visible([old]) == [new])
        journal.remember([old])
        #expect(journal.latest(new) == old)
    }

    @Test func readsAPageOfVisits() throws {
        let visit = try sampleVisit(favorite: true)
        #expect(visit.name == "Blue Jay")
        #expect(visit.photo == "thumbs/7.jpg")
        #expect(visit.favorite)
    }

    private func sampleVisit(favorite: Bool) throws -> Visit {
        let json = """
        {"detections":[{"id":7,"captured_at":"2026-07-13T14:00:00Z","thumbnail":"thumbs/7.jpg",
        "display_image":null,"confidence":0.91,"favorite":\(favorite),"excluded":false,"corrected":false,
        "original_species":{"common_name":"Blue Jay","scientific":"Cyanocitta cristata"},
        "effective_species":{"common_name":"Blue Jay","scientific":"Cyanocitta cristata"},
        "species_key":"sci:cyanocitta cristata"}],"next_cursor":null}
        """
        let page = try PerchServer.decoder.decode(VisitPage.self, from: Data(json.utf8))
        #expect(page.nextCursor == nil)
        return try #require(page.detections.first)
    }
}
