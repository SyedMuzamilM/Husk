import SwiftUI

private struct HuskCleanModelKey: FocusedValueKey {
    typealias Value = CleanViewModel
}

private struct HuskSectionKey: FocusedValueKey {
    typealias Value = Binding<AppSection>
}

extension FocusedValues {
    var huskCleanModel: CleanViewModel? {
        get { self[HuskCleanModelKey.self] }
        set { self[HuskCleanModelKey.self] = newValue }
    }

    var huskSection: Binding<AppSection>? {
        get { self[HuskSectionKey.self] }
        set { self[HuskSectionKey.self] = newValue }
    }
}
