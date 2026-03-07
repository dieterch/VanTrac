import Foundation
import Testing
@testable import VanTrac

@Suite("TravelsViewModel")
struct TravelsViewModelTests {
    struct MockTravelRepository: TravelRepository {
        let travels: [Travel]
        let defaultDeviceID: Int?

        init(travels: [Travel], defaultDeviceID: Int? = 2) {
            self.travels = travels
            self.defaultDeviceID = defaultDeviceID
        }

        func loadTravels(filter: TravelFilter) async throws -> [Travel] {
            travels
        }

        func loadDefaultTravelDeviceID() async throws -> Int? {
            defaultDeviceID
        }
    }

    @MainActor
    @Test("Selection and All toggle behavior")
    func selectionBehavior() async throws {
        let start = Date(timeIntervalSince1970: 1_555_761_200)
        let end = Date(timeIntervalSince1970: 1_555_933_154)

        let travel1 = Travel(id: "t1", title: "A", source: "auto", deviceId: 2, from: start, to: end, distanceMeters: 1000)
        let travel2 = Travel(id: "t2", title: "B", source: "auto", deviceId: 2, from: start, to: end, distanceMeters: 2000)

        let vm = TravelsViewModel(repository: MockTravelRepository(travels: [travel1, travel2]))
        await vm.load()

        #expect(vm.selectedCount == 0)
        #expect(vm.isAllSelected == false)

        vm.toggleAllSelection()
        #expect(vm.selectedCount == 2)
        #expect(vm.isAllSelected == true)

        vm.toggleSelection(for: travel1)
        #expect(vm.selectedCount == 1)
        #expect(vm.isAllSelected == false)

        let selection = vm.makeSelection()
        #expect(selection != nil)
        #expect(selection?.selectedTravelIds == ["t2"])
        #expect(selection?.deviceId == 2)
    }

    @MainActor
    @Test("Selection persists across view model instances")
    func selectionPersistsAcrossAppRestarts() async throws {
        let suiteName = "TravelsViewModelTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            Issue.record("Unable to create test UserDefaults suite")
            return
        }
        defaults.removePersistentDomain(forName: suiteName)

        let start = Date(timeIntervalSince1970: 1_555_761_200)
        let end = Date(timeIntervalSince1970: 1_555_933_154)
        let travel1 = Travel(id: "persist-1", title: "Persist A", source: "auto", deviceId: 2, from: start, to: end, distanceMeters: 1000)
        let travel2 = Travel(id: "persist-2", title: "Persist B", source: "auto", deviceId: 2, from: start, to: end, distanceMeters: 2000)
        let repository = MockTravelRepository(travels: [travel1, travel2])

        let vm1 = TravelsViewModel(repository: repository, userDefaults: defaults)
        await vm1.load()
        vm1.toggleSelection(for: travel2)
        #expect(vm1.selectedCount == 1)
        #expect(vm1.isSelected(travel2))

        let vm2 = TravelsViewModel(repository: repository, userDefaults: defaults)
        await vm2.load()
        #expect(vm2.selectedCount == 1)
        #expect(vm2.isSelected(travel2))
    }
}
