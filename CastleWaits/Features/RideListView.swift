import SwiftUI

struct RideListView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.castleTheme) private var theme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Binding var showSettings: Bool
    @Binding var showFilters: Bool

    var body: some View {
        VStack(spacing: 0) {
            header
            parkPicker
            searchAndChips
            rideList
            footer
        }
        .background(theme.background.ignoresSafeArea())
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                hoursChip(park: .disneyland)
                hoursChip(park: .californiaAdventure)
            }
            Button {
                model.showSourcePopover.toggle()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "clock")
                    Text(sourceLine)
                        .lineLimit(2)
                    Image(systemName: "chevron.down")
                        .font(.caption2)
                }
                .font(.caption)
                .foregroundStyle(theme.textSecondary)
            }
            .buttonStyle(.plain)
            .popover(isPresented: $model.showSourcePopover) {
                sourcePopover
                    .padding()
                    .presentationCompactAdaptation(.popover)
            }

            if model.snapshot.isOfflineSample {
                Label("Offline preview snapshot — live data unavailable", systemImage: "wifi.slash")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(theme.down)
            } else if let error = model.snapshot.lastError {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(theme.down)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 10)
    }

    private func hoursChip(park: ParkID) -> some View {
        let hours = model.hours(for: park)
        return VStack(alignment: .leading, spacing: 2) {
            Text(park == .disneyland ? "DL" : "DCA")
                .font(.caption.weight(.bold))
                .foregroundStyle(theme.accentSoft)
            Text(hoursText(hours))
                .font(.caption)
                .foregroundStyle(theme.textPrimary)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func hoursText(_ hours: ParkHours?) -> String {
        guard let hours else { return "Hours unavailable" }
        let open = ISO8601.formatTimePT(hours.openingTime)
        let close = ISO8601.formatTimePT(hours.closingTime)
        return "\(open) – \(close) PT"
    }

    private var sourceLine: String {
        let tpw = ISO8601.formatTimePT(model.snapshot.sourceTimestamps.themeParksWiki)
        let qt = ISO8601.formatTimePT(model.snapshot.sourceTimestamps.queueTimes)
        return "ThemeParks.wiki: \(tpw) · Queue-Times: \(qt) PT"
    }

    private var sourcePopover: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Source freshness")
                .font(.headline)
            Text("ThemeParks.wiki: \(ISO8601.formatDateTimePT(model.snapshot.sourceTimestamps.themeParksWiki)) PT")
            Text("Queue-Times.com: \(ISO8601.formatDateTimePT(model.snapshot.sourceTimestamps.queueTimes)) PT")
            Text("Fetched \(ISO8601.formatDateTimePT(model.snapshot.fetchedAt)) PT")
                .foregroundStyle(.secondary)
            Text("CastleWaits shows the fresher standby wait and open/down status, and keeps ThemeParks.wiki refurbishment, Single Rider, and Lightning Lane details.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: 320, alignment: .leading)
    }

    private var parkPicker: some View {
        Picker("Park", selection: $model.parkFilter) {
            ForEach(ParkFilter.allCases) { filter in
                Text(filter.title).tag(filter)
            }
        }
        .pickerStyle(.segmented)
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
    }

    private var searchAndChips: some View {
        VStack(spacing: 8) {
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(theme.textSecondary)
                TextField("Search rides or lands", text: $model.searchText)
                    .textInputAutocapitalization(.never)
                    .foregroundStyle(theme.textPrimary)
            }
            .padding(10)
            .background(theme.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    chip(model.sort.title, systemImage: "arrow.up.arrow.down") { showFilters = true }
                    chip("Group: \(model.grouping.title)", systemImage: "rectangle.3.group") { showFilters = true }
                    chip(model.riderHeight == .all ? "Rider Height" : model.riderHeight.title, systemImage: "ruler") { showFilters = true }
                    chip(model.statusFilter.title, systemImage: "line.3.horizontal.decrease.circle") { showFilters = true }
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
    }

    private func chip(_ title: String, systemImage: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(theme.surfaceElevated, in: Capsule())
                .foregroundStyle(theme.starlight)
        }
        .buttonStyle(.plain)
    }

    private var rideList: some View {
        List {
            ForEach(model.sections) { section in
                Section {
                    ForEach(section.rides) { ride in
                        rideLink(ride)
                            .listRowBackground(theme.surface)
                            .listRowSeparatorTint(theme.stroke)
                    }
                } header: {
                    if !section.title.isEmpty {
                        Text(section.title)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(theme.accentSoft)
                            .textCase(nil)
                    }
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .refreshable { await model.refresh(force: true) }
        .overlay {
            if model.sections.allSatisfy({ $0.rides.isEmpty }) {
                ContentUnavailableView("No rides match", systemImage: "magnifyingglass", description: Text("Try another park, height, or search."))
                    .foregroundStyle(theme.textSecondary)
            }
        }
    }

    @ViewBuilder
    private func rideLink(_ ride: Ride) -> some View {
        if horizontalSizeClass == .regular {
            Button {
                model.selectedRideID = ride.id
            } label: {
                RideRowView(ride: ride, showThumbnail: model.showThumbnails)
            }
            .buttonStyle(.plain)
        } else {
            NavigationLink(value: ride.id) {
                RideRowView(ride: ride, showThumbnail: model.showThumbnails)
            }
        }
    }

    private var footer: some View {
        VStack(spacing: 2) {
            Text("Powered by ThemeParks.wiki & Queue-Times.com")
            Text("v\(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0") (\(Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"))")
        }
        .font(.caption2)
        .foregroundStyle(theme.textSecondary)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(theme.backgroundSecondary)
    }
}
