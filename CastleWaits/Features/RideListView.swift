import SwiftUI

struct RideListView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var location: ParkLocationController
    @Environment(\.castleTheme) private var theme
    @Binding var showFilters: Bool
    @State private var selectedRide: Ride?

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let wide = AdaptiveLayout.isWide(width: Double(width))
            VStack(spacing: 0) {
                header(wide: wide)
                parkPicker
                searchAndChips(wide: wide)
                if location.shouldOfferSimulation {
                    SimulateParkLocationBar()
                        .padding(.horizontal, 16)
                        .padding(.bottom, 8)
                }
                rideBoard(width: width)
                footer
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .background(theme.background.ignoresSafeArea())
        .sheet(item: $selectedRide) { ride in
            NavigationStack {
                RideDetailView(ride: ride)
            }
            .environmentObject(model)
            .environmentObject(location)
            .environment(\.castleTheme, theme)
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
            .presentationBackground(theme.background)
            .modifier(WideSheetSizing())
        }
    }

    private func header(wide: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            if wide {
                HStack(alignment: .center, spacing: 10) {
                    hoursChip(park: .disneyland)
                    hoursChip(park: .californiaAdventure)
                    sourceButton
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
            } else {
                HStack(alignment: .top, spacing: 10) {
                    hoursChip(park: .disneyland)
                    hoursChip(park: .californiaAdventure)
                }
                sourceButton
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
        .padding(.bottom, wide ? 8 : 10)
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
                .lineLimit(1)
                .minimumScaleFactor(0.8)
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

    private var sourceButton: some View {
        Button {
            model.showSourcePopover.toggle()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "clock")
                Text(sourceLine)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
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

    private func searchAndChips(wide: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(theme.textSecondary)
                TextField("Search rides or lands", text: $model.searchText)
                    .textInputAutocapitalization(.never)
                    .foregroundStyle(theme.textPrimary)
            }
            .padding(10)
            .background(theme.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            if wide {
                ChipFlowLayout(spacing: 8) {
                    filterChips
                }
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        filterChips
                    }
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
    }

    @ViewBuilder
    private var filterChips: some View {
        chip(model.sort.title, systemImage: "arrow.up.arrow.down") { showFilters = true }
        chip("Group: \(model.grouping.title)", systemImage: "rectangle.3.group") { showFilters = true }
        chip(model.riderHeight == .all ? "Rider Height" : model.riderHeight.title, systemImage: "ruler") { showFilters = true }
        chip(model.statusFilter.title, systemImage: "line.3.horizontal.decrease.circle") { showFilters = true }
    }

    private func chip(_ title: String, systemImage: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.caption.weight(.semibold))
                .lineLimit(1)
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(theme.surfaceElevated, in: Capsule())
                .foregroundStyle(theme.starlight)
        }
        .buttonStyle(.plain)
    }

    private func rideBoard(width: CGFloat) -> some View {
        let columns = Array(
            repeating: GridItem(.flexible(), spacing: 10),
            count: AdaptiveLayout.columnCount(forWidth: Double(width))
        )
        return ScrollView {
            LazyVStack(alignment: .leading, spacing: 12) {
                ForEach(model.sections) { section in
                    VStack(alignment: .leading, spacing: 8) {
                        if !section.title.isEmpty {
                            Text(section.title)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(theme.accentSoft)
                                .textCase(nil)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.top, 4)
                                .background(theme.background)
                        }
                        LazyVGrid(columns: columns, alignment: .leading, spacing: 8) {
                            ForEach(section.rides) { ride in
                                RideRowView(
                                    ride: ride,
                                    walkLabel: model.walkLabel(for: ride),
                                    showThumbnail: model.showThumbnails,
                                    usesCardChrome: true,
                                    onSelect: { selectedRide = RideSelection.resolved(ride, in: model.snapshot.rides) }
                                )
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
        }
        .refreshable { await model.refresh(force: true) }
        .modifier(RideListScrollPauseModifier())
        .onChange(of: model.parkFilter) { _, _ in model.filtersDidChange() }
        .onChange(of: model.statusFilter) { _, _ in model.filtersDidChange() }
        .onChange(of: model.riderHeight) { _, _ in model.filtersDidChange() }
        .onChange(of: model.sort) { _, _ in model.filtersDidChange() }
        .onChange(of: model.grouping) { _, _ in model.filtersDidChange() }
        .onChange(of: model.searchText) { _, _ in model.filtersDidChange() }
        .onChange(of: model.showThumbnails) { _, _ in model.filtersDidChange() }
        .overlay {
            if model.sections.allSatisfy({ $0.rides.isEmpty }) {
                ContentUnavailableView("No rides match", systemImage: "magnifyingglass", description: Text("Try another park, height, or search."))
                    .foregroundStyle(theme.textSecondary)
            }
        }
    }

    private var footer: some View {
        VStack(spacing: 2) {
            Text("Powered by ThemeParks.wiki & Queue-Times.com")
            Text(AppVersion.fromBundle())
        }
        .font(.caption2)
        .foregroundStyle(theme.textSecondary)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(theme.backgroundSecondary)
    }
}

/// Wraps filter chips onto additional lines so wide layouts never clip a pill.
private struct ChipFlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var totalHeight: CGFloat = 0
        var totalWidth: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > 0, x + size.width > maxWidth {
                y += rowHeight + spacing
                x = 0
                rowHeight = 0
            }
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
            totalWidth = max(totalWidth, x - spacing)
            totalHeight = y + rowHeight
        }
        return CGSize(width: maxWidth.isFinite ? maxWidth : totalWidth, height: totalHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > bounds.minX, x + size.width > bounds.maxX {
                y += rowHeight + spacing
                x = bounds.minX
                rowHeight = 0
            }
            subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

private struct RideListScrollPauseModifier: ViewModifier {
    @EnvironmentObject private var model: AppModel

    func body(content: Content) -> some View {
        if #available(iOS 18.0, *) {
            content.onScrollPhaseChange { _, phase in
                model.setRideListScrolling(phase != .idle)
            }
        } else {
            content.simultaneousGesture(
                DragGesture(minimumDistance: 8)
                    .onChanged { _ in model.setRideListScrolling(true) }
                    .onEnded { _ in model.setRideListScrolling(false) }
            )
        }
    }
}

private struct WideSheetSizing: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 18.0, *) {
            content.presentationSizing(.page)
        } else {
            content
        }
    }
}
