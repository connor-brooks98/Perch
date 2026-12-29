import SwiftUI

/// Every visit, newest first, grouped by day.
struct HistoryView: View {
    @Environment(Journal.self) private var journal
    @State private var pager = VisitPager()
    @State private var day: Date?
    @State private var choosingDay = false

    private var days: [(day: Date, visits: [Visit])] {
        Dictionary(grouping: journal.visible(pager.visits)) { Calendar.current.startOfDay(for: $0.capturedAt) }
            .map { (day: $0.key, visits: $0.value) }
            .sorted { $0.day > $1.day }
    }

    var body: some View {
        List {
            ForEach(days, id: \.day) { day, visits in
                Section(day.formatted(.dateTime.weekday(.wide).month(.wide).day())) {
                    ForEach(visits) { visit in
                        VisitLink(visit: visit) { VisitRow(visit: visit, showsDay: false) }
                    }
                }
            }
            if pager.hasMore {
                MoreVisits(pager: pager, fetch: fetch)
                    .listRowBackground(Color.clear)
            }
        }
        .overlay {
            if !pager.hasLoaded {
                if let error = pager.error {
                    LoadFailure(error: error) { Task { await pager.reload(fetch) } }
                } else {
                    ProgressView()
                }
            } else if days.isEmpty, !pager.hasMore {
                ContentUnavailableView("No Visits", systemImage: "calendar", description: Text("Nothing was seen on this day."))
            }
        }
        .navigationTitle("All Visits")
        .toolbar {
            Button("Choose a Day", systemImage: "calendar") { choosingDay = true }
                .tint(day == nil ? nil : .accentColor)
        }
        .sheet(isPresented: $choosingDay) { DayPicker(day: $day) }
        .refreshable { await pager.reload(fetch) }
        // Coming back from a visit keeps your place, so only a new day loads again.
        .task { if !pager.hasLoaded { await pager.reload(fetch) } }
        .onChange(of: day) { Task { await pager.reload(fetch) } }
    }

    private func fetch(_ cursor: String?) async throws -> VisitPage {
        try await journal.visits(cursor: cursor, day: day)
    }
}

private struct DayPicker: View {
    @Binding var day: Date?
    @State private var choice = Date.now
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            DatePicker("Day", selection: $choice, in: ...Date.now, displayedComponents: .date)
                .datePickerStyle(.graphical)
                .padding(.horizontal)
                .navigationTitle("Choose a Day")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("All Days") {
                            day = nil
                            dismiss()
                        }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Show", systemImage: "checkmark") {
                            day = choice
                            dismiss()
                        }
                    }
                }
        }
        .presentationDetents([.medium, .large])
        .onAppear { choice = day ?? .now }
    }
}
