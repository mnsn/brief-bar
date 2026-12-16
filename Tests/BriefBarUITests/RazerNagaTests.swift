import BriefBarUI
import Testing

@Suite struct RazerNagaTests {
    /// A frame's colors go in the order the Trinity's lights take them, the scroll wheel's, the logo's, then the side
    /// buttons', after Razer's header for them, and its checksum after its 80 bytes of arguments.
    @Test func aFrameHasTheWheelThenTheLogoThenTheSideButtons() {
        let frame = NagaReport.frame(NagaColors(
            wheel: .init(red: 1, green: 2, blue: 3), logo: .init(red: 4, green: 5, blue: 6),
            side: .init(red: 7, green: 8, blue: 9)
        ))
        #expect(frame.count == 90)
        #expect(Array(frame[0..<8]) == [0x00, 0x1F, 0x00, 0x00, 0x00, 0x0E, 0x0F, 0x03])
        #expect(Array(frame[8..<22]) == [0x00, 0x00, 0x00, 0x00, 0x02, 1, 2, 3, 4, 5, 6, 7, 8, 9])
        #expect(frame[22..<88].allSatisfy { $0 == 0 })
        #expect(Array(frame[88...]) == [0x01, 0x00])
    }
}
