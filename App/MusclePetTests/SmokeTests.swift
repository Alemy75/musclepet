import MusclePetCore
import Testing
@testable import MusclePet

struct SmokeTests {
    @Test func coreIsLinked() {
        #expect(ProgressEngine().config.babyGoal == 2)
    }
}
