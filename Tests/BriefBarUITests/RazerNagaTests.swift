import BriefBarUI
import Testing

@Suite struct RazerNagaTests {
    /// A frame's colors go in the order the Trinity's lights take them, the scroll wheel's, the logo's, then the side
    /// buttons', after Razer's header for them, and its checksum after its 80 bytes of arguments. The logo's and the
    /// side buttons' are tuned to look as the scroll wheel's do: yellow takes less green there, and blue a little.
    @Test func aFrameHasTheWheelThenTheLogoThenTheSideButtonsTuned() {
        let yellow = NagaColors.Color(red: 255, green: 255, blue: 0), blue = NagaColors.Color(red: 0, green: 0, blue: 255)
        let frame = NagaReport.frame(NagaColors(wheel: yellow, logo: yellow, side: blue))
        #expect(frame.count == 90)
        #expect(Array(frame[0..<8]) == [0x00, 0x1F, 0x00, 0x00, 0x00, 0x0E, 0x0F, 0x03])
        #expect(Array(frame[8..<22]) == [0x00, 0x00, 0x00, 0x00, 0x02, 255, 255, 0, 255, 150, 0, 0, 18, 255])
        #expect(frame[22..<88].allSatisfy { $0 == 0 })
        #expect(Array(frame[88...]) == [0x84, 0x00])
        let green = NagaColors.Color(red: 0, green: 255, blue: 0), red = NagaColors.Color(red: 255, green: 0, blue: 0)
        #expect(Array(NagaReport.frame(NagaColors(wheel: green, logo: green, side: red))[13..<22]) == [
            0, 255, 0, 0, 255, 0, 255, 0, 0,
        ])
    }
}
