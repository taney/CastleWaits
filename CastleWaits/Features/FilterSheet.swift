import SwiftUI

struct FilterSheet: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.castleTheme) private var theme
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Sort") {
                    Picker("Sort", selection: $model.sort) {
                        ForEach(RideSort.allCases) { option in
                            Text(option.title).tag(option)
                        }
                    }
                    .pickerStyle(.inline)
                }
                Section("Group") {
                    Picker("Group", selection: $model.grouping) {
                        ForEach(RideGrouping.allCases) { option in
                            Text(option.title).tag(option)
                        }
                    }
                    .pickerStyle(.inline)
                }
                Section("Rider Height") {
                    Picker("Rider Height", selection: $model.riderHeight) {
                        ForEach(RiderHeightFilter.allCases) { option in
                            Text(option.title).tag(option)
                        }
                    }
                    .pickerStyle(.inline)
                }
                Section("Status") {
                    Picker("Status", selection: $model.statusFilter) {
                        ForEach(StatusFilter.allCases) { option in
                            Text(option.title).tag(option)
                        }
                    }
                    .pickerStyle(.inline)
                }
            }
            .scrollContentBackground(.hidden)
            .background(theme.background)
            .navigationTitle("Sort & Filter")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
